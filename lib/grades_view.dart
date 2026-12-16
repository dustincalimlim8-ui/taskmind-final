import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'auth_service.dart';
import 'class_page.dart';
import 'classroom_dialogs.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';

class GradesView extends StatelessWidget {
  const GradesView({super.key});

  @override
  Widget build(BuildContext context) {
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;
    return isInstructor ? const _InstructorGrades() : const _StudentGrades();
  }
}

// ═════════════════ STUDENT ═════════════════

class _StudentGrades extends StatefulWidget {
  const _StudentGrades();
  @override
  State<_StudentGrades> createState() => _StudentGradesState();
}

class _StudentGradesState extends State<_StudentGrades> {
  late final Stream<List<ClassRoom>> _classes = Classroom.myClasses();
  late final Stream<List<Submission>> _subs = Classroom.mySubmissions();
  Stream<List<ClassWork>>? _worksStream;
  String _key = '';

  Stream<List<ClassWork>> _works(List<String> ids) {
    final k = ids.join(',');
    if (_worksStream == null || k != _key) {
      _key = k;
      _worksStream = Classroom.worksForClasses(ids);
    }
    return _worksStream!;
  }

  double? _pct(
    String classId,
    List<ClassWork> works,
    Map<String, Submission> mine,
  ) {
    double earned = 0, total = 0;
    for (final w in works.where((w) => w.classId == classId)) {
      final g = mine[w.id]?.grade;
      if (g != null) {
        earned += g;
        total += w.points;
      }
    }
    return total == 0 ? null : earned / total * 100;
  }

  Widget _stat(String label, Widget value) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          value,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, cs) {
        if (cs.hasError) {
          return const EmptyState(
            icon: Icons.cloud_off_outlined,
            text: 'Could not load your classrooms.',
          );
        }
        if (!cs.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final classes = cs.data!;
        return StreamBuilder<List<ClassWork>>(
          stream: _works(classes.map((c) => c.id).toList()),
          builder: (context, ws) => StreamBuilder<List<Submission>>(
            stream: _subs,
            builder: (context, ss) {
              if (ws.hasError || ss.hasError) {
                return const EmptyState(
                  icon: Icons.cloud_off_outlined,
                  text: 'Could not load your academic records. Check your connection and permissions.',
                );
              }

              if (!ws.hasData || !ss.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final works = ws.data!;
              final mine = {for (final s in ss.data!) s.workId: s};
              final pcts = {
                for (final c in classes) c.id: _pct(c.id, works, mine),
              };
              final graded = pcts.values.whereType<double>().toList();
              final avg = graded.isEmpty
                  ? 0.0
                  : graded.reduce((a, b) => a + b) / graded.length;
              final gradedWorks = works
                  .where((w) => mine[w.id]?.grade != null)
                  .toList();
              final mobile = MediaQuery.of(context).size.width < 600;

              return SingleChildScrollView(
                padding: EdgeInsets.all(mobile ? 16 : 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Academic Performance',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Live performance based on graded activities only. Overall average is the mean of available subject averages.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: cardDecoration(shadow: true),
                        child: Row(
                          children: [
                            _stat(
                              'GRADED ACTIVITIES',
                              Text(
                                '${gradedWorks.length}',
                                style: TextStyle(
                                  fontSize: mobile ? 22 : 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand,
                                ),
                              ),
                            ),
                            Container(
                              height: 44,
                              width: 1,
                              color: AppColors.border,
                            ),
                            _stat(
                              'OVERALL AVERAGE',
                              Text(
                                graded.isEmpty
                                    ? '-'
                                    : '${avg.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: mobile ? 24 : 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                            Container(
                              height: 44,
                              width: 1,
                              color: AppColors.border,
                            ),
                            _stat(
                              'GRADED SUBJECTS',
                              Text(
                                '${graded.length} / ${classes.length}',
                                style: TextStyle(
                                  fontSize: mobile ? 24 : 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      index: 1,
                      child: Container(
                        decoration: cardDecoration(shadow: true),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: classes.isEmpty
                            ? const EmptyState(
                                icon: Icons.school_outlined,
                                text: 'Join a class to see your grades here.',
                              )
                            : mobile
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: classes.map((c) {
                                  final grade = pcts[c.id];
                                  final classWorks = works
                                      .where((w) => w.classId == c.id)
                                      .toList();

                                  final gradedCount = classWorks
                                      .where((w) => mine[w.id]?.grade != null)
                                      .length;

                                  final String performance;
                                  final Color statusColor;

                                  if (grade == null) {
                                    performance = 'No grades yet';
                                    statusColor = AppColors.textMuted;
                                  } else if (grade >= 90) {
                                    performance = 'Excellent';
                                    statusColor = AppColors.greenText;
                                  } else if (grade >= 85) {
                                    performance = 'Very Good';
                                    statusColor = AppColors.greenText;
                                  } else if (grade >= 80) {
                                    performance = 'Good';
                                    statusColor = AppColors.brand;
                                  } else if (grade >= 75) {
                                    performance = 'Satisfactory';
                                    statusColor = AppColors.isDark
                                        ? const Color(0xFFFCD34D)
                                        : const Color(0xFF92600A);
                                  } else {
                                    performance = 'Needs Improvement';
                                    statusColor = AppColors.redText;
                                  }

                                  return InkWell(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ClassPage(classId: c.id),
                                      ),
                                    ),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: AppColors.border,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.name,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Current Grade',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            grade == null
                                                ? '-'
                                                : '${grade.toStringAsFixed(1)}%',
                                            style: TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Icon(
                                                grade == null
                                                    ? Icons.remove
                                                    : Icons.circle,
                                                size: 10,
                                                color: statusColor,
                                              ),
                                              Text(
                                                performance,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Graded Tasks: $gradedCount / ${classWorks.length}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              )
                            : Table(
                                columnWidths: const {
                                  0: FlexColumnWidth(3),
                                  1: FlexColumnWidth(2),
                                  2: FlexColumnWidth(2),
                                  3: FlexColumnWidth(1.5),
                                },
                                children: [
                                  TableRow(
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: AppColors.border,
                                        ),
                                      ),
                                    ),
                                    children: [
                                      for (final h in [
                                        'Course Name',
                                        'Current Grade',
                                        'Performance Status',
                                        'Graded Tasks',
                                      ])
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Text(
                                            h,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  ...classes.map((c) {
                                    final g = pcts[c.id];
                                    final classWorks = works
                                        .where((w) => w.classId == c.id)
                                        .toList();

                                    final gradedCount = classWorks
                                        .where((w) => mine[w.id]?.grade != null)
                                        .length;

                                    final String performance;
                                    final Color tc;

                                    if (g == null) {
                                      performance = 'No grades yet';
                                      tc = AppColors.textMuted;
                                    } else if (g >= 90) {
                                      performance = 'Excellent';
                                      tc = AppColors.greenText;
                                    } else if (g >= 85) {
                                      performance = 'Very Good';
                                      tc = AppColors.greenText;
                                    } else if (g >= 80) {
                                      performance = 'Good';
                                      tc = AppColors.brand;
                                    } else if (g >= 75) {
                                      performance = 'Satisfactory';
                                      tc = AppColors.isDark
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFF92600A);
                                    } else {
                                      performance = 'Needs Improvement';
                                      tc = AppColors.redText;
                                    }
                                    return TableRow(
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: AppColors.subtle,
                                          ),
                                        ),
                                      ),
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: InkWell(
                                            onTap: () => Navigator.of(context)
                                                .push(
                                                  MaterialPageRoute(
                                                    builder: (_) => ClassPage(
                                                      classId: c.id,
                                                    ),
                                                  ),
                                                ),
                                            child: Text(
                                              c.name,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Text(
                                            g == null
                                                ? '—'
                                                : '${g.toStringAsFixed(1)}%',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              Icon(
                                                g == null
                                                    ? Icons.remove
                                                    : Icons.circle,
                                                size: 10,
                                                color: tc,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  performance,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: tc,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Text(
                                            '$gradedCount / ${classWorks.length}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                      ),
                    ),
                    if (gradedWorks.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      Text(
                        'Graded activities',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final w in gradedWorks)
                        HoverCard(
                          child: ListTile(
                            title: Text(
                              w.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${classes.where((c) => c.id == w.classId).map((c) => c.name).join()}'
                              '${(mine[w.id]!.feedback).isEmpty ? '' : '\n“${mine[w.id]!.feedback}”'}',
                            ),
                            isThreeLine: mine[w.id]!.feedback.isNotEmpty,
                            trailing: Text(
                              '${fmtScore(mine[w.id]!.grade!)}/${w.points}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.brand,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ═════════════════ INSTRUCTOR ═════════════════

class _InstructorGrades extends StatefulWidget {
  const _InstructorGrades();

  @override
  State<_InstructorGrades> createState() => _InstructorGradesState();
}

class _InstructorGradesState extends State<_InstructorGrades> {
  late final Stream<List<ClassRoom>> _classes = Classroom.myClasses();

  String? _classId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, cs) {
        if (cs.hasError) {
          return const EmptyState(
            icon: Icons.cloud_off_outlined,
            text: 'Could not load classrooms.',
          );
        }

        if (!cs.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final classes = cs.data!;

        if (classes.isEmpty) {
          return const EmptyState(
            icon: Icons.grading_outlined,
            text: 'Create a class to start grading.',
          );
        }

        final cls = classes.firstWhere(
          (c) => c.id == _classId,
          orElse: () => classes.first,
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'INSTRUCTOR / ACADEMIC RECORDS',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Gradebook',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Review submissions and manage student grades.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: cardDecoration(),
              child: DropdownButtonFormField<String>(
                key: ValueKey(cls.id),
                initialValue: cls.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Classroom',
                  prefixIcon: Icon(Icons.school_outlined),
                  isDense: true,
                ),
                items: [
                  for (final c in classes)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _classId = value);
                },
              ),
            ),

            const SizedBox(height: 12),

            _Gradebook(key: ValueKey(cls.id), cls: cls),
          ],
        );
      },
    );
  }
}

class _Gradebook extends StatefulWidget {
  final ClassRoom cls;

  const _Gradebook({super.key, required this.cls});

  @override
  State<_Gradebook> createState() => _GradebookState();
}

class _GradebookState extends State<_Gradebook> {
  late final Stream<List<ClassWork>> _works = Classroom.works(widget.cls.id);

  late final Stream<List<Submission>> _subs = Classroom.submissionsForClass(
    widget.cls.id,
  );

  final _search = TextEditingController();
  final _scroll = ScrollController();

  String? _workId;
  String _query = '';

  Future<Map<String, String>>? _namesFuture;
  String _namesKey = '';

  Future<Map<String, String>> _loadNames(List<String> ids) {
    final key = ([...ids]..sort()).join(',');

    if (_namesFuture == null || key != _namesKey) {
      _namesKey = key;
      _namesFuture = Classroom.names(ids);
    }

    return _namesFuture!;
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _gradeMetric(IconData icon, String label, int value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brand, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cls = widget.cls;

    return StreamBuilder<List<ClassWork>>(
      stream: _works,
      builder: (context, ws) {
        return StreamBuilder<List<Submission>>(
          stream: _subs,
          builder: (context, ss) {
            if (ws.hasError || ss.hasError) {
              return const EmptyState(
                icon: Icons.cloud_off_outlined,
                text: 'Could not load grading records. Check your connection and permissions.',
              );
            }

            if (!ws.hasData || !ss.hasData) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final works = [...ws.data!]
              ..sort(
                (a, b) => (a.createdAt ?? DateTime.now()).compareTo(
                  b.createdAt ?? DateTime.now(),
                ),
              );

            final subs = {
              for (final s in ss.data!) '${s.workId}_${s.studentId}': s,
            };

            final selected = works.any((w) => w.id == _workId) ? _workId : null;

            final visibleWorks = selected == null
                ? works
                : works.where((w) => w.id == selected).toList();

            final validWorkIds = visibleWorks.map((w) => w.id).toSet();

            final studentIds = cls.studentIds.toSet();

            final validSubs = subs.values
                .where(
                  (s) =>
                      validWorkIds.contains(s.workId) &&
                      studentIds.contains(s.studentId),
                )
                .toList();

            final graded = validSubs.where((s) => s.grade != null).length;

            final pending = validSubs.where((s) => s.grade == null).length;

            final expected = studentIds.length * visibleWorks.length;

            final notSubmitted = (expected - validSubs.length)
                .clamp(0, expected)
                .toInt();

            return FutureBuilder<Map<String, String>>(
              future: _loadNames(cls.studentIds),
              builder: (context, ns) {
                if (ns.hasError) {
                  return const EmptyState(
                    icon: Icons.error_outline,
                    text: 'Could not load student names.',
                  );
                }

                if (!ns.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final names = ns.data!;

                final ids =
                    studentIds.where((id) {
                      return (names[id] ?? 'Student').toLowerCase().contains(
                        _query.trim().toLowerCase(),
                      );
                    }).toList()..sort(
                      (a, b) => (names[a] ?? '').compareTo(names[b] ?? ''),
                    );

                final now = DateTime.now();

                double? avg(String sid) {
                  double earned = 0;
                  double total = 0;

                  // Preserve the original class average:
                  // graded assignments only.
                  for (final w in works) {
                    final g = subs['${w.id}_$sid']?.grade;

                    if (g != null) {
                      earned += g;
                      total += w.points;
                    }
                  }

                  return total == 0 ? null : earned / total * 100;
                }

                Widget gradeCell(ClassWork w, String sid) {
                  final s = subs['${w.id}_$sid'];

                  final st = statusOf(w, s, now);

                  if (s == null) {
                    return Text(
                      st == WorkStatus.missing ? 'Missing' : 'Not submitted',
                      style: TextStyle(
                        fontSize: 11,
                        color: st == WorkStatus.missing
                            ? AppColors.redText
                            : AppColors.textMuted,
                      ),
                    );
                  }

                  final label = s.grade != null
                      ? '${fmtScore(s.grade!)}/${w.points}'
                      : st == WorkStatus.late
                      ? 'Late - Review'
                      : 'Review';

                  return Tooltip(
                    message: s.grade != null
                        ? 'Edit grade and feedback'
                        : 'Review and grade submission',
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        foregroundColor: AppColors.brand,
                        backgroundColor: AppColors.subtle,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () =>
                          showGradeDialog(context, work: w, sub: s),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(selected ?? 'all'),
                        initialValue: selected ?? '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Assignment filter',
                          prefixIcon: Icon(Icons.assignment_outlined),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All assignments'),
                          ),
                          for (final w in works)
                            DropdownMenuItem(
                              value: w.id,
                              child: Text(
                                w.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _workId = value == '' ? null : value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      LayoutBuilder(
                        builder: (context, bc) {
                          final cols = bc.maxWidth >= 680
                              ? 4
                              : bc.maxWidth >= 300
                              ? 2
                              : 1;

                          final width = (bc.maxWidth - (cols - 1) * 8) / cols;

                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              SizedBox(
                                width: width,
                                child: _gradeMetric(
                                  Icons.groups_outlined,
                                  'Students',
                                  studentIds.length,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _gradeMetric(
                                  Icons.task_alt,
                                  'Graded',
                                  graded,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _gradeMetric(
                                  Icons.fact_check_outlined,
                                  'To grade',
                                  pending,
                                ),
                              ),
                              SizedBox(
                                width: width,
                                child: _gradeMetric(
                                  Icons.pending_actions,
                                  'Not submitted',
                                  notSubmitted,
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Student records',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),

                      const SizedBox(height: 8),

                      TextField(
                        controller: _search,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search student...',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      if (studentIds.isEmpty)
                        EmptyState(
                          icon: Icons.groups_outlined,
                          text: 'No students yet. Class code: ${cls.joinCode}',
                        )
                      else if (works.isEmpty)
                        const EmptyState(
                          icon: Icons.assignment_outlined,
                          text: 'No assignments yet.',
                        )
                      else if (ids.isEmpty)
                        const EmptyState(
                          icon: Icons.search_off,
                          text: 'No matching students.',
                        )
                      else
                        LayoutBuilder(
                          builder: (context, bc) {
                            return Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Scrollbar(
                                controller: _scroll,
                                thumbVisibility: true,
                                child: SingleChildScrollView(
                                  controller: _scroll,
                                  scrollDirection: Axis.horizontal,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minWidth: bc.maxWidth,
                                    ),
                                    child: DataTable(
                                      horizontalMargin: 12,
                                      columnSpacing: 20,
                                      headingRowHeight: 48,
                                      dataRowMinHeight: 48,
                                      dataRowMaxHeight: 58,
                                      dividerThickness: 0.5,

                                      headingRowColor: WidgetStatePropertyAll(
                                        AppColors.subtle,
                                      ),

                                      headingTextStyle: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),

                                      dataTextStyle: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 12,
                                      ),

                                      columns: [
                                        const DataColumn(
                                          label: Text('Student'),
                                        ),

                                        for (final w in visibleWorks)
                                          DataColumn(
                                            label: SizedBox(
                                              width: 116,
                                              child: Tooltip(
                                                message:
                                                    '${w.title} (${w.points} pts)',
                                                child: Text(
                                                  w.title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                          ),

                                        const DataColumn(
                                          label: Text('Class average'),
                                        ),
                                      ],

                                      rows: [
                                        for (final sid in ids)
                                          DataRow(
                                            cells: [
                                              DataCell(
                                                Row(
                                                  children: [
                                                    CircleAvatar(
                                                      radius: 15,
                                                      backgroundColor:
                                                          AppColors.brandSoft,
                                                      child: Text(
                                                        initialsOf(
                                                          names[sid] ??
                                                              'Student',
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: AppColors.text,
                                                        ),
                                                      ),
                                                    ),

                                                    const SizedBox(width: 8),

                                                    Text(
                                                      names[sid] ?? 'Student',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              for (final w in visibleWorks)
                                                DataCell(gradeCell(w, sid)),

                                              DataCell(
                                                Text(
                                                  avg(sid) == null
                                                      ? '-'
                                                      : '${avg(sid)!.toStringAsFixed(1)}%',
                                                  style: TextStyle(
                                                    color: AppColors.brand,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          _legend('Review: ungraded', AppColors.brand),
                          _legend('Missing: overdue', AppColors.redText),
                          _legend('Not submitted', AppColors.textMuted),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Select a submitted or graded cell to open grading. Class averages include graded assignments only.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
