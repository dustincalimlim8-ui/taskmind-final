(function () {
  'use strict';

  const config = window.taskMindDriveConfig;
  if (!config || !config.apiKey || !config.clientId || !config.appId) {
    console.error('TaskMind Drive configuration is incomplete.');
    return;
  }

  const SCOPE = 'https://www.googleapis.com/auth/drive.file';
  let tokenClient = null;
  let accessToken = null;
  let initialization = null;
  let pickerInitialization = null;

  function loadScript(src) {
    if (src.includes('accounts.google.com/gsi/client') &&
        typeof window.google?.accounts?.oauth2?.initTokenClient === 'function') {
      return Promise.resolve();
    }

    if (src.includes('apis.google.com/js/api.js') &&
        typeof window.gapi?.load === 'function') {
      return Promise.resolve();
    }
    return new Promise((resolve, reject) => {
      const existing = document.querySelector(`script[src="${src}"]`);
      if (existing) {
        if (existing.dataset.loaded === 'true') return resolve();
        existing.addEventListener('load', resolve, { once: true });
        existing.addEventListener('error', () => reject(new Error(`Unable to load ${src}`)), { once: true });
        return;
      }
      const script = document.createElement('script');
      script.src = src;
      script.async = true;
      script.defer = true;
      script.onload = () => { script.dataset.loaded = 'true'; resolve(); };
      script.onerror = () => reject(new Error(`Unable to load Google library: ${src}`));
      document.head.appendChild(script);
    });
  }

  async function initialize() {
    if (initialization) return initialization;

    initialization = loadScript(
      'https://accounts.google.com/gsi/client'
    ).then(() => true);

    try {
      return await initialization;
    } catch (error) {
      initialization = null;
      throw error;
    }
  }

  async function initializePicker() {
    if (pickerInitialization) return pickerInitialization;

    pickerInitialization = (async () => {
      await loadScript('https://apis.google.com/js/api.js');

      await new Promise((resolve, reject) => {
        gapi.load('picker', {
          callback: resolve,
          onerror: () => reject(
            new Error('Google Picker failed to initialize.')
          )
        });
      });

      return true;
    })();

    try {
      return await pickerInitialization;
    } catch (error) {
      pickerInitialization = null;
      throw error;
    }
  }

  let tokenExpiresAt = 0;
  let pendingAuthorization = null;
  let cancelAuthorization = null;
  let sessionVersion = 0;

  function isConnected() {
    return Boolean(
      accessToken && Date.now() < tokenExpiresAt
    );
  }

  async function authorize() {
    const version = sessionVersion;
    await initialize();

    if (version !== sessionVersion) {
      throw new Error('Google Drive session ended.');
    }

    if (isConnected()) return true;
    if (pendingAuthorization) return pendingAuthorization;

    const request = new Promise((resolve, reject) => {
      cancelAuthorization = () => {
        reject(new Error('Google Drive disconnected.'));
      };

      const client = google.accounts.oauth2.initTokenClient({
        client_id: config.clientId,
        scope: SCOPE,
        callback: response => {
          if (version !== sessionVersion) {
            reject(new Error('Google Drive session ended.'));
            return;
          }

          if (response.error || !response.access_token) {
            reject(new Error('Google Drive authorization failed.'));
            return;
          }

          if (!google.accounts.oauth2.hasGrantedAllScopes(response, SCOPE)) {
            reject(new Error('Google Drive permission was not granted.'));
            return;
          }

          accessToken = response.access_token;
          tokenExpiresAt = Date.now() +
            Math.max(0, Number(response.expires_in || 0) - 60) * 1000;

          resolve(true);
        },
        error_callback: () => {
          reject(new Error('Google Drive connection cancelled or blocked.'));
        }
      });

      client.requestAccessToken({ prompt: 'select_account' });
    });

    pendingAuthorization = request;

    try {
      return await request;
    } finally {
      if (pendingAuthorization === request) {
        pendingAuthorization = null;
        cancelAuthorization = null;
      }
    }
  }

  function disconnect() {
    sessionVersion++;
    accessToken = null;
    tokenExpiresAt = 0;

    if (cancelAuthorization) cancelAuthorization();

    pendingAuthorization = null;
    cancelAuthorization = null;
  }
  async function driveRequest(url, options = {}) {
    const response = await fetch(url, {
      ...options,
      headers: {
        Authorization: `Bearer ${accessToken}`,
        ...(options.headers || {})
      }
    });
    if (response.status === 401) disconnect();
    if (!response.ok) {
      const detail = await response.text();
      throw new Error(`Google Drive API error (${response.status}): ${detail}`);
    }
    return response.status === 204 ? null : response.json();
  }

  function auroraConfirm(message) {
    return new Promise(resolve => {
      const dark = window.matchMedia(
        '(prefers-color-scheme: dark)'
      ).matches;

      const isCopy = message.includes('Create a copy');
      const previousFocus = document.activeElement;

      const overlay = document.createElement('div');
      overlay.style.cssText = `
        position:fixed;
        inset:0;
        z-index:2147483647;
        display:flex;
        align-items:center;
        justify-content:center;
        background:rgba(12,32,24,.48);
        backdrop-filter:blur(5px);
        padding:20px;
        box-sizing:border-box;
      `;

      const panel = document.createElement('div');
      panel.setAttribute('role','alertdialog');
      panel.setAttribute('aria-modal','true');
      panel.setAttribute('aria-labelledby','tm-dialog-title');
      panel.setAttribute('aria-describedby','tm-dialog-message');

      panel.style.cssText = `
        width:100%;
        max-width:420px;
        max-height:90vh;
        overflow:auto;
        box-sizing:border-box;
        border-radius:24px;
        padding:28px;
        background:${dark ? '#182c25' : '#f5fbf7'};
        color:${dark ? '#e2f5e9' : '#173d30'};
        border:1px solid ${dark ? '#365548' : '#c5dbce'};
        box-shadow:0 20px 70px rgba(0,0,0,.22);
        font-family:'Plus Jakarta Sans',Arial,sans-serif;
      `;

      const icon = document.createElement('div');
      icon.style.cssText = `
        width:48px;
        height:48px;
        border-radius:15px;
        display:grid;
        place-items:center;
        background:${dark ? '#29473a' : '#dcefe4'};
        color:${dark ? '#86efac' : '#087c43'};
        margin-bottom:18px;
      `;

      icon.innerHTML = isCopy
        ? '<svg width="25" height="25" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V4H4v12h4M14 11v6M11 14h6"/></svg>'
        : '<svg width="25" height="25" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M12 3 4 6v6c0 5 8 9 8 9s8-4 8-9V6z"/><path d="m9 12 2 2 4-4"/></svg>';

      const title = document.createElement('div');
      title.id = 'tm-dialog-title';
      title.textContent = isCopy
        ? 'Create a copy?'
        : 'Share this file?';

      title.style.cssText = `
        font-size:22px;
        font-weight:700;
        margin-bottom:12px;
      `;

      const description = document.createElement('div');
      description.id = 'tm-dialog-message';
      description.textContent = message;

      description.style.cssText = `
        font-size:14px;
        line-height:1.65;
        white-space:pre-wrap;
        overflow-wrap:anywhere;
        color:${dark ? '#afcbbd' : '#547166'};
      `;

      const actions = document.createElement('div');
      actions.style.cssText = `
        display:flex;
        gap:12px;
        margin-top:26px;
      `;

      const cancel = document.createElement('button');
      cancel.textContent = 'Cancel';

      const confirm = document.createElement('button');
      confirm.textContent = isCopy
        ? 'Create copy'
        : 'Share file';

      const buttonStyle = `
        flex:1;
        min-height:46px;
        padding:12px;
        border-radius:30px;
        font:inherit;
        font-size:13px;
        font-weight:600;
        cursor:pointer;
      `;

      cancel.style.cssText = buttonStyle + `
        background:transparent;
        color:${dark ? '#afcbbd' : '#34765b'};
        border:1px solid ${dark ? '#547166' : '#b5cec0'};
      `;

      confirm.style.cssText = buttonStyle + `
        background:${dark ? '#86efac' : '#087c43'};
        color:${dark ? '#173d30' : '#ffffff'};
        border:none;
      `;

      function finish(value) {
        document.removeEventListener('keydown', onKey, true);
        overlay.remove();
        previousFocus?.focus();
        resolve(value);
      }

      function onKey(event) {
        if (event.key === 'Escape') {
          event.preventDefault();
          event.stopPropagation();
          finish(false);
        } else if (event.key === 'Tab') {
          event.preventDefault();
          event.stopPropagation();
          if (document.activeElement === cancel) {
            confirm.focus();
          } else {
            cancel.focus();
          }
        }
      }

      cancel.onclick = () => finish(false);
      confirm.onclick = () => finish(true);

      actions.append(cancel, confirm);
      panel.append(icon, title, description, actions);
      overlay.append(panel);
      document.body.append(overlay);

      document.addEventListener('keydown', onKey, true);
      cancel.focus();
    });
  }
  async function makeAnyoneViewer(fileId, allowCopy = true) {
    const base = `https://www.googleapis.com/drive/v3/files/${encodeURIComponent(fileId)}`;

    const details = await driveRequest(
      `${base}?fields=id,name,mimeType,capabilities(canShare,canCopy)&supportsAllDrives=true`
    );

    if (details.mimeType === 'application/vnd.google-apps.folder' ||
        details.mimeType === 'application/vnd.google-apps.shortcut') {
      throw new Error('Please select an actual file instead of a folder or shortcut.');
    }

    let pageToken = '';
    let alreadyShared = false;

    try {
      do {
        const page = await driveRequest(
          `${base}/permissions?supportsAllDrives=true&fields=nextPageToken,permissions(type,role,view)&pageSize=100` +
          (pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : '')
        );

        alreadyShared = (page.permissions || []).some(
          p => p.type === 'anyone' && !p.view &&
          ['reader', 'writer', 'commenter'].includes(p.role)
        );

        if (alreadyShared) return fileId;

        pageToken = page.nextPageToken || '';
      } while (pageToken);
    } catch (error) {
      console.warn('Unable to inspect existing sharing permissions.');
    }

    if (details.capabilities?.canShare) {
      const approved = await auroraConfirm(
        `Share "${details.name}" with anyone who has the link?\n\n` +
        'Anyone who receives the link can view the file.'
      );

      if (!approved) {
        throw new Error('Attachment cancelled.');
      }

      try {
        await driveRequest(
          `${base}/permissions?supportsAllDrives=true`,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              type: 'anyone',
              role: 'reader',
              allowFileDiscovery: false
            })
          }
        );

        return fileId;
      } catch (error) {
        if (!String(error).includes('403')) throw error;
      }
    }

    if (allowCopy && details.capabilities?.canCopy) {
      const approved = await auroraConfirm(
        `TaskMind cannot change sharing for "${details.name}".\n\n` +
        'Create a copy in your Google Drive for submission? ' +
        'The original file will remain unchanged. ' +
        'You will be asked to approve link sharing for the copy.'
      );

      if (!approved) {
        throw new Error('Attachment cancelled.');
      }

      const copied = await driveRequest(
        `${base}/copy?supportsAllDrives=true&fields=id`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: details.name,
            parents: ['root']
          })
        }
      );

      return makeAnyoneViewer(copied.id, false);
    }

    throw new Error(
      'This file cannot be shared or copied. ' +
      'Please choose another file or ask its owner for access.'
    );
  }
  async function getFileDetails(fileId) {
    const details = await driveRequest(
      `https://www.googleapis.com/drive/v3/files/${encodeURIComponent(fileId)}?fields=id,name,mimeType,size,webViewLink&supportsAllDrives=true`
    );
    return {
      id: details.id,
      name: details.name || 'TaskMind attachment',
      mimeType: details.mimeType || 'application/octet-stream',
      url: details.webViewLink || `https://drive.google.com/file/d/${encodeURIComponent(details.id)}/view`,
      webViewLink: details.webViewLink || `https://drive.google.com/file/d/${encodeURIComponent(details.id)}/view`,
      size: Number(details.size || 0)
    };
  }

  async function openPicker() {
    await authorize();
    await initializePicker();

    return new Promise((resolve, reject) => {
      try {
        const picker = new google.picker.PickerBuilder()
          .setDeveloperKey(config.apiKey)
          .setAppId(config.appId)
          .setOAuthToken(accessToken)
          .addView(new google.picker.DocsView(google.picker.ViewId.DOCS))
          .addView(new google.picker.DocsUploadView())
          .enableFeature(google.picker.Feature.MULTISELECT_ENABLED)
          .setCallback(async data => {
            if (data.action === google.picker.Action.CANCEL) {
              resolve([]);
              return;
            }
            if (data.action !== google.picker.Action.PICKED) return;
            try {
              const selected = [];
              for (const doc of (data.docs || [])) {
                const sharedId = await makeAnyoneViewer(doc.id);
                selected.push(await getFileDetails(sharedId));
              }
              resolve(selected);
            } catch (error) {
              reject(error);
            }
          })
          .build();
        picker.setVisible(true);
      } catch (error) {
        reject(error);
      }
    });
  }

  async function uploadFile(file) {
    if (!(file instanceof Blob) || !file.size) {
      throw new Error('A non-empty file is required for upload.');
    }
    await authorize();
    const metadata = {
      name: file.name || 'TaskMind attachment',
      mimeType: file.type || 'application/octet-stream'
    };
    const start = await fetch(
      'https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable&fields=id',
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json; charset=UTF-8',
          'X-Upload-Content-Type': metadata.mimeType,
          'X-Upload-Content-Length': String(file.size)
        },
        body: JSON.stringify(metadata)
      }
    );
    if (!start.ok) throw new Error(`Drive upload initialization failed: ${await start.text()}`);
    const uploadUrl = start.headers.get('Location');
    if (!uploadUrl) throw new Error('Google Drive did not return an upload URL.');
    const result = await fetch(uploadUrl, {
      method: 'PUT',
      headers: { 'Content-Type': metadata.mimeType },
      body: file
    });
    if (!result.ok) throw new Error(`File upload failed: ${await result.text()}`);
    const uploaded = await result.json();
    await makeAnyoneViewer(uploaded.id);
    return getFileDetails(uploaded.id);
  }

  async function uploadBase64(base64Data, fileName, mimeType) {
    if (typeof base64Data !== 'string' || !base64Data) {
      throw new Error('Invalid file data.');
    }
    const binary = atob(base64Data);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
    const file = new File([bytes], fileName || 'TaskMind attachment', {
      type: mimeType || 'application/octet-stream'
    });
    return uploadFile(file);
  }

  window.taskMindDrive = Object.freeze({
    initialize,
    authorize,
    disconnect,
    isConnected,
    openPicker,
    uploadFile,
    uploadBase64
  });
})();
