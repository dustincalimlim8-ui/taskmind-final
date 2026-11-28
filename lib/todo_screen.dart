import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'assignment_page.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});
  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, cs) {
        if (cs.hasError) {
          return const Center(child: Text('Could not load your to-do list.'));
        }
        if (!cs.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final classes = {for (final c in cs.data!) c.id: c};

        return StreamBuilder<List<ClassWork>>(
          stream: _works(classes.keys.toList()),
          builder: (context, ws) => StreamBuilder<List<Submission>>(
            stream: _subs,
            builder: (context, ss) {
              if (ws.hasError || ss.hasError) {
                return const Center(
                  child: Text('Could not load your to-do list.'),
                );
              }
              if (!ws.hasData || !ss.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final mine = {for (final s in ss.data!) s.workId: s};

              return MinuteTicker(
                builder: (context, now) {
                  final assigned = <ClassWork>[];
                  final missing = <ClassWork>[];
                  final done = <ClassWork>[];
                  for (final w in ws.data!) {
                    final st = statusOf(w, mine[w.id], now);
                    if (st == WorkStatus.missing) {
                      missing.add(w);
                    } else if (st == WorkStatus.assigned) {
                      assigned.add(w);
                    } else {
                      done.add(w);
                    }
                  }
                  int byDue(ClassWork a, ClassWork b) {
                    final x = a.dueDate, y = b.dueDate;
                    if (x == null && y == null) return 0;
                    if (x == null) return 1;
                    if (y == null) return -1;
                    return x.compareTo(y);
                  }

                  assigned.sort(byDue);
                  missing.sort(byDue);

                  final total = assigned.length + missing.length + done.length;

                  final progress = total == 0 ? 0.0 : done.length / total;

                  final deadlines =
                      assigned.where((w) => w.dueDate != null).toList()
                        ..sort(byDue);

                  final next = deadlines.isEmpty ? null : deadlines.first;

                  return DefaultTabController(
                    length: 3,
                    child: LayoutBuilder(
                      builder: (context, bc) {
                        final wide = bc.maxWidth >= 850;

                        final taskPanel = Container(
                          decoration: cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  18,
                                  18,
                                  8,
                                ),
                                child: Text(
                                  'My assignments',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              TabBar(
                                isScrollable: true,
                                tabAlignment: TabAlignment.start,
                                labelColor: AppColors.brand,
                                unselectedLabelColor: AppColors.textMuted,
                                indicatorColor: AppColors.brand,
                                dividerColor: AppColors.border,
                                tabs: [
                                  Tab(text: 'Assigned (${assigned.length})'),
                                  Tab(text: 'Missing (${missing.length})'),
                                  Tab(text: 'Done (${done.length})'),
                                ],
                              ),
                              Expanded(
                                child: TabBarView(
                                  children: [
                                    _list(
                                      context,
                                      assigned,
                                      classes,
                                      mine,
                                      now,
                                      'You are all caught up!',
                                    ),
                                    _list(
                                      context,
                                      missing,
                                      classes,
                                      mine,
                                      now,
                                      'No missing assignments.',
                                    ),
                                    _list(
                                      context,
                                      done,
                                      classes,
                                      mine,
                                      now,
                                      'No completed assignments yet.',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );

                        final side = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _plannerPanel(
                              'Task progress',
                              Column(
                                children: [
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: 112,
                                    height: 112,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Positioned.fill(
                                          child: CircularProgressIndicator(
                                            value: progress,
                                            strokeWidth: 10,
                                            backgroundColor: AppColors.border,
                                            color: AppColors.brand,
                                          ),
                                        ),
                                        Text(
                                          '${(progress * 100).round()}%',
                                          style: TextStyle(
                                            fontSize: 25,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _plannerCount(
                                    'Completed',
                                    done.length,
                                    AppColors.greenText,
                                  ),
                                  _plannerCount(
                                    'Assigned',
                                    assigned.length,
                                    AppColors.brand,
                                  ),
                                  _plannerCount(
                                    'Missing',
                                    missing.length,
                                    AppColors.redText,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _plannerPanel(
                              'Next deadline',
                              next == null
                                  ? Text(
                                      'No upcoming deadlines.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          Ph.date(next.dueDate!),
                                          style: TextStyle(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.brand,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          next.title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          classes[next.classId]?.name ?? '',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${Ph.time(next.dueDate!)} - PH Time',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        OutlinedButton(
                                          onPressed: () =>
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      AssignmentPage(
                                                        classId: next.classId,
                                                        workId: next.id,
                                                      ),
                                                ),
                                              ),
                                          child: const Text('View assignment'),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        );

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Academic planner',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Organize your work and stay ahead of deadlines.',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                              const SizedBox(height: 18),
                              if (wide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 7,
                                      child: SizedBox(
                                        height: 520,
                                        child: taskPanel,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(flex: 3, child: side),
                                  ],
                                )
                              else ...[
                                SizedBox(height: 480, child: taskPanel),
                                const SizedBox(height: 16),
                                side,
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _plannerPanel(String title, Widget content) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }

  Widget _plannerCount(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 9),
          Expanded(
            child: Text(label, style: TextStyle(color: AppColors.textMuted)),
          ),
          Text(
            '$count',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    List<ClassWork> items,
    Map<String, ClassRoom> classes,
    Map<String, Submission> mine,
    DateTime now,
    String empty,
  ) {
    if (items.isEmpty) {
      return Center(
        child: Text(empty, style: TextStyle(color: AppColors.textMuted)),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: items.map((w) {
            final c = classes[w.classId];
            final st = statusOf(w, mine[w.id], now);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: cardDecoration(),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: c?.color ?? Colors.grey,
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: Text(w.title),
                subtitle: Text(
                  '${c?.name ?? ''}\n${w.dueDate == null ? 'No due date' : 'Due ${Ph.dateTime(w.dueDate!)}'}',
                ),
                isThreeLine: true,
                trailing: StatusChip(st),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        AssignmentPage(classId: w.classId, workId: w.id),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
