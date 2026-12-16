import 'dart:typed_data';

Future<bool> initialize() async => false;

Future<List<Map<String, dynamic>>> pickFiles() async {
  throw UnsupportedError(
    'Google Drive Picker is available in the TaskMind web app.',
  );
}

Future<Map<String, dynamic>> uploadBytes(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  throw UnsupportedError(
    'Google Drive uploads are available in the TaskMind web app.',
  );
}

bool isConnected() => false;

Future<bool> connect() async => false;

Future<void> disconnect() async {}
