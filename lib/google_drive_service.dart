import 'dart:typed_data';
import 'dart:convert';

import 'google_drive_service_stub.dart'
    if (dart.library.js_interop) 'google_drive_service_web.dart'
    as platform;

/// Represents a Google Drive file selected or uploaded through TaskMind.
class DriveFile {
  final String id;
  final String name;
  final String mimeType;
  final String url;
  final int size;

  const DriveFile({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.url,
    required this.size,
  });

  factory DriveFile.fromMap(Map<String, dynamic> map) {
    return DriveFile(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Untitled file',
      mimeType: map['mimeType']?.toString() ?? 'application/octet-stream',
      url: map['url']?.toString() ?? map['webViewLink']?.toString() ?? '',
      size:
          int.tryParse(map['size']?.toString() ?? '') ??
          int.tryParse(map['sizeBytes']?.toString() ?? '') ??
          0,
    );
  }
}

class GoogleDriveService {
  GoogleDriveService._();

  static Future<bool> initialize() => platform.initialize();

  static Future<bool> authorize() => platform.authorize();

  static Future<List<DriveFile>> openPicker() async {
    final results = await platform.openPicker();

    return results
        .map(DriveFile.fromMap)
        .where((file) => file.id.isNotEmpty)
        .toList();
  }

  static Future<DriveFile> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('Cannot upload an empty file.');
    }

    final encoded = base64Encode(bytes);

    final result = await platform.uploadBytes(encoded, fileName, mimeType);

    return DriveFile.fromMap(result);
  }
}
