Future<bool> initialize() async => false;

Future<bool> authorize() async {
  throw UnsupportedError(
    'Google Drive native authentication is not implemented on this platform.',
  );
}

Future<List<Map<String, dynamic>>> openPicker() async {
  throw UnsupportedError(
    'Google Drive Picker is currently available on the web only.',
  );
}

Future<Map<String, dynamic>> uploadBytes(
  String base64Data,
  String fileName,
  String mimeType,
) async {
  throw UnsupportedError(
    'Google Drive upload is currently available on the web only.',
  );
}
