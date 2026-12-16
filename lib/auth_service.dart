import 'package:http/http.dart' as http;

import 'dart:convert';

import 'drive_bridge.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_data.dart';

class UserRole {
  static const String student = 'student';
  static const String instructor = 'instructor';

  static String label(String role) =>
      role == instructor ? 'Instructor' : 'Student';
}

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String bio;
  final Uint8List? photoBytes;
  final String role; // 'student' or 'instructor'

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.bio = '',
    this.photoBytes,
    this.role = UserRole.student,
  });

  bool get isInstructor => role == UserRole.instructor;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  AppUser copyWith({String? name, String? bio}) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email,
      bio: bio ?? this.bio,
      photoBytes: photoBytes,
      role: role,
    );
  }
}

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static final ValueNotifier<AppUser?> currentUserNotifier =
      ValueNotifier<AppUser?>(null);

  static AppUser? get currentUser => currentUserNotifier.value;
  static set currentUser(AppUser? user) => currentUserNotifier.value = user;

  static DocumentReference<Map<String, dynamic>> _profileRef(String uid) =>
      _db.collection('users').doc(uid);

  /// Called once from main(): if Firebase still has a logged-in user
  /// (e.g. after refreshing the page), load their profile and data.
  // Recover missing legacy student profiles safely.
  static Future<void> _ensureUserProfile(User fbUser) async {
    final ref = _profileRef(fbUser.uid);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (snapshot.exists) return;

      final email = fbUser.email;

      if (email == null || email.trim().isEmpty) {
        throw StateError('Account email is missing.');
      }

      final displayName = fbUser.displayName?.trim();

      final name = displayName != null && displayName.isNotEmpty
          ? displayName
          : email.split('@').first;

      transaction.set(ref, {
        'name': name,
        'email': email,
        'bio': '',
        'role': UserRole.student,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    debugPrint('User profile check completed.');
  }

  static Future<void> _syncDirectory(String uid) async {
    if (_auth.currentUser?.uid != uid) return;

    try {
      final profile = await _profileRef(uid).get();
      final name = profile.data()?['name'];

      if (name is! String || name.trim().isEmpty || name.length > 150) {
        return;
      }

      await _db.collection('user_directory').doc(uid).set({'name': name});
    } catch (e) {
      debugPrint('Directory synchronization failed: $e');
    }
  }

  static Future<void> restoreSession() async {
    try {
      final fbUser = await _auth.authStateChanges().first;
      if (fbUser == null) return;
      await _ensureUserProfile(fbUser);
      final profileCheck = await _profileRef(fbUser.uid).get();
      final savedRole = profileCheck.data()?['role'];

      if (!profileCheck.exists ||
          (savedRole != UserRole.student && savedRole != UserRole.instructor)) {
        await _auth.signOut();
        throw StateError('Invalid account profile.');
      }

      await _startSession(fbUser);
    } catch (e) {
      debugPrint('restoreSession failed: $e');
    }
  }

  static Future<void> _startSession(
    User fbUser, {
    String? fallbackName,
    String? fallbackRole,
  }) async {
    String name =
        fbUser.displayName ??
        fallbackName ??
        (fbUser.email ?? 'User').split('@').first;
    String bio = '';
    Uint8List? photoBytes;
    // Old accounts that have no role saved are treated as students.
    String role = fallbackRole ?? UserRole.student;

    try {
      final snap = await _profileRef(fbUser.uid).get();
      final data = snap.data();
      if (data != null) {
        name = (data['name'] as String?) ?? name;
        bio = (data['bio'] as String?) ?? '';
        role = (data['role'] as String?) ?? role;
        final photo = data['profilePhoto'];
        if (photo is Blob) photoBytes = photo.bytes;
      }
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }

    currentUser = AppUser(
      uid: fbUser.uid,
      name: name,
      email: fbUser.email ?? '',
      bio: bio,
      role: role,
      photoBytes: photoBytes,
    );
    await _syncDirectory(fbUser.uid);

    if (!kIsWeb) {
      try {
        await DriveBridge.initialize();
      } catch (e) {
        debugPrint('Google Drive restoration skipped: $e');
      }
    }

    AppData.start(fbUser.uid);
  }

  /// Returns an error message, or null on success.
  static Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = cred.user!;
      final cleanName = name.trim();

      await fbUser.updateDisplayName(cleanName);
      await _profileRef(fbUser.uid).set({
        'name': cleanName,
        'email': fbUser.email,
        'bio': '',
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // NOTE: demo/sample data is no longer seeded. Classes now come from
      // real instructors, so new accounts start empty.

      await _startSession(fbUser, fallbackName: cleanName, fallbackRole: role);
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return 'Database permission denied. Check your Firestore rules.';
      }
      return 'Database error: ${e.message ?? e.code}';
    } catch (e) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Returns an error message, or null on success.
  /// [role] is the login tab the user picked (student / instructor).
  static Future<String?> login({
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = cred.user!;

      await _ensureUserProfile(fbUser);

      // Make sure they used the correct login tab.
      final snap = await _profileRef(fbUser.uid).get();
      final actualRole = snap.data()?['role'];

      if (!snap.exists ||
          (actualRole != UserRole.student &&
              actualRole != UserRole.instructor)) {
        await _auth.signOut();
        return 'Account profile is incomplete. Please contact support.';
      }

      if (actualRole != role) {
        await _auth.signOut();
        return 'This account is registered as an '
            '${UserRole.label(actualRole)}. Please use the '
            '${UserRole.label(actualRole)} tab to log in.';
      }

      final profileCheck = await _profileRef(fbUser.uid).get();
      final savedRole = profileCheck.data()?['role'];

      if (!profileCheck.exists ||
          (savedRole != UserRole.student && savedRole != UserRole.instructor)) {
        await _auth.signOut();
        throw StateError('Invalid account profile.');
      }

      await _startSession(fbUser);
      return null;
    } on FirebaseAuthException catch (e) {
      return _messageFor(e);
    } catch (e) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Sends a password reset email. Returns an error message, or null on success.
  static Future<String?> sendPasswordReset(String email) async {
    try {
      final response = await http
          .post(
            Uri.parse(
              'https://taskmind-mail-backend.onrender.com/api/password-reset',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim()}),
          )
          .timeout(const Duration(seconds: 120));

      if (response.statusCode == 200) {
        return null;
      }

      if (response.statusCode == 429) {
        return 'Too many requests. Please try again later.';
      }

      if (response.statusCode == 400) {
        return 'Please enter a valid email address.';
      }

      return 'Password reset service is temporarily unavailable. Please try again.';
    } catch (_) {
      return 'Unable to connect to the password reset service. Please try again later.';
    }
  }

  static Future<void> logout() async {
    AppData.stop();
    currentUser = null;
    await _auth.signOut();
  }

  static Future<void> updateProfile({String? name, String? bio}) async {
    final current = currentUser;

    if (current == null || _auth.currentUser?.uid != current.uid) {
      throw StateError('Please sign in again.');
    }

    final cleanName = (name ?? current.name).trim();

    if (cleanName.isEmpty || cleanName.length > 150) {
      throw ArgumentError('Invalid full name.');
    }

    final updated = current.copyWith(name: cleanName, bio: bio?.trim());

    final batch = _db.batch();

    batch.update(_profileRef(current.uid), {
      'name': updated.name,
      'bio': updated.bio,
    });

    batch.set(_db.collection('user_directory').doc(current.uid), {
      'name': updated.name,
    });

    await batch.commit();

    final latest = currentUser;

    if (latest == null ||
        latest.uid != current.uid ||
        _auth.currentUser?.uid != current.uid) {
      return;
    }

    currentUser = latest.copyWith(name: updated.name, bio: updated.bio);

    try {
      await _auth.currentUser?.updateDisplayName(updated.name);
    } catch (e) {
      debugPrint('Auth display name synchronization failed: $e');
    }
  }

  static Future<void> updateProfilePhoto(Uint8List? bytes) async {
    final user = currentUser;

    if (user == null || _auth.currentUser?.uid != user.uid) {
      throw StateError('Please sign in again.');
    }

    if (bytes != null && bytes.lengthInBytes > 800 * 1024) {
      throw ArgumentError('Maximum size is 800 KB.');
    }

    await _profileRef(user.uid).update({
      'profilePhoto': bytes == null ? FieldValue.delete() : Blob(bytes),
    });

    final latest = currentUser;

    if (latest == null || latest.uid != user.uid) return;

    currentUser = AppUser(
      uid: latest.uid,
      name: latest.name,
      email: latest.email,
      bio: latest.bio,
      role: latest.role,
      photoBytes: bytes,
    );
  }

  static String _messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'No account found with this email. Please sign up first.';
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Please log in.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in the Firebase Console.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
