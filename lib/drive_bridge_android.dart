import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

final _google = GoogleSignIn.instance;

const _scopes = ['https://www.googleapis.com/auth/drive.file'];

Future<void>? _initialization;
GoogleSignInAccount? _account;
String? _ownerUid;
bool _connecting = false;
int _generation = 0;
Future<void>? _signingOut;

bool isConnected() =>
    Platform.isAndroid &&
    _account != null &&
    _ownerUid != null &&
    _ownerUid == FirebaseAuth.instance.currentUser?.uid;

Future<bool> initialize() async {
  if (!Platform.isAndroid) return false;

  await (_initialization ??= _google.initialize());

  if (_account != null && _ownerUid == FirebaseAuth.instance.currentUser?.uid) {
    return true;
  }

  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;

  try {
    final attempt = _google.attemptLightweightAuthentication();
    if (attempt == null) return false;

    final account = await attempt;
    if (account == null || FirebaseAuth.instance.currentUser?.uid != uid) {
      return false;
    }

    final authorization = await account.authorizationClient
        .authorizationForScopes(_scopes);

    if (authorization == null ||
        authorization.accessToken.isEmpty ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      return false;
    }

    _account = account;
    _ownerUid = uid;
    return true;
  } catch (e) {
    print('Google Drive restoration failed: $e');
    return false;
  }
}

Future<bool> connect() async {
  if (!Platform.isAndroid || _connecting) return false;
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;

  _connecting = true;
  final generation = ++_generation;
  try {
    if (_signingOut != null) await _signingOut;
    await initialize();
    final account = await _google.authenticate();
    final authorization =
        await account.authorizationClient.authorizationForScopes(_scopes) ??
        await account.authorizationClient.authorizeScopes(_scopes);

    if (generation != _generation ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      await _google.signOut();
      return false;
    }
    if (authorization.accessToken.isEmpty) return false;

    _account = account;
    _ownerUid = uid;
    return true;
  } finally {
    _connecting = false;
  }
}

Future<void> disconnect() async {
  _generation++;
  _account = null;
  _ownerUid = null;
  if (!Platform.isAndroid || _initialization == null) return;

  final operation = () async {
    await _initialization;
    await _google.signOut();
  }();
  _signingOut = operation;
  try {
    await operation;
  } finally {
    if (identical(_signingOut, operation)) _signingOut = null;
  }
}

Future<String> _accessToken() async {
  if (!isConnected()) {
    throw StateError(
      'Connect your Google Drive account first in TaskMind settings.',
    );
  }
  final account = _account!;
  final authorization =
      await account.authorizationClient.authorizationForScopes(_scopes) ??
      await account.authorizationClient.authorizeScopes(_scopes);
  if (authorization.accessToken.isEmpty) {
    throw StateError(
      'Google Drive authorization expired. Please reconnect Google Drive.',
    );
  }
  return authorization.accessToken;
}

String _apiError(http.Response response) {
  try {
    final decoded = jsonDecode(response.body);
    if (decoded is Map) {
      final error = decoded['error'];
      if (error is Map && error['message'] != null) {
        return error['message'].toString();
      }
    }
  } catch (_) {}
  return 'Google Drive request failed (${response.statusCode}).';
}

/// Lists only files that the app can access under the drive.file scope.
Future<List<Map<String, dynamic>>> pickFiles() async {
  if (!Platform.isAndroid) {
    throw UnsupportedError('Android Google Drive selection only.');
  }
  final token = await _accessToken();
  final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
    'q': 'trashed = false',
    'pageSize': '100',
    'orderBy': 'modifiedTime desc',
    'fields': 'files(id,name,mimeType,size,webViewLink)',
  });
  final response = await http
      .get(uri, headers: {'Authorization': 'Bearer $token'})
      .timeout(const Duration(seconds: 30));

  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StateError(_apiError(response));
  }
  final decoded = jsonDecode(response.body);
  final rawFiles = decoded is Map ? decoded['files'] : null;
  if (rawFiles is! List) return const [];

  return rawFiles
      .whereType<Map>()
      .map((file) {
        final id = (file['id'] ?? '').toString();
        final sizeValue = file['size'];
        final size = sizeValue is num
            ? sizeValue.toInt()
            : int.tryParse(sizeValue?.toString() ?? '') ?? 0;
        return <String, dynamic>{
          'id': id,
          'name': (file['name'] ?? 'Google Drive file').toString(),
          'mimeType': (file['mimeType'] ?? 'application/octet-stream')
              .toString(),
          'size': size,
          'url': (file['webViewLink'] ?? 'https://drive.google.com/open?id=$id')
              .toString(),
        };
      })
      .where((file) => (file['id'] as String).isNotEmpty)
      .toList();
}

/// Uploads bytes and metadata to the connected user's Google Drive.
Future<Map<String, dynamic>> uploadBytes(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  if (!Platform.isAndroid) {
    throw UnsupportedError('Android Google Drive upload only.');
  }
  if (bytes.isEmpty) throw ArgumentError('The selected file is empty.');

  final token = await _accessToken();
  final boundary = 'taskmind_${DateTime.now().microsecondsSinceEpoch}';
  final metadata = jsonEncode({'name': fileName, 'mimeType': mimeType});
  final body = <int>[
    ...'--$boundary\r\n'.codeUnits,
    ...'Content-Type: application/json; charset=UTF-8\r\n\r\n'.codeUnits,
    ...utf8.encode(metadata),
    ...'\r\n--$boundary\r\n'.codeUnits,
    ...'Content-Type: $mimeType\r\n\r\n'.codeUnits,
    ...bytes,
    ...'\r\n--$boundary--'.codeUnits,
  ];

  final uri = Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
    'uploadType': 'multipart',
    'fields': 'id,name,mimeType,size,webViewLink',
  });
  final response = await http
      .post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: body,
      )
      .timeout(const Duration(seconds: 90));

  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StateError(_apiError(response));
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map || decoded['id'] == null) {
    throw StateError('Google Drive uploaded the file but returned no file ID.');
  }

  final id = decoded['id'].toString();
  final sizeValue = decoded['size'];
  final size = sizeValue is num
      ? sizeValue.toInt()
      : int.tryParse(sizeValue?.toString() ?? '') ?? bytes.length;

  return <String, dynamic>{
    'id': id,
    'name': (decoded['name'] ?? fileName).toString(),
    'mimeType': (decoded['mimeType'] ?? mimeType).toString(),
    'size': size,
    'url': (decoded['webViewLink'] ?? 'https://drive.google.com/open?id=$id')
        .toString(),
  };
}
