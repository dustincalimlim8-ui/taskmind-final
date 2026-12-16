import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('taskMindDrive.initialize')
external JSPromise<JSBoolean> _initializeDrive();

@JS('taskMindDrive.openPicker')
external JSPromise<JSArray<JSObject>> _openDrivePicker();

@JS('taskMindDrive.uploadBase64')
external JSPromise<JSObject> _uploadBase64(
  JSString base64,
  JSString fileName,
  JSString mimeType,
);

extension type _DrivePickerFile._(JSObject _) implements JSObject {
  external String get id;
  external String get name;
  external String get mimeType;
  external String get url;
  external JSNumber? get size;
}

extension type _DriveUploadedFile._(JSObject _) implements JSObject {
  external String get id;
  external String get name;
  external String get mimeType;
  external String get webViewLink;
  external JSNumber? get size;
}

Future<bool> initialize() async {
  final result = await _initializeDrive().toDart;
  return result.toDart;
}

Future<List<Map<String, dynamic>>> pickFiles() async {
  await initialize();
  final picked = (await _openDrivePicker().toDart).toDart;
  return picked.map((raw) {
    final file = _DrivePickerFile._(raw);
    return <String, dynamic>{
      'id': file.id,
      'name': file.name,
      'mimeType': file.mimeType,
      'url': file.url,
      'size': file.size?.toDartInt ?? 0,
    };
  }).toList();
}

Future<Map<String, dynamic>> uploadBytes(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  await initialize();
  final result = _DriveUploadedFile._(
    await _uploadBase64(
      base64Encode(bytes).toJS,
      fileName.toJS,
      mimeType.toJS,
    ).toDart,
  );
  return <String, dynamic>{
    'id': result.id,
    'name': result.name,
    'mimeType': result.mimeType,
    'url': result.webViewLink,
    'size': result.size?.toDartInt ?? bytes.length,
  };
}

@JS('taskMindDrive.authorize')
external JSPromise<JSBoolean> _authorizeDrive();

@JS('taskMindDrive.isConnected')
external JSBoolean _isDriveConnected();

@JS('taskMindDrive.disconnect')
external void _disconnectDrive();

bool isConnected() {
  try {
    return _isDriveConnected().toDart;
  } catch (_) {
    return false;
  }
}

Future<bool> connect() async {
  final result = await _authorizeDrive().toDart;
  return result.toDart;
}

Future<void> disconnect() async {
  _disconnectDrive();
}
