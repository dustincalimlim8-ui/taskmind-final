import 'dart:convert' show utf8;
import 'dart:io' show File, Platform;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'drive_bridge.dart';

import 'app_colors.dart';
import 'auth_service.dart';

/// Files are stored inside Firestore (free, no Firebase Storage needed).
/// A Firestore document can hold ~1 MB, so each file is limited to 800 KB.
const int kMaxAttachmentBytes = 800 * 1024;

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

class AttachmentException implements Exception {
  final String message;
  AttachmentException(this.message);
  @override
  String toString() => message;
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

/// Small description of a file. The file itself lives in the `files`
/// collection (document id = [id]).
class Attachment {
  final String id;
  final String name;
  final int size;
  final String contentType;

  /// Present when this attachment points to a Google Drive file.
  final String? driveFileId;

  /// Google Drive web-view URL. Drive files remain in the owner's Drive.
  final String? driveUrl;

  const Attachment({
    required this.id,
    required this.name,
    required this.size,
    required this.contentType,
    this.driveFileId,
    this.driveUrl,
  });

  bool get isDrive => driveFileId != null && driveFileId!.isNotEmpty;
  bool get isImage => contentType.startsWith('image/');
  bool get isPdf => contentType == 'application/pdf';
  bool get isText => contentType.startsWith('text/');

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'size': size,
    'contentType': contentType,
    if (driveFileId != null) 'driveFileId': driveFileId,
    if (driveUrl != null) 'driveUrl': driveUrl,
    if (isDrive) 'storage': 'google_drive',
  };

  factory Attachment.fromMap(Map m) => Attachment(
    id: m['id']?.toString() ?? '',
    name: m['name']?.toString() ?? 'file',
    size: (m['size'] as num?)?.toInt() ?? 0,
    contentType: m['contentType']?.toString() ?? 'application/octet-stream',
    driveFileId: m['driveFileId']?.toString(),
    driveUrl: m['driveUrl']?.toString(),
  );

  static List<Attachment> listFrom(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(Attachment.fromMap)
        .where((a) => a.id.isNotEmpty)
        .toList();
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Service â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class AttachmentService {
  AttachmentService._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Map<String, String> _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'bmp': 'image/bmp',
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'txt': 'text/plain',
    'csv': 'text/csv',
    'zip': 'application/zip',
    'mp4': 'video/mp4',
    'mp3': 'audio/mpeg',
  };

  static String contentTypeFor(String name) {
    final dot = name.lastIndexOf('.');
    final ext = dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
    return _types[ext] ?? 'application/octet-stream';
  }

  /// Opens the file picker (any file type, multiple files).
  static Future<List<PlatformFile>> pickFiles() async {
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    return res?.files ?? const [];
  }

  /// Opens Google Picker and returns Drive references without copying the
  /// selected files into Firestore. The owner controls Drive sharing.
  static Future<List<Attachment>> pickFromGoogleDrive() async {
    if (!kIsWeb && !Platform.isAndroid) {
      throw AttachmentException(
        'Google Drive attachments are available on Android and the web app.',
      );
    }
    try {
      final files = await DriveBridge.pickFiles();
      return files.map((file) {
        final name = (file['name'] ?? 'Google Drive file').toString();
        final mime = (file['mimeType'] ?? '').toString();
        final id = (file['id'] ?? '').toString();
        final url = (file['url'] ?? '').toString();
        final size = file['size'] is num ? (file['size'] as num).toInt() : 0;
        if (id.isEmpty || url.isEmpty) {
          throw AttachmentException(
            'Google Drive returned incomplete file details.',
          );
        }
        return Attachment(
          id: 'drive_$id',
          name: name,
          size: size,
          contentType: mime.isEmpty ? contentTypeFor(name) : mime,
          driveFileId: id,
          driveUrl: url,
        );
      }).toList();
    } catch (e) {
      if (e is AttachmentException) rethrow;
      throw AttachmentException('Google Drive could not open: $e');
    }
  }

  /// Saves one picked local file into Firestore (`files` collection).
  static Future<Attachment> upload(
    PlatformFile f, {
    required String classId,
    required bool submissionOnly,
    void Function(double progress)? onProgress,
  }) async {
    final bytes = f.bytes;
    if (bytes == null) {
      throw AttachmentException('Could not read "${f.name}".');
    }

    // Web uploads go directly to the user's Google Drive. This supports all
    // file types and follows Google Drive's per-file limits instead of the
    // small Firestore document limit used by the legacy native upload path.
    if (kIsWeb || (!kIsWeb && Platform.isAndroid && DriveBridge.isConnected)) {
      onProgress?.call(0.15);
      final type = contentTypeFor(f.name);
      final uploaded = await DriveBridge.uploadBytes(bytes, f.name, type);
      onProgress?.call(1);
      final driveId = (uploaded['id'] ?? '').toString();
      final driveUrl = (uploaded['url'] ?? '').toString();
      if (driveId.isEmpty || driveUrl.isEmpty) {
        throw AttachmentException(
          'Google Drive uploaded the file but did not return its link.',
        );
      }
      return Attachment(
        id: 'drive_$driveId',
        name: (uploaded['name'] ?? f.name).toString(),
        size: uploaded['size'] is num
            ? (uploaded['size'] as num).toInt()
            : bytes.length,
        contentType: (uploaded['mimeType'] ?? type).toString(),
        driveFileId: driveId,
        driveUrl: driveUrl,
      );
    }

    if (bytes.length > kMaxAttachmentBytes) {
      throw AttachmentException(
        '"${f.name}" is too big (${formatBytes(bytes.length)}). '
        'The limit is 800 KB per file. Compress it, or paste a link instead.',
      );
    }
    final type = contentTypeFor(f.name);
    onProgress?.call(0.3);
    final ref = await _db
        .collection('files')
        .add({
          'ownerId': AuthService.currentUser!.uid,
          'classId': classId,
          'submissionOnly': submissionOnly,
          'name': f.name,
          'size': bytes.length,
          'contentType': type,
          'data': Blob(bytes),
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(
          const Duration(seconds: 40),
          onTimeout: () => throw AttachmentException(
            'Upload timed out. Check your internet connection and try again.',
          ),
        );
    onProgress?.call(1);
    return Attachment(
      id: ref.id,
      name: f.name,
      size: bytes.length,
      contentType: type,
    );
  }

  /// Turns an upload error into a message that says what to fix.
  static String describeError(Object e, String fileName) {
    debugPrint('Upload error for $fileName: $e');
    if (e is AttachmentException) return e.message;
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Firestore rules blocked the upload. Publish the latest firestore.rules in Firebase Console > Firestore Database > Rules.';
        case 'unavailable':
          return 'Cannot reach Firebase. Check your internet connection.';
        case 'unauthenticated':
          return 'You are not signed in. Please log out and log in again.';
      }
      return 'Upload failed (${e.code}): ${e.message ?? 'unknown error'}';
    }
    return 'Upload failed for "$fileName": $e';
  }

  static Future<Uint8List> fetchBytes(Attachment a) async {
    if (a.isDrive) {
      throw AttachmentException(
        'This file is stored in Google Drive. Open it from Drive.',
      );
    }
    final d = await _db.collection('files').doc(a.id).get();
    final data = d.data()?['data'];
    if (data is Blob) return data.bytes;
    throw AttachmentException('This file is no longer available.');
  }

  static Future<void> deleteFile(Attachment a) async {
    if (a.isDrive) {
      return; // Removing a reference must never delete the owner's Drive file.
    }
    try {
      await _db.collection('files').doc(a.id).delete();
    } catch (_) {}
  }

  /// Opens a preview (images and text) with a Download button.
  static Future<void> open(BuildContext context, Attachment a) async {
    if (a.isDrive) {
      final url = a.driveUrl;
      if (url == null ||
          !await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.externalApplication,
          )) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open this Google Drive file.'),
            ),
          );
        }
      }
      return;
    }
    return showDialog<void>(
      context: context,
      builder: (_) => _FileViewer(attachment: a),
    );
  }

  /// Saves the file to the device / browser downloads.
  static Future<void> download(
    BuildContext context,
    Attachment a,
    Uint8List bytes,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save file',
        fileName: a.name,
        bytes: bytes,
      );
      if (path == null) return; // user cancelled
      if (!kIsWeb &&
          (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        await File(path).writeAsBytes(bytes);
      }
      messenger.showSnackBar(SnackBar(content: Text('Saved ${a.name}.')));
    } catch (e) {
      debugPrint('Download error: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not download this file.')),
      );
    }
  }

  /// One-tap download: loads the file, then saves it.
  static Future<void> downloadAttachment(
    BuildContext context,
    Attachment a,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (a.isDrive) {
      final url = a.driveUrl;
      if (url == null ||
          !await launchUrl(
            Uri.parse(url),
            mode: LaunchMode.externalApplication,
          )) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not open this Google Drive file.'),
          ),
        );
      }
      return;
    }
    try {
      final bytes = await fetchBytes(a);
      if (!context.mounted) return;
      await download(context, a, bytes);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is AttachmentException ? e.message : 'Could not load this file.',
          ),
        ),
      );
    }
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Viewer â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _FileViewer extends StatefulWidget {
  final Attachment attachment;
  const _FileViewer({required this.attachment});

  @override
  State<_FileViewer> createState() => _FileViewerState();
}

class _FileViewerState extends State<_FileViewer> {
  late final Future<Uint8List> _bytes = AttachmentService.fetchBytes(
    widget.attachment,
  );
  Uint8List? _loaded;

  @override
  void initState() {
    super.initState();
    _bytes.then((b) {
      if (mounted) setState(() => _loaded = b);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attachment;
    return AlertDialog(
      title: Text(
        a.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16),
      ),
      content: SizedBox(
        width: 560,
        height: 400,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snap) {
            if (snap.hasError) {
              final e = snap.error;
              return Center(
                child: Text(
                  e is AttachmentException
                      ? e.message
                      : 'Could not load this file.',
                  textAlign: TextAlign.center,
                ),
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final b = snap.data!;
            if (a.isImage) {
              return InteractiveViewer(
                child: Center(
                  child: Image.memory(
                    b,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Text('Cannot preview this image.'),
                  ),
                ),
              );
            }
            if (a.isText) {
              return SingleChildScrollView(
                child: SelectableText(utf8.decode(b, allowMalformed: true)),
              );
            }
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconFor(a), size: 56, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    '${a.name}\n${formatBytes(a.size)}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No preview for this file type.\nTap Download to save and open it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          onPressed: _loaded == null
              ? null
              : () => AttachmentService.download(context, a, _loaded!),
          icon: const Icon(Icons.download, size: 18),
          label: const Text('Download'),
        ),
      ],
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Widgets â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

IconData _iconFor(Attachment a) {
  if (a.isImage) return Icons.image_outlined;
  if (a.isPdf) return Icons.picture_as_pdf_outlined;
  if (a.isText) return Icons.description_outlined;
  if (a.contentType.startsWith('video/')) return Icons.videocam_outlined;
  if (a.contentType.startsWith('audio/')) return Icons.audiotrack_outlined;
  return Icons.insert_drive_file_outlined;
}

/// One file row. Tap = preview / download. [onRemove] shows an X button.
class AttachmentTile extends StatelessWidget {
  final Attachment attachment;
  final VoidCallback? onRemove;
  const AttachmentTile({super.key, required this.attachment, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final a = attachment;
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => AttachmentService.open(context, a),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: Icon(
                    _iconFor(a),
                    size: 24,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: AppColors.text),
                    ),
                    Text(
                      a.isDrive ? 'Google Drive' : formatBytes(a.size),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  color: AppColors.textFaint,
                  tooltip: 'Remove',
                  onPressed: onRemove,
                )
              else
                IconButton(
                  icon: const Icon(Icons.download, size: 20),
                  color: AppColors.textMuted,
                  tooltip: a.isDrive ? 'Open in Google Drive' : 'Download',
                  onPressed: () =>
                      AttachmentService.downloadAttachment(context, a),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Read-only list of files (what the other person sees).
class AttachmentList extends StatelessWidget {
  final List<Attachment> attachments;
  const AttachmentList({super.key, required this.attachments});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final a in attachments) AttachmentTile(attachment: a)],
    );
  }
}

class _Pending {
  final String name;
  double progress = 0;
  _Pending(this.name);
}

/// "Add file" button + the list of attached files. Files are saved as soon as
/// they are picked. [onChanged] gives the current list; [onUploadingChanged]
/// tells the parent to disable its Save/Submit button while saving.
class AttachmentPicker extends StatefulWidget {
  final List<Attachment> initial;
  final ValueChanged<List<Attachment>> onChanged;
  final ValueChanged<bool>? onUploadingChanged;
  final bool submissionOnly;
  final String classId;
  const AttachmentPicker({
    super.key,
    this.initial = const [],
    required this.onChanged,
    this.onUploadingChanged,
    this.submissionOnly = false,
    required this.classId,
  });

  @override
  State<AttachmentPicker> createState() => _AttachmentPickerState();
}

class _AttachmentPickerState extends State<AttachmentPicker> {
  late final List<Attachment> _items = [...widget.initial];
  final List<_Pending> _pending = [];
  final Set<String> _sessionIds = {};
  String? _err;

  bool _validSubmissionFile(PlatformFile file) {
    if (kIsWeb || (Platform.isAndroid && DriveBridge.isConnected)) {
      return true; // Drive-backed uploads do not use the Firestore 800 KB limit.
    }
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty || bytes.length > kMaxAttachmentBytes) {
      return false;
    }

    final type = AttachmentService.contentTypeFor(file.name);

    switch (type) {
      case 'image/jpeg':
        return bytes.length >= 3 &&
            bytes[0] == 255 &&
            bytes[1] == 216 &&
            bytes[2] == 255;

      case 'image/png':
        const signature = [137, 80, 78, 71, 13, 10, 26, 10];
        if (bytes.length < signature.length) return false;
        for (var i = 0; i < signature.length; i++) {
          if (bytes[i] != signature[i]) return false;
        }
        return true;

      case 'application/pdf':
        return bytes.length >= 5 &&
            String.fromCharCodes(bytes.take(5)) == '%PDF-';

      default:
        return false;
    }
  }

  Future<void> _add() async {
    List<PlatformFile> files;
    try {
      files = await AttachmentService.pickFiles();
    } catch (_) {
      if (mounted) setState(() => _err = 'Could not open the file picker.');
      return;
    }
    if (files.isEmpty || !mounted) return;

    setState(() => _err = null);
    widget.onUploadingChanged?.call(true);

    if (widget.submissionOnly &&
        files.any((file) => !_validSubmissionFile(file))) {
      setState(
        () => _err =
            'Please submit a valid link or file. '
            'Accepted: JPG, PNG or PDF, up to 800 KB each.',
      );
      widget.onUploadingChanged?.call(false);
      return;
    }

    for (final f in files) {
      final p = _Pending(f.name);
      setState(() => _pending.add(p));
      try {
        final a = await AttachmentService.upload(
          f,
          classId: widget.classId,
          submissionOnly: widget.submissionOnly,
          onProgress: (v) {
            if (mounted) setState(() => p.progress = v);
          },
        );
        if (!mounted) return;
        _items.add(a);
        _sessionIds.add(a.id);
        widget.onChanged(List.of(_items));
      } catch (e) {
        if (mounted) {
          setState(() => _err = AttachmentService.describeError(e, f.name));
        }
      }
      if (!mounted) return;
      setState(() => _pending.remove(p));
    }
    if (mounted) widget.onUploadingChanged?.call(false);
  }

  Future<Attachment?> _chooseAndroidDriveFile(List<Attachment> files) async {
    if (files.isEmpty || !mounted) return null;

    return showModalBottomSheet<Attachment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Text(
                    'Choose a Google Drive file',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: files.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final file = files[index];
                      return ListTile(
                        leading: Icon(_iconFor(file)),
                        title: Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${file.contentType} · ${formatBytes(file.size)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(sheetContext, file),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _addFromDrive() async {
    if (_pending.isNotEmpty) return;
    setState(() => _err = null);
    widget.onUploadingChanged?.call(true);
    try {
      final files = await AttachmentService.pickFromGoogleDrive();
      if (!mounted || files.isEmpty) return;

      // Android lists accessible Drive files; user chooses exactly one.
      final selected = !kIsWeb && Platform.isAndroid
          ? await _chooseAndroidDriveFile(files)
          : null;
      if (!mounted) return;

      final chosen = !kIsWeb && Platform.isAndroid
          ? (selected == null ? <Attachment>[] : <Attachment>[selected])
          : files;

      if (chosen.isEmpty) return;

      final existingIds = _items.map((a) => a.driveFileId).toSet();
      final added = chosen.where((f) => !existingIds.contains(f.driveFileId));
      if (added.isEmpty) {
        setState(() => _err = 'This file is already attached.');
        return;
      }
      setState(() => _items.addAll(added));
      widget.onChanged(List.of(_items));
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    } finally {
      if (mounted) widget.onUploadingChanged?.call(false);
    }
  }

  void _remove(Attachment a) {
    setState(() => _items.remove(a));
    widget.onChanged(List.of(_items));
    // Only delete files added in this session, never ones already saved.
    if (_sessionIds.remove(a.id)) AttachmentService.deleteFile(a);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _pending.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.attach_file, size: 18, color: AppColors.textFaint),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Attachments',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Add attachment',
              enabled: !busy,
              onSelected: (source) {
                if (source == 'device') {
                  _add();
                } else if (source == 'drive') {
                  _addFromDrive();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'device',
                  child: Row(
                    children: [
                      Icon(Icons.phone_android_outlined, size: 19),
                      SizedBox(width: 10),
                      Text('Device'),
                    ],
                  ),
                ),
                if (kIsWeb || (Platform.isAndroid && DriveBridge.isConnected))
                  const PopupMenuItem(
                    value: 'drive',
                    child: Row(
                      children: [
                        Icon(Icons.add_to_drive_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('Google Drive'),
                      ],
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, size: 17),
                    const SizedBox(width: 4),
                    const Text('Attach', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 3),
                    const Icon(Icons.expand_more, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          widget.submissionOnly
              ? 'JPG, PNG or PDF · max 800 KB when saved to TaskMind'
              : 'Add files from your device or connected Google Drive',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        for (final a in _items)
          AttachmentTile(attachment: a, onRemove: () => _remove(a)),
        for (final p in _pending)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (kIsWeb || (Platform.isAndroid && DriveBridge.isConnected))
                      ? 'Uploading ${p.name} to Google Drive...'
                      : 'Saving ${p.name}...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: p.progress == 0 ? null : p.progress,
                ),
              ],
            ),
          ),
        if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _err!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
