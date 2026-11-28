import 'dart:convert';
import 'dart:js_interop';

@JS('taskMindDrive.initialize')
external JSPromise<JSBoolean> _initialize();

@JS('taskMindDrive.authorize')
external JSPromise<JSBoolean> _authorize();

@JS('taskMindDrive.openPickerJson')
external JSPromise<JSString> _openPickerJson();

@JS('taskMindDrive.uploadBase64')
external JSPromise<JSString> _uploadBase64(
  JSString base64Data,
  JSString fileName,
  JSString mimeType,
);

Future<bool> initialize() async {
  return (await _initialize().toDart).toDart;
}

Future<bool> authorize() async {
  return (await _authorize().toDart).toDart;
}

Future<List<Map<String, dynamic>>> openPicker() async {
  final result = await _openPickerJson().toDart;
  final decoded = jsonDecode(result.toDart);

  if (decoded is! List) {
    throw StateError('Invalid Google Picker response.');
  }

  return decoded
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

Future<Map<String, dynamic>> uploadBytes(
  String base64Data,
  String fileName,
  String mimeType,
) async {
  final result = await _uploadBase64(
    base64Data.toJS,
    fileName.toJS,
    mimeType.toJS,
  ).toDart;

  final decoded = jsonDecode(result.toDart);

  if (decoded is! Map) {
    throw StateError('Invalid Google Drive upload response.');
  }

  return Map<String, dynamic>.from(decoded);
}
