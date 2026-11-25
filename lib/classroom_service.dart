import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'attachments.dart';
import 'auth_service.dart';

DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : null;
List<String> _strs(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : [];
int _newest(DateTime? a, DateTime? b) =>
    (b ?? DateTime.now()).compareTo(a ?? DateTime.now());

// ───────────────────────── Models ─────────────────────────

class ClassRoom {
  final String id;
  final String name;
  final String section;
  final String room;
  final String instructorId;
  final String instructorName;
  final String joinCode;
  final int colorValue;
  final int credits;
  final List<String> studentIds;
  final DateTime? createdAt;

  const ClassRoom({
    required this.id,
    required this.name,
    required this.section,
    required this.room,
    required this.instructorId,
    required this.instructorName,
    required this.joinCode,
    required this.colorValue,
    this.credits = 3,
    required this.studentIds,
    this.createdAt,
  });

  Color get color => Color(colorValue);

  factory ClassRoom.fromDoc(dynamic d) {
    final m = d.data() ?? {};
    return ClassRoom(
      id: d.id,
      name: m['name'] as String? ?? '',
      section: m['section'] as String? ?? '',
      room: m['room'] as String? ?? '',
      instructorId: m['instructorId'] as String? ?? '',
      instructorName: m['instructorName'] as String? ?? '',
      joinCode: m['joinCode'] as String? ?? '',
      colorValue: (m['colorValue'] as num?)?.toInt() ?? 0xFF1E8E3E,
      credits: (m['credits'] as num?)?.toInt() ?? 3,
      studentIds: _strs(m['studentIds']),
      createdAt: _dt(m['createdAt']),
    );
  }
}

class Announcement {
  final String id;
  final String classId;
  final String authorName;
  final String text;
  final DateTime? createdAt;

  const Announcement({
    required this.id,
    required this.classId,
    required this.authorName,
    required this.text,
    this.createdAt,
  });

  factory Announcement.fromDoc(dynamic d) {
    final m = d.data() ?? {};
    return Announcement(
      id: d.id,
      classId: m['classId'] as String? ?? '',
      authorName: m['authorName'] as String? ?? '',
      text: m['text'] as String? ?? '',
      createdAt: _dt(m['createdAt']),
    );
  }
}

class ClassWork {
  final String id;
  final String classId;
  final String title;
  final String instructions;
  final int points;
  final DateTime? dueDate;
  final bool lockAfterDue;
  final List<String> links;
  final List<Attachment> attachments;
  final DateTime? createdAt;

  const ClassWork({
    required this.id,
    required this.classId,
    required this.title,
    required this.instructions,
    required this.points,
    required this.dueDate,
    required this.lockAfterDue,
    required this.links,
    this.attachments = const [],
    this.createdAt,
  });

  factory ClassWork.fromDoc(dynamic d) {
    final m = d.data() ?? {};
    return ClassWork(
      id: d.id,
      classId: m['classId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      instructions: m['instructions'] as String? ?? '',
      points: (m['points'] as num?)?.toInt() ?? 100,
      dueDate: _dt(m['dueDate']),
      lockAfterDue: m['lockAfterDue'] as bool? ?? false,
      links: _strs(m['links']),
      attachments: Attachment.listFrom(m['attachments']),
      createdAt: _dt(m['createdAt']),
    );
  }
}

class Submission {
  final String id;
  final String classId;
  final String workId;
  final String studentId;
  final String studentName;
  final List<String> links;
  final List<Attachment> attachments;
  final String note;
  final DateTime? submittedAt;
  final double? grade;
  final String feedback;

  const Submission({
    required this.id,
    required this.classId,
    required this.workId,
    required this.studentId,
    required this.studentName,
    required this.links,
    this.attachments = const [],
    required this.note,
    this.submittedAt,
    this.grade,
    this.feedback = '',
  });

  factory Submission.fromDoc(dynamic d) {
    final m = d.data() ?? {};
    return Submission(
      id: d.id,
      classId: m['classId'] as String? ?? '',
      workId: m['workId'] as String? ?? '',
      studentId: m['studentId'] as String? ?? '',
      studentName: m['studentName'] as String? ?? '',
      links: _strs(m['links']),
      attachments: Attachment.listFrom(m['attachments']),
      note: m['note'] as String? ?? '',
      submittedAt: _dt(m['submittedAt']),
      grade: (m['grade'] as num?)?.toDouble(),
      feedback: m['feedback'] as String? ?? '',
    );
  }
}

class AppNotification {
  final String id;
  final String fromName;
  final String text;
  final String classId;
  final String? workId;
  final DateTime? createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.fromName,
    required this.text,
    required this.classId,
    this.workId,
    this.createdAt,
    this.read = false,
  });

  factory AppNotification.fromDoc(dynamic d) {
    final m = d.data() ?? {};
    return AppNotification(
      id: d.id,
      fromName: m['fromName'] as String? ?? '',
      text: m['text'] as String? ?? '',
      classId: m['classId'] as String? ?? '',
      workId: m['workId'] as String?,
      createdAt: _dt(m['createdAt']),
      read: m['read'] as bool? ?? false,
    );
  }
}

// ───────────────────────── Status logic ─────────────────────────

enum WorkStatus { assigned, missing, turnedIn, late, graded }

extension WorkStatusX on WorkStatus {
  String get label {
    switch (this) {
      case WorkStatus.assigned:
        return 'Assigned';
      case WorkStatus.missing:
        return 'Missing';
      case WorkStatus.turnedIn:
        return 'Turned in';
      case WorkStatus.late:
        return 'Turned in late';
      case WorkStatus.graded:
        return 'Graded';
    }
  }

  Color get color {
    switch (this) {
      case WorkStatus.assigned:
        return const Color(0xFF1A73E8);
      case WorkStatus.missing:
        return const Color(0xFFD93025);
      case WorkStatus.turnedIn:
        return const Color(0xFF188038);
      case WorkStatus.late:
        return const Color(0xFFE37400);
      case WorkStatus.graded:
        return const Color(0xFF0D8043);
    }
  }
}

WorkStatus statusOf(ClassWork w, Submission? s, DateTime now) {
  final due = w.dueDate;
  if (s != null) {
    if (s.grade != null) return WorkStatus.graded;
    if (due != null && s.submittedAt != null && s.submittedAt!.isAfter(due)) {
      return WorkStatus.late;
    }
    return WorkStatus.turnedIn;
  }
  if (due != null && now.isAfter(due)) return WorkStatus.missing;
  return WorkStatus.assigned;
}

bool isOpen(ClassWork w, DateTime now) =>
    !(w.lockAfterDue && w.dueDate != null && now.isAfter(w.dueDate!));

// ───────────────────────── Service ─────────────────────────

class Classroom {
  Classroom._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static AppUser get me => AuthService.currentUser!;

  static const List<int> palette = [
    0xFF0277BD,
    0xFF3367D6,
    0xFF1E8E3E,
    0xFF5F6368,
    0xFF7B1FA2,
    0xFFE65100,
    0xFF00897B,
    0xFFC2185B,
  ];

  static String _code() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  static Future<String?> _guard(Future<void> Function() f) async {
    try {
      await f();
      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return 'Not allowed (the deadline may have passed, or you lack permission).';
      }
      return 'Error: ${e.message ?? e.code}';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ── Classes ──

  static Stream<List<ClassRoom>> myClasses() {
    final col = _db.collection('classes');
    final q = me.isInstructor
        ? col.where('instructorId', isEqualTo: me.uid)
        : col.where('studentIds', arrayContains: me.uid);
    return q.snapshots().map((s) {
      final list = s.docs.map(ClassRoom.fromDoc).toList();
      list.sort((a, b) => _newest(b.createdAt, a.createdAt));
      return list;
    });
  }

  static Stream<ClassRoom?> classStream(String id) => _db
      .collection('classes')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? ClassRoom.fromDoc(d) : null);

  static Future<String?> createClass({
    required String name,
    String section = '',
    String room = '',
    required int colorValue,
  }) {
    return _guard(() async {
      final ref = _db.collection('classes').doc();
      var code = _code();
      for (var i = 0; i < 5; i++) {
        final ex = await _db.collection('class_codes').doc(code).get();
        if (!ex.exists) break;
        code = _code();
      }
      final batch = _db.batch();
      batch.set(ref, {
        'name': name,
        'section': section,
        'room': room,
        'colorValue': colorValue,
        'credits': 3,
        'instructorId': me.uid,
        'instructorName': me.name,
        'joinCode': code,
        'studentIds': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('class_codes').doc(code), {
        'classId': ref.id,
        'instructorId': me.uid,
      });
      await batch.commit();
    });
  }

  static Future<String?> joinClass(String raw) async {
    final code = raw.trim().toUpperCase();

    if (me.isInstructor) {
      return 'Instructor accounts cannot join a class.';
    }

    if (code.isEmpty) {
      return 'Please enter a class code.';
    }

    String stage = 'initialization';

    try {
      debugPrint('===== JOIN CLASS DIAGNOSTIC =====');
      debugPrint('Current UID: ${me.uid}');
      debugPrint('Current role: ${me.role}');

      stage = 'profile lookup';

      final profile = await _db.collection('users').doc(me.uid).get();

      debugPrint('Profile exists: ${profile.exists}');
      debugPrint('Database role: ${profile.data()?['role']}');

      stage = 'class code lookup';

      final c = await _db.collection('class_codes').doc(code).get();

      debugPrint('Class code exists: ${c.exists}');

      if (!c.exists) {
        return 'No class found with that code.';
      }

      final classId = c.data()!['classId'] as String;

      debugPrint('Target classroom ID: $classId');

      stage = 'membership update';

      await _db.collection('classes').doc(classId).update({
        'studentIds': FieldValue.arrayUnion([me.uid]),
        'joinProof': {
          'uid': me.uid,
          'code': code,
          'at': FieldValue.serverTimestamp(),
        },
      });

      debugPrint('JOIN SUCCESS');
      return null;
    } on FirebaseException catch (e) {
      debugPrint('JOIN FAILED AT: $stage');
      debugPrint('ERROR CODE: ${e.code}');
      debugPrint('ERROR MESSAGE: ${e.message}');

      return 'Could not join ($stage): ${e.message ?? e.code}';
    } catch (e) {
      debugPrint('JOIN FAILED AT: $stage');
      debugPrint('UNEXPECTED ERROR: $e');

      return 'Something went wrong during $stage.';
    }
  }

  // ── Stream (announcements) ──

  static Stream<List<Announcement>> announcements(String classId) => _db
      .collection('announcements')
      .where('classId', isEqualTo: classId)
      .snapshots()
      .map((s) {
        final l = s.docs.map(Announcement.fromDoc).toList();
        l.sort((a, b) => _newest(a.createdAt, b.createdAt));
        return l;
      });

  static Future<String?> postAnnouncement(String classId, String text) {
    return _guard(() async {
      await _db.collection('announcements').add({
        'classId': classId,
        'authorName': me.name,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _notify(
        await _studentIdsOf(classId),
        classId: classId,
        text: 'New announcement: ${text.trim()}',
      );
    });
  }

  // ── Assignments ──

  static Stream<List<ClassWork>> works(String classId) => _db
      .collection('assignments')
      .where('classId', isEqualTo: classId)
      .snapshots()
      .map(_worksFrom);

  static Stream<List<ClassWork>> worksForClasses(List<String> ids) {
    if (ids.isEmpty) return Stream.value([]);
    return _db
        .collection('assignments')
        .where('classId', whereIn: ids.take(30).toList())
        .snapshots()
        .map(_worksFrom);
  }

  static List<ClassWork> _worksFrom(dynamic s) {
    final l = (s.docs as List).map(ClassWork.fromDoc).toList();
    l.sort((a, b) => _newest(a.createdAt, b.createdAt));
    return l;
  }

  static Stream<ClassWork?> work(String id) => _db
      .collection('assignments')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? ClassWork.fromDoc(d) : null);

  static Future<String?> createWork({
    required String classId,
    required String title,
    required String instructions,
    required int points,
    required DateTime? dueDate,
    required bool lockAfterDue,
    required List<String> links,
    List<Attachment> attachments = const [],
  }) {
    return _guard(() async {
      final ref = await _db.collection('assignments').add({
        'classId': classId,
        'title': title,
        'instructions': instructions,
        'points': points,
        'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate),
        'lockAfterDue': dueDate != null && lockAfterDue,
        'links': links,
        'attachments': attachments.map((a) => a.toMap()).toList(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _notify(
        await _studentIdsOf(classId),
        classId: classId,
        workId: ref.id,
        text: 'New assignment: $title',
      );
    });
  }

  static Future<String?> deleteWork(String id) =>
      _guard(() => _db.collection('assignments').doc(id).delete());

  // ── Submissions & grading ──

  static String subId(String workId, String uid) => '${workId}_$uid';

  static Stream<Submission?> mySubmission(String workId) => _db
      .collection('submissions')
      .doc(subId(workId, me.uid))
      .snapshots()
      .map((d) => d.exists ? Submission.fromDoc(d) : null);

  static Stream<List<Submission>> mySubmissions() => _db
      .collection('submissions')
      .where('studentId', isEqualTo: me.uid)
      .snapshots()
      .map((s) => s.docs.map(Submission.fromDoc).toList());

  static Stream<List<Submission>> mySubmissionsInClass(String classId) => _db
      .collection('submissions')
      .where('classId', isEqualTo: classId)
      .where('studentId', isEqualTo: me.uid)
      .snapshots()
      .map((s) => s.docs.map(Submission.fromDoc).toList());

  static Stream<List<Submission>> submissionsFor(
    String classId,
    String workId,
  ) => _db
      .collection('submissions')
      .where('classId', isEqualTo: classId)
      .where('workId', isEqualTo: workId)
      .snapshots()
      .map((s) => s.docs.map(Submission.fromDoc).toList());

  static Future<String?> submit({
    required ClassWork work,
    required List<String> links,
    List<Attachment> attachments = const [],
    required String note,
    required bool isResubmit,
  }) {
    return _guard(() async {
      final ref = _db.collection('submissions').doc(subId(work.id, me.uid));
      if (isResubmit) {
        await ref.update({
          'links': links,
          'attachments': attachments.map((a) => a.toMap()).toList(),
          'note': note,
          'submittedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await ref.set({
          'classId': work.classId,
          'workId': work.id,
          'studentId': me.uid,
          'studentName': me.name,
          'links': links,
          'attachments': attachments.map((a) => a.toMap()).toList(),
          'note': note,
          'submittedAt': FieldValue.serverTimestamp(),
        });
      }
      final c = await _db.collection('classes').doc(work.classId).get();
      final iid = c.data()?['instructorId'] as String?;
      if (iid != null) {
        await _notify(
          [iid],
          classId: work.classId,
          workId: work.id,
          text: '${me.name} turned in "${work.title}"',
        );
      }
    });
  }

  static Future<String?> grade({
    required Submission sub,
    required double? grade,
    required String feedback,
  }) {
    return _guard(() async {
      await _db.collection('submissions').doc(sub.id).update({
        'grade': grade,
        'feedback': feedback.trim(),
        'gradedAt': FieldValue.serverTimestamp(),
      });
      if (grade != null) {
        await _notify(
          [sub.studentId],
          classId: sub.classId,
          workId: sub.workId,
          text: 'Your work was graded',
        );
      }
    });
  }

  // ── People ──

  static final Map _names = {};

  static names(List<String> ids) =>
      Future.value(
        Map.fromIterable(const [], key: (k) => '$k', value: (v) => '$v'),
      ).then((out) async {
        for (final id in ids) {
          final cached = _names[id];
          if (cached != null) {
            out[id] = cached.toString();
            continue;
          }
          try {
            final d = await _db.collection('users').doc(id).get();
            final n = (d.data()?['name'] as String?) ?? 'Student';
            _names[id] = n;
            out[id] = n;
          } catch (_) {
            out[id] = 'Student';
          }
        }
        return out;
      });

  // ── Edit / class membership ──

  static Future<String?> updateWork(
    String id, {
    required String title,
    required String instructions,
    required int points,
    required DateTime? dueDate,
    required bool lockAfterDue,
    required List<String> links,
    List<Attachment> attachments = const [],
  }) {
    return _guard(() async {
      await _db.collection('assignments').doc(id).update({
        'title': title,
        'instructions': instructions,
        'points': points,
        'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate),
        'lockAfterDue': dueDate != null && lockAfterDue,
        'links': links,
        'attachments': attachments.map((a) => a.toMap()).toList(),
      });
    });
  }

  static Future<String?> leaveClass(String classId) => _guard(() async {
    await _db.collection('classes').doc(classId).update({
      'studentIds': FieldValue.arrayRemove([me.uid]),
    });
  });

  static Future<String?> removeStudent(String classId, String studentId) =>
      _guard(() async {
        await _db.collection('classes').doc(classId).update({
          'studentIds': FieldValue.arrayRemove([studentId]),
        });
      });

  static Stream<List<Submission>> submissionsForClass(String classId) => _db
      .collection('submissions')
      .where('classId', isEqualTo: classId)
      .snapshots()
      .map((s) => s.docs.map(Submission.fromDoc).toList());

  // ── In-app notifications ──

  static Future<List<String>> _studentIdsOf(String classId) async {
    final d = await _db.collection('classes').doc(classId).get();
    return _strs(d.data()?['studentIds']);
  }

  static Future<void> _notify(
    List<String> toUids, {
    required String classId,
    String? workId,
    required String text,
  }) async {
    try {
      final targets = toUids.where((u) => u != me.uid).toSet().toList();
      if (targets.isEmpty) return;
      final batch = _db.batch();
      for (final u in targets) {
        batch.set(_db.collection('notifications').doc(), {
          'toUid': u,
          'fromUid': me.uid,
          'fromName': me.name,
          'text': text,
          'classId': classId,
          'workId': workId,
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }
      await batch.commit();
    } catch (_) {}
  }

  static Stream<List<AppNotification>> myNotifications() => _db
      .collection('notifications')
      .where('toUid', isEqualTo: me.uid)
      .snapshots()
      .map((s) {
        final l = s.docs.map(AppNotification.fromDoc).toList();
        l.sort((a, b) => _newest(a.createdAt, b.createdAt));
        return l;
      });

  static Future<void> markAllRead(List<AppNotification> list) async {
    try {
      final batch = _db.batch();
      var n = 0;
      for (final x in list.where((x) => !x.read).take(400)) {
        batch.update(_db.collection('notifications').doc(x.id), {'read': true});
        n++;
      }
      if (n > 0) await batch.commit();
    } catch (_) {}
  }
}
