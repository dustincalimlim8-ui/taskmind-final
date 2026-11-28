import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'assignment_page.dart';
import 'ph_time.dart';
import 'auth_service.dart';
import 'class_page.dart';
import 'classroom_dialogs.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';

class ClassHomeScreen extends StatefulWidget {
  const ClassHomeScreen({super.key});
  @override
  State<ClassHomeScreen> createState() => _ClassHomeScreenState();
}

class _ClassHomeScreenState extends State<ClassHomeScreen> {
  late final Stream<List<ClassRoom>> _classes = Classroom.myClasses();

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final isInstructor = user?.isInstructor ?? false;
    final first = (user?.name ?? '').trim().split(' ').first;

    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, snap) {
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_outlined,
            text:
                'Could not load your classes. Check your internet and Firestore rules.\n${snap.error}',
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final classes = snap.data!;

        if (isInstructor) {
          return _InstructorWorkspace(classes: classes, firstName: first);
        }
        final totalEnrollments = classes.fold<int>(
          0,
          (sum, cls) => sum + cls.studentIds.length,
        );

        return LayoutBuilder(
          builder: (context, bc) {
            final mobile = bc.maxWidth < 600;
            final w = (bc.maxWidth - (mobile ? 32 : 56))
                .clamp(1.0, double.infinity)
                .toDouble();
            final cols = w >= 1000 ? 3 : (w >= 640 ? 2 : 1);
            const gap = 18.0;
            final cardW = (w - gap * (cols - 1)) / cols;

            return SingleChildScrollView(
              padding: EdgeInsets.all(mobile ? 16 : 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WORKSPACE / OVERVIEW',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: mobile ? 26 : 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    child: ClassBanner(
                      color: AppColors.brandDeep,
                      radius: 24,
                      child: Padding(
                        padding: EdgeInsets.all(mobile ? 20 : 30),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hello, $first 👋',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: mobile ? 22 : 30,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isInstructor
                                        ? 'You are teaching ${classes.length} class${classes.length == 1 ? '' : 'es'}.'
                                        : 'You are enrolled in ${classes.length} class${classes.length == 1 ? '' : 'es'}.',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => isInstructor
                                  ? showCreateClassDialog(context)
                                  : showJoinClassDialog(context),
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(
                                isInstructor ? 'Create class' : 'Join class',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.brandDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      SizedBox(
                        width: mobile ? w : (w - 14) / 2,
                        child: _DashboardStat(
                          icon: Icons.school_outlined,
                          label: isInstructor
                              ? 'Teaching classes'
                              : 'Enrolled classes',
                          value: '${classes.length}',
                          subtitle: 'Your active classroom workspace',
                        ),
                      ),
                      SizedBox(
                        width: mobile ? w : (w - 14) / 2,
                        child: _DashboardStat(
                          icon: isInstructor
                              ? Icons.groups_outlined
                              : Icons.person_outline,
                          label: isInstructor
                              ? 'Class enrollments'
                              : 'Account role',
                          value: isInstructor ? '$totalEnrollments' : 'Student',
                          subtitle: isInstructor
                              ? 'Total enrollments across classes'
                              : 'Your personal learning workspace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Text(
                    isInstructor ? 'Teaching classes' : 'Your classes',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (classes.isEmpty)
                    Container(
                      decoration: cardDecoration(),
                      width: double.infinity,
                      child: EmptyState(
                        icon: Icons.school_outlined,
                        text: isInstructor
                            ? 'No classes yet.\nCreate one and share the class code with your students.'
                            : 'You are not enrolled in any class yet.\nAsk your instructor for a class code, then tap "Join class".',
                      ),
                    )
                  else
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (var i = 0; i < classes.length; i++)
                          FadeSlideIn(
                            index: i,
                            child: SizedBox(
                              width: cardW,
                              child: _ClassCard(
                                cls: classes[i],
                                isInstructor: isInstructor,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;

  const _DashboardStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surface.withValues(alpha: 0.96),
            AppColors.surface.withValues(alpha: 0.78),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.brand),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  final ClassRoom cls;
  final bool isInstructor;
  const _ClassCard({required this.cls, required this.isInstructor});

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      onTap: () => ClassroomNavigation.open(context, cls),
      child: Container(
        decoration: cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClassBanner(
              color: cls.color,
              radius: 0,
              height: 118,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cls.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            cls.section,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white.withValues(alpha: 0.92),
                      child: Text(
                        initialsOf(cls.instructorName),
                        style: TextStyle(
                          color: cls.color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cls.instructorName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (isInstructor) ...[
                        _Pill(
                          Icons.people_outline,
                          '${cls.studentIds.length} student${cls.studentIds.length == 1 ? '' : 's'}',
                        ),
                        _Pill(Icons.key_outlined, cls.joinCode),
                      ] else if (cls.room.isNotEmpty)
                        _Pill(Icons.schedule, cls.room),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Divider(color: AppColors.border),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Open classroom',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.brand,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructorWorkspace extends StatefulWidget {
  final List<ClassRoom> classes;
  final String firstName;

  const _InstructorWorkspace({required this.classes, required this.firstName});

  @override
  State<_InstructorWorkspace> createState() => _InstructorWorkspaceState();
}

class _InstructorWorkspaceState extends State<_InstructorWorkspace> {
  final _workStreams = <String, Stream<List<ClassWork>>>{};
  final _submissionStreams = <String, Stream<List<Submission>>>{};

  String _query = '';

  final Set<String> _diagnosedClasses = {};

  Future<void> _diagnoseClassroom(ClassRoom cls) async {
    debugPrint('===== TESTING ${cls.name} =====');
    debugPrint('Class ID: ${cls.id}');

    try {
      final works = await Classroom.works(cls.id).first
          .timeout(const Duration(seconds: 15));

      debugPrint('WORKS OK: ${cls.name} - ${works.length} assignments');
    } catch (e) {
      debugPrint('WORKS FAILED: ${cls.name} - $e');
    }

    try {
      final subs = await Classroom.submissionsForClass(cls.id).first
          .timeout(const Duration(seconds: 15));

      debugPrint('SUBMISSIONS OK: ${cls.name} - ${subs.length} submissions');
    } catch (e) {
      debugPrint('SUBMISSIONS FAILED: ${cls.name} - $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.classes.map((c) => c.id).toSet();

    _workStreams.removeWhere((id, stream) => !ids.contains(id));
    _submissionStreams.removeWhere((id, stream) => !ids.contains(id));

    for (final cls in widget.classes) {
      if (_diagnosedClasses.add(cls.id)) {
        _diagnoseClassroom(cls);
      }
      _workStreams.putIfAbsent(cls.id, () => Classroom.works(cls.id));

      _submissionStreams.putIfAbsent(
        cls.id,
        () => Classroom.submissionsForClass(cls.id),
      );
    }

    return _loadClass(0, [], []);
  }

  Widget _loadClass(
    int index,
    List<ClassWork> works,
    List<Submission> submissions,
  ) {
    if (index >= widget.classes.length) {
      return _workspace(works, submissions);
    }

    final cls = widget.classes[index];

    return StreamBuilder<List<ClassWork>>(
      key: ValueKey('works-${cls.id}'),
      stream: _workStreams[cls.id],
      builder: (context, ws) {
        if (ws.hasError) {
          debugPrint("TASKMIND WORKS ERROR: ${ws.error}");
          debugPrint("CLASS ID: ${cls.id}");
          return _loadError();
        }

        if (!ws.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return StreamBuilder<List<Submission>>(
          stream: _submissionStreams[cls.id],
          builder: (context, ss) {
            if (ss.hasError) {
              debugPrint("TASKMIND SUBMISSIONS ERROR: ${ss.error}");
              debugPrint("CLASS ID: ${cls.id}");
              return _loadError();
            }

            if (!ss.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return _loadClass(
              index + 1,
              [...works, ...ws.data!],
              [...submissions, ...ss.data!],
            );
          },
        );
      },
    );
  }

  Widget _loadError() {
    final classes = widget.classes;

    final students = classes.expand((c) => c.studentIds).toSet().length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'INSTRUCTOR / MANAGEMENT',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Academic management',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 16),

        _panel(
          'Teaching summary',
          Column(
            children: [
              _summaryRow(
                Icons.school_outlined,
                'Classrooms',
                '${classes.length}',
              ),
              Divider(color: AppColors.border),
              _summaryRow(Icons.groups_outlined, 'Students', '$students'),
              Divider(color: AppColors.border),
              _summaryRow(Icons.assignment_outlined, 'Assignments', 'N/A'),
              Divider(color: AppColors.border),
              _summaryRow(Icons.grading_outlined, 'To grade', 'N/A'),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _panel(
          'Classroom directory',
          Column(children: [for (final cls in classes) _classTile(cls)]),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.subtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: AppColors.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Assignment and submission statistics are temporarily unavailable. You can still open and manage your classrooms.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _workspace(List<ClassWork> works, List<Submission> submissions) {
    final classes = widget.classes;

    final students = classes.expand((c) => c.studentIds).toSet().length;

    final classMap = {for (final cls in classes) cls.id: cls};

    final workMap = {for (final work in works) work.id: work};

    final pending = <String, int>{};

    for (final sub in submissions) {
      if (sub.grade == null && workMap[sub.workId]?.classId == sub.classId) {
        pending.update(sub.workId, (value) => value + 1, ifAbsent: () => 1);
      }
    }

    final pendingTotal = pending.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );

    final queue = works.where((w) => pending.containsKey(w.id)).toList()
      ..sort((a, b) => pending[b.id]!.compareTo(pending[a.id]!));

    final now = DateTime.now();

    final upcoming =
        works
            .where((w) => w.dueDate != null && w.dueDate!.isAfter(now))
            .toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    final query = _query.trim().toLowerCase();

    final filtered = classes.where((cls) {
      return '${cls.name} ${cls.section} ${cls.joinCode}'
          .toLowerCase()
          .contains(query);
    }).toList();

    return LayoutBuilder(
      builder: (context, bc) {
        final wide = bc.maxWidth >= 760;

        final summary = _panel(
          'Teaching summary',
          Column(
            children: [
              _summaryRow(
                Icons.school_outlined,
                'Classrooms',
                '${classes.length}',
              ),
              Divider(color: AppColors.border),
              _summaryRow(Icons.groups_outlined, 'Students', '$students'),
              Divider(color: AppColors.border),
              _summaryRow(
                Icons.assignment_outlined,
                'Assignments',
                '${works.length}',
              ),
              Divider(color: AppColors.border),
              _summaryRow(Icons.grading_outlined, 'To grade', '$pendingTotal'),
            ],
          ),
        );

        final monitoring = _panel(
          'Submission monitoring',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Submitted work across your classrooms',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              if (classes.isEmpty)
                _empty(
                  Icons.analytics_outlined,
                  'No classrooms to monitor yet.',
                ),
              for (final cls in classes)
                _submissionProgress(cls, works, submissions),
            ],
          ),
        );

        final directory = _panel(
          'Classroom directory',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search classrooms',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.subtle,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                _empty(
                  Icons.school_outlined,
                  classes.isEmpty
                      ? 'Create your first classroom using the top bar.'
                      : 'No matching classrooms.',
                ),
              for (final cls in filtered) _classTile(cls),
            ],
          ),
        );

        final grading = _panel(
          'Grading queue',
          Column(
            children: [
              if (queue.isEmpty)
                _empty(Icons.task_alt, 'All caught up! No pending grades.'),
              for (final w in queue)
                _workTile(
                  w,
                  '${classMap[w.classId]?.name ?? ''} - ${pending[w.id]} ungraded',
                  Icons.fact_check_outlined,
                ),
            ],
          ),
        );

        final deadlines = _panel(
          'Upcoming deadlines',
          Column(
            children: [
              if (upcoming.isEmpty)
                _empty(
                  Icons.event_available_outlined,
                  'No upcoming deadlines.',
                ),
              for (final w in upcoming.take(5))
                _workTile(
                  w,
                  '${classMap[w.classId]?.name ?? ''}\n${Ph.dateTime(w.dueDate!)}',
                  Icons.calendar_month_outlined,
                ),
            ],
          ),
        );

        final left = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [summary, const SizedBox(height: 12), deadlines],
        );

        final right = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            monitoring,
            const SizedBox(height: 12),
            directory,
            const SizedBox(height: 12),
            grading,
          ],
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'INSTRUCTOR / MANAGEMENT',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Academic management',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.firstName.isEmpty
                    ? 'Monitor your academic workspace.'
                    : 'Welcome back, ${widget.firstName}. Manage your teaching activities.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: left),
                    const SizedBox(width: 12),
                    Expanded(flex: 7, child: right),
                  ],
                )
              else ...[
                left,
                const SizedBox(height: 12),
                right,
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: AppColors.brand, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _submissionProgress(
    ClassRoom cls,
    List<ClassWork> works,
    List<Submission> submissions,
  ) {
    final workIds = works
        .where((w) => w.classId == cls.id)
        .map((w) => w.id)
        .toSet();

    final studentIds = cls.studentIds.toSet();

    final expected = workIds.length * studentIds.length;

    final submitted = submissions
        .where(
          (s) =>
              s.classId == cls.id &&
              workIds.contains(s.workId) &&
              studentIds.contains(s.studentId),
        )
        .map((s) => '${s.workId}/${s.studentId}')
        .toSet()
        .length;

    final progress = expected == 0
        ? 0.0
        : (submitted / expected).clamp(0.0, 1.0).toDouble();

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cls.name,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                expected == 0 ? 'N/A' : '${(progress * 100).round()}%',
                style: TextStyle(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              color: AppColors.brand,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            expected == 0
                ? 'No expected submissions yet'
                : '$submitted of $expected expected submissions',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _panel(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _empty(IconData icon, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _classTile(ClassRoom cls) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          leading: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: cls.color,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_book_outlined, color: Colors.white),
          ),
          title: Text(
            cls.name,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${cls.section} - ${cls.studentIds.length} students',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Text(
                'Class code: ${cls.joinCode}',
                style: TextStyle(
                  color: AppColors.brand,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          trailing: Icon(Icons.chevron_right, color: AppColors.brand),
          onTap: () => ClassroomNavigation.open(context, cls),
        ),
      ),
    );
  }

  Widget _workTile(ClassWork work, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: Icon(icon, color: AppColors.brand),
          title: Text(
            work.title,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          trailing: Icon(Icons.chevron_right, color: AppColors.brand),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  AssignmentPage(classId: work.classId, workId: work.id),
            ),
          ),
        ),
      ),
    );
  }
}
