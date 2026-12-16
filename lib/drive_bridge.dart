import 'dart:typed_data';

import 'drive_bridge_stub.dart'
    if (dart.library.io) 'drive_bridge_android.dart'
    if (dart.library.js_interop) 'drive_bridge_web.dart'
    as impl;

/// Small platform-neutral facade around the web-only Google Drive bridge.
class DriveBridge {
  static bool get isConnected => impl.isConnected();

  static Future<bool> connect() => impl.connect();

  static Future<void> disconnect() async => await impl.disconnect();

  static Future<bool> initialize() => impl.initialize();

  static Future<List<Map<String, dynamic>>> pickFiles() => impl.pickFiles();

  static Future<Map<String, dynamic>> uploadBytes(
    Uint8List bytes,
    String fileName,
    String mimeType,
  ) => impl.uploadBytes(bytes, fileName, mimeType);
}
