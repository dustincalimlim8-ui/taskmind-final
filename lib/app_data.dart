import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';


enum AssignmentStatus { pending, inProgress, completed }

extension AssignmentStatusX on AssignmentStatus {
  String get label {
    switch (this) {
      case AssignmentStatus.pending:
        return 'Pending';
      case AssignmentStatus.inProgress:
        return 'In Progress';
      case AssignmentStatus.completed:
        return 'Completed';
    }
  }

  Color get color {
    switch (this) {
      case AssignmentStatus.pending:
        return const Color(0xFFF59E0B);
      case AssignmentStatus.inProgress:
        return const Color(0xFF3B82F6);
      case AssignmentStatus.completed:
        return const Color(0xFF16A34A);
    }
  }
}

AssignmentStatus _statusFromName(String? name) =>
    AssignmentStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => AssignmentStatus.pending,
    );

class AppClass {
  final String id;
  final String title;
  final String code;
  final Color color;
  final String schedule;
  final int students;
  final int credits;
  final String instructor;
  bool archived;

  AppClass({
    required this.id,
    required this.title,
    required this.code,
    required this.color,
    required this.schedule,
    required this.students,
    required this.credits,
    required this.instructor,
    this.archived = false,
  });

  Map<String, dynamic> toMap(int createdAt) => {
        'title': title,
        'code': code,
        'color': color.toARGB32(),
        'schedule': schedule,
        'students': students,
        'credits': credits,
        'instructor': instructor,
        'archived': archived,
        'createdAt': createdAt,
      };

  factory AppClass.fromMap(String id, Map<String, dynamic> m) => AppClass(
        id: id,
        title: m['title'] as String? ?? '',
        code: m['code'] as String? ?? '',
        color: Color((m['color'] as num?)?.toInt() ?? 0xFF1E8E3E),
        schedule: m['schedule'] as String? ?? '',
        students: (m['students'] as num?)?.toInt() ?? 1,
        credits: (m['credits'] as num?)?.toInt() ?? 3,
        instructor: m['instructor'] as String? ?? 'TBA',
        archived: m['archived'] as bool? ?? false,
      );
}

class AppAttachment {
  final String name;
  final int size; // bytes
  AppAttachment({required this.name, required this.size});

  Map<String, dynamic> toMap() => {'name': name, 'size': size};
}

class AppAssignment {
  final String id;
  final String classId;
  final String title;
  final String description;
  final DateTime dueDate;
  AssignmentStatus status;
  final List<AppAttachment> attachments = [];

  AppAssignment({
    required this.id,
    required this.classId,
    required this.title,
    required this.description,
    required this.dueDate,
    this.status = AssignmentStatus.pending,
  });

  Map<String, dynamic> toMap() => {
        'classId': classId,
        'title': title,
        'description': description,
        'dueDate': Timestamp.fromDate(dueDate),
        'status': status.name,
        'attachments': attachments.map((a) => a.toMap()).toList(),
      };

  factory AppAssignment.fromMap(String id, Map<String, dynamic> m) {
    final a = AppAssignment(
      id: id,
      classId: m['classId'] as String? ?? '',
      title: m['title'] as String? ?? '',
      description: m['description'] as String? ?? '',
      dueDate: (m['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: _statusFromName(m['status'] as String?),
    );
    final raw = m['attachments'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          a.attachments.add(AppAttachment(
            name: item['name'] as String? ?? 'file',
            size: (item['size'] as num?)?.toInt() ?? 0,
          ));
        }
      }
    }
    return a;
  }
}

class AppAnnouncement {
  final String id;
  final String? classId; // null = posted to everyone, not just one class
  final String author;
  final String message;
  final DateTime postedAt;
  int likes;
  bool liked;

  AppAnnouncement({
    required this.id,
    this.classId,
    required this.author,
    required this.message,
    required this.postedAt,
    this.likes = 0,
    this.liked = false,
  });

  Map<String, dynamic> toMap() => {
        'classId': classId,
        'author': author,
        'message': message,
        'postedAt': Timestamp.fromDate(postedAt),
        'likes': likes,
        'liked': liked,
      };

  factory AppAnnouncement.fromMap(String id, Map<String, dynamic> m) =>
      AppAnnouncement(
        id: id,
        classId: m['classId'] as String?,
        author: m['author'] as String? ?? '',
        message: m['message'] as String? ?? '',
        postedAt: (m['postedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        likes: (m['likes'] as num?)?.toInt() ?? 0,
        liked: m['liked'] as bool? ?? false,
      );
}

class AppData {
  AppData._();

  static final ValueNotifier<int> version = ValueNotifier<int>(0);
  static void _touch() => version.value++;

  // These lists are kept in sync with Firestore (see start()).
  // Screens read them exactly like before.
  static final List<AppClass> classes = [];
  static final List<AppAssignment> assignments = [];
  static final List<AppAnnouncement> announcements = [];

  // ── Firestore plumbing ──────────────────────────────────────────

  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static String? _uid;
  static final List<StreamSubscription<dynamic>> _subs = [];

  static CollectionReference<Map<String, dynamic>> _col(String name) =>
      _db.collection('users').doc(_uid).collection(name);

  static void _onError(Object e) => debugPrint('Firestore error: $e');

  static void _run(Future<void> f) {
    f.catchError((Object e) {
      debugPrint('Firestore write failed: $e');
    });
  }

  /// Start listening to the signed-in user's data.
  static void start(String uid) {
    stop();
    classes.clear();
    assignments.clear();
    announcements.clear();
    _uid = uid;

    _subs.add(_col('classes').orderBy('createdAt').snapshots().listen((snap) {
      classes
        ..clear()
        ..addAll(snap.docs.map((d) => AppClass.fromMap(d.id, d.data())));
      _touch();
    }, onError: _onError));

    _subs.add(_col('assignments').snapshots().listen((snap) {
      assignments
        ..clear()
        ..addAll(snap.docs.map((d) => AppAssignment.fromMap(d.id, d.data())));
      _touch();
    }, onError: _onError));

    _subs.add(_col('announcements')
        .orderBy('postedAt', descending: true)
        .snapshots()
        .listen((snap) {
      announcements
        ..clear()
        ..addAll(
            snap.docs.map((d) => AppAnnouncement.fromMap(d.id, d.data())));
      _touch();
    }, onError: _onError));
  }

  /// Stop listening (on logout).
  static void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _uid = null;
  }

  // ── Sample data for brand-new accounts ──────────────────────────

  static Future<void> seedDemoData(String uid) async {
    final userRef = _db.collection('users').doc(uid);
    final batch = _db.batch();
    final base = DateTime.now().millisecondsSinceEpoch;

    var i = 0;
    for (final c in _demoClasses()) {
      batch.set(userRef.collection('classes').doc(c.id), c.toMap(base + i++));
    }
    for (final a in _demoAssignments()) {
      batch.set(userRef.collection('assignments').doc(a.id), a.toMap());
    }
    for (final n in _demoAnnouncements()) {
      batch.set(userRef.collection('announcements').doc(n.id), n.toMap());
    }
    await batch.commit();
  }

  static List<AppClass> _demoClasses() => [
        AppClass(
          id: 'appdev',
          title: 'App. Development & Emerging Tech',
          code: 'BSIT - 3A',
          color: const Color(0xFF1E8E3E),
          schedule: 'Tue - Wed, 8:00 AM',
          students: 45,
          credits: 4,
          instructor: 'Prof. Ryan Jay Fermo',
        ),
        AppClass(
          id: 'ias',
          title: 'Information Assurance & Security',
          code: 'BSIT - 3B',
          color: const Color(0xFF1A73E8),
          schedule: 'Wed, 10:00 AM',
          students: 32,
          credits: 3,
          instructor: 'Prof. Jasmine De Guzman',
        ),
        AppClass(
          id: 'webtech',
          title: 'Web Systems & Technologies',
          code: 'BSIT - 2A',
          color: const Color(0xFF7B1FA2),
          schedule: 'Fri, 1:00 PM',
          students: 28,
          credits: 4,
          instructor: 'Prof. Maria Clariza Estoesta',
        ),
        AppClass(
          id: 'dbms',
          title: 'Database Management Systems',
          code: 'BSIT - 2B',
          color: const Color(0xFFE65100),
          schedule: 'Mon, 9:00 AM',
          students: 60,
          credits: 4,
          instructor: 'Prof. Maria Clariza Estoesta',
        ),
      ];

  static List<AppAssignment> _demoAssignments() => [
        AppAssignment(
          id: 'a1',
          classId: 'appdev',
          title: 'Flutter UI App Shell & Dashboard',
          description:
              'Build the app shell, dashboard, and navigation for the student portal project.',
          dueDate: DateTime.now().add(const Duration(days: 1)),
          status: AssignmentStatus.pending,
        ),
        AppAssignment(
          id: 'a2',
          classId: 'ias',
          title: 'Threat Analysis & Info Security Case Study',
          description:
              'Identify three real-world security threats and describe how each could be mitigated.',
          dueDate: DateTime.now().add(const Duration(days: 2)),
          status: AssignmentStatus.inProgress,
        ),
        AppAssignment(
          id: 'a3',
          classId: 'webtech',
          title: 'Responsive Website Project',
          description:
              'Design and build a responsive landing page that adapts to mobile, tablet, and desktop.',
          dueDate: DateTime.now().add(const Duration(days: 4)),
          status: AssignmentStatus.pending,
        ),
        AppAssignment(
          id: 'a4',
          classId: 'dbms',
          title: 'ER Diagram & Database Schema',
          description:
              'Submit an entity-relationship diagram and a matching normalized schema for the case study.',
          dueDate: DateTime.now().subtract(const Duration(days: 3)),
          status: AssignmentStatus.completed,
        ),
        AppAssignment(
          id: 'a5',
          classId: 'dbms',
          title: 'Normalization Exercise',
          description:
              'Normalize the provided table up to 3NF and explain each step.',
          dueDate: DateTime.now().add(const Duration(days: 6)),
          status: AssignmentStatus.pending,
        ),
        AppAssignment(
          id: 'a6',
          classId: 'appdev',
          title: 'State Management Quiz',
          description:
              'Short quiz covering setState, providers, and ValueNotifier.',
          dueDate: DateTime.now().add(const Duration(days: 8)),
          status: AssignmentStatus.pending,
        ),
      ];

  static List<AppAnnouncement> _demoAnnouncements() => [
        AppAnnouncement(
          id: 'ann1',
          classId: null,
          author: 'Prof. Ryan Jay Fermo',
          message: 'Please submit your responsive website project before Friday.',
          postedAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        AppAnnouncement(
          id: 'ann2',
          classId: null,
          author: 'Prof. Jasmine De Guzman',
          message: "Don't forget our meeting on Wednesday at 10:00 AM.",
          postedAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ];

  // ── Read helpers (unchanged) ────────────────────────────────────

  static AppClass classById(String id) =>
      classes.firstWhere((c) => c.id == id);

  static List<AppAssignment> assignmentsForClass(String classId) =>
      assignments.where((a) => a.classId == classId).toList();

  static List<AppAnnouncement> announcementsForClass(String classId) =>
      announcements.where((a) => a.classId == classId).toList();

  static List<AppAssignment> dueOn(DateTime day) => assignments
      .where((a) =>
          a.dueDate.year == day.year &&
          a.dueDate.month == day.month &&
          a.dueDate.day == day.day)
      .toList();

  static List<AppAssignment> upcoming({int limit = 5}) {
    final list = assignments
        .where((a) => a.status != AssignmentStatus.completed)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list.take(limit).toList();
  }

  static List<AppAssignment> dueSoon({int withinDays = 3}) {
    final cutoff = DateTime.now().add(Duration(days: withinDays));
    return assignments
        .where((a) =>
            a.status != AssignmentStatus.completed &&
            a.dueDate.isBefore(cutoff))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  static double gradeForClass(String classId) {
    final list = assignmentsForClass(classId);
    if (list.isEmpty) return 100;
    final completed =
        list.where((a) => a.status == AssignmentStatus.completed).length;
    final overdue = list
        .where((a) =>
            a.status != AssignmentStatus.completed &&
            a.dueDate.isBefore(DateTime.now()))
        .length;
    final grade = 75.0 + (completed * 5.0) - (overdue * 3.0);
    return grade.clamp(0, 100).toDouble();
  }

  // ── Write helpers (now saved to Firestore) ──────────────────────
  // Firestore updates the local snapshot instantly, so the UI still
  // reacts immediately, even before the server confirms the write.

  static void setAssignmentStatus(String assignmentId, AssignmentStatus status) {
    if (_uid == null) return;
    _run(_col('assignments').doc(assignmentId).update({'status': status.name}));
  }

  static void addAttachment(String assignmentId, AppAttachment attachment) {
    if (_uid == null) return;
    final a = assignments.firstWhere((x) => x.id == assignmentId);
    final updated = [...a.attachments, attachment];
    _run(_col('assignments')
        .doc(assignmentId)
        .update({'attachments': updated.map((e) => e.toMap()).toList()}));
  }

  static void removeAttachment(String assignmentId, AppAttachment attachment) {
    if (_uid == null) return;
    final a = assignments.firstWhere((x) => x.id == assignmentId);
    final updated = [...a.attachments];
    final index = updated.indexWhere(
        (x) => x.name == attachment.name && x.size == attachment.size);
    if (index == -1) return;
    updated.removeAt(index);
    _run(_col('assignments')
        .doc(assignmentId)
        .update({'attachments': updated.map((e) => e.toMap()).toList()}));
  }

  static void toggleArchived(String classId) {
    if (_uid == null) return;
    final c = classById(classId);
    _run(_col('classes').doc(classId).update({'archived': !c.archived}));
  }

  static void addClass({
    required String title,
    required String code,
    required String schedule,
    required Color color,
  }) {
    if (_uid == null) return;
    final now = DateTime.now().microsecondsSinceEpoch;
    final c = AppClass(
      id: 'c$now',
      title: title,
      code: code,
      color: color,
      schedule: schedule,
      students: 1,
      credits: 3,
      instructor: 'TBA',
    );
    _run(_col('classes').doc(c.id).set(c.toMap(DateTime.now().millisecondsSinceEpoch)));
  }

  static void addAnnouncement({
    String? classId,
    required String author,
    required String message,
  }) {
    if (_uid == null) return;
    final n = AppAnnouncement(
      id: 'ann${DateTime.now().microsecondsSinceEpoch}',
      classId: classId,
      author: author,
      message: message.trim(),
      postedAt: DateTime.now(),
    );
    _run(_col('announcements').doc(n.id).set(n.toMap()));
  }

  static void toggleLike(String announcementId) {
    if (_uid == null) return;
    final a = announcements.firstWhere((x) => x.id == announcementId);
    final nowLiked = !a.liked;
    _run(_col('announcements').doc(announcementId).update({
      'liked': nowLiked,
      'likes': a.likes + (nowLiked ? 1 : -1),
    }));
  }
}