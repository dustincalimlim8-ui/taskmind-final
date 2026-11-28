import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'assignment_page.dart';
import 'auth_service.dart';
import 'classroom_service.dart';
import 'classroom_dialogs.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _dow = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const _dowLong = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  late final Stream<List<ClassRoom>> _classes = Classroom.myClasses();
  Stream<List<Submission>>? _subs;
  Stream<List<ClassWork>>? _worksStream;
  String _key = '';
  late DateTime _month;
  late DateTime _sel;

  bool get _isInstructor => AuthService.currentUser?.isInstructor ?? false;

  @override
  void initState() {
    super.initState();
    final n = Ph.now();
    _month = DateTime(n.year, n.month, 1);
    _sel = DateTime(n.year, n.month, n.day);
    if (!_isInstructor) _subs = Classroom.mySubmissions();
  }

  Stream<List<ClassWork>> _works(List<String> ids) {
    final k = ids.join(',');
    if (_worksStream == null || k != _key) {
      _key = k;
      _worksStream = Classroom.worksForClasses(ids);
    }
    return _worksStream!;
  }

  String _k(int y, int m, int d) => '$y-$m-$d';

  @override
  Widget build(BuildContext context) {
    if (_isInstructor) {
      return const _TeachingCommandCenter();
    }

    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, cs) {
        if (!cs.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final classes = {for (final c in cs.data!) c.id: c};
        return StreamBuilder<List<ClassWork>>(
          stream: _works(classes.keys.toList()),
          builder: (context, ws) {
            Widget withSubs(Map<String, Submission> mine) => MinuteTicker(
              builder: (context, now) =>
                  _body(classes, ws.data ?? [], mine, now),
            );
            if (_isInstructor) return withSubs(const {});
            return StreamBuilder<List<Submission>>(
              stream: _subs,
              builder: (context, ss) => withSubs({
                for (final s in ss.data ?? <Submission>[]) s.workId: s,
              }),
            );
          },
        );
      },
    );
  }

  Widget _body(
    Map<String, ClassRoom> classes,
    List<ClassWork> works,
    Map<String, Submission> mine,
    DateTime now,
  ) {
    final byDay = <String, List<ClassWork>>{};
    for (final w in works) {
      final d = w.dueDate;
      if (d == null) continue;
      final p = Ph.toPh(d);
      byDay.putIfAbsent(_k(p.year, p.month, p.day), () => []).add(w);
    }
    final selItems =
        byDay[_k(_sel.year, _sel.month, _sel.day)] ?? <ClassWork>[];
    final upcoming =
        works
            .where(
              (w) =>
                  w.dueDate != null &&
                  w.dueDate!.isAfter(DateTime.now()) &&
                  (_isInstructor || mine[w.id] == null),
            )
            .toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    final grid = _grid(byDay, classes);
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_dowLong[_sel.weekday - 1]}, ${_months[_sel.month - 1]} ${_sel.day}',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _isInstructor ? 'Activities you assigned' : 'Due on this day',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        if (selItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: cardDecoration(),
            child: Text(
              'Nothing due. Enjoy the free day ✨',
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...selItems.map((w) => _item(w, classes, mine, now)),
        const SizedBox(height: 22),
        Text(
          'Upcoming',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: cardDecoration(),
            child: Text(
              'No upcoming deadlines.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          ...upcoming.take(6).map((w) => _item(w, classes, mine, now)),
      ],
    );

    return LayoutBuilder(
      builder: (context, bc) {
        final wide = bc.maxWidth >= 820;
        final pad = bc.maxWidth < 600 ? 12.0 : 18.0;
        if (wide) {
          return Padding(
            padding: EdgeInsets.all(pad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: SingleChildScrollView(child: grid)),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: SingleChildScrollView(child: side)),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Column(children: [grid, const SizedBox(height: 22), side]),
        );
      },
    );
  }

  void _moveMonth(int amount) {
    setState(() {
      final target = DateTime(_month.year, _month.month + amount, 1);

      final lastDay = DateTime(target.year, target.month + 1, 0).day;

      final selectedDay = _sel.day > lastDay ? lastDay : _sel.day;

      _month = target;
      _sel = DateTime(target.year, target.month, selectedDay);
    });
  }

  Widget _grid(
    Map<String, List<ClassWork>> byDay,
    Map<String, ClassRoom> classes,
  ) {
    final first = DateTime(_month.year, _month.month, 1);
    final lead = first.weekday % 7; // Sunday = 0
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final t = Ph.now();

    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var d = 1; d <= days; d++)
        () {
          final items = byDay[_k(_month.year, _month.month, d)] ?? [];
          final colors = items
              .map((w) => classes[w.classId]?.color ?? AppColors.brand)
              .toSet()
              .take(3)
              .toList();
          return _DayCell(
            day: d,
            selected:
                _sel.year == _month.year &&
                _sel.month == _month.month &&
                _sel.day == d,
            today:
                t.year == _month.year && t.month == _month.month && t.day == d,
            dots: colors,
            titles: items.map((w) => w.title).toList(),
            count: items.length,
            onTap: () =>
                setState(() => _sel = DateTime(_month.year, _month.month, d)),
          );
        }(),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(shadow: true),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${_months[_month.month - 1]} ${_month.year}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _moveMonth(-1),
              ),
              TextButton(
                onPressed: () => setState(() {
                  final n = Ph.now();
                  _month = DateTime(n.year, n.month, 1);
                  _sel = DateTime(n.year, n.month, n.day);
                }),
                child: const Text('Today'),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _moveMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _dow
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisExtent: 68,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: cells,
          ),
        ],
      ),
    );
  }

  Widget _item(
    ClassWork w,
    Map<String, ClassRoom> classes,
    Map<String, Submission> mine,
    DateTime now,
  ) {
    final c = classes[w.classId];
    final color = c?.color ?? AppColors.brand;
    return HoverCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AssignmentPage(classId: w.classId, workId: w.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 44,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${c?.name ?? ''}  •  ${w.dueDate != null ? Ph.dateTime(w.dueDate!) : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _isInstructor
                ? Text(
                    '${w.points} pts',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  )
                : StatusChip(statusOf(w, mine[w.id], now)),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatefulWidget {
  final int day;
  final bool selected;
  final bool today;
  final List<Color> dots;
  final List<String> titles;
  final int count;
  final VoidCallback onTap;
  const _DayCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.dots,
    required this.titles,
    required this.count,
    required this.onTap,
  });
  @override
  State<_DayCell> createState() => _DayCellState();
}

class _DayCellState extends State<_DayCell> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: sel
                ? AppColors.brandSoft
                : _hover
                ? AppColors.subtle
                : AppColors.surface.withValues(alpha: 0.60),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: sel || widget.today ? AppColors.brand : AppColors.border,
              width: sel ? 1.8 : 0.8,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, bc) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.day}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (widget.titles.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        bc.maxWidth < 44
                            ? '${widget.count}'
                            : widget.titles.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  if (widget.count > 1 && bc.maxWidth >= 44)
                    Text(
                      '+${widget.count - 1} more',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8, color: AppColors.textMuted),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TeachingCommandCenter extends StatefulWidget {
  const _TeachingCommandCenter();

  @override
  State<_TeachingCommandCenter> createState() => _TeachingCommandCenterState();
}

class _TeachingCommandCenterState extends State<_TeachingCommandCenter> {
  late final Stream<List<ClassRoom>> _classes = Classroom.myClasses();

  final _workStreams = <String, Stream<List<ClassWork>>>{};

  final _subStreams = <String, Stream<List<Submission>>>{};

  String? _filter;

  late DateTime _week;
  late DateTime _selected;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  DateTime _date(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  DateTime _today() => _date(Ph.now());

  DateTime _monday(DateTime d) => d.subtract(Duration(days: d.weekday - 1));

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void initState() {
    super.initState();
    _selected = _today();
    _week = _monday(_selected);
  }

  void _moveWeek(int direction) {
    setState(() {
      _week = _week.add(Duration(days: direction * 7));
      _selected = _week;
    });
  }

  void _goToday() {
    setState(() {
      _selected = _today();
      _week = _monday(_selected);
    });
  }

  String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  void _open(ClassWork work) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssignmentPage(classId: work.classId, workId: work.id),
      ),
    );
  }

  Future<void> _create(List<ClassRoom> classes) async {
    if (classes.isEmpty) return;

    String? id = _filter;

    if (id == null || !classes.any((c) => c.id == id)) {
      id = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Choose classroom'),
          children: [
            for (final c in classes)
              SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(c.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 12, backgroundColor: c.color),
                      const SizedBox(width: 10),
                      Expanded(child: Text(c.name)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (!mounted || id == null) return;

    showCreateWorkDialog(context, id);
  }

  Widget _panel(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: child,
    );
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.text,
        fontSize: 17,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _metric(IconData icon, String label, String value) {
    return _panel(
      Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.subtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.brand, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 25,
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

  Widget _notice(String text) {
    return _panel(
      Text(text, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClassRoom>>(
      stream: _classes,
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.cloud_off_outlined,
            text: 'Could not load teaching classrooms.',
          );
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final classes = snap.data!;
        final ids = classes.map((c) => c.id).toSet();

        _workStreams.removeWhere((id, stream) => !ids.contains(id));

        _subStreams.removeWhere((id, stream) => !ids.contains(id));

        for (final c in classes) {
          _workStreams.putIfAbsent(c.id, () => Classroom.works(c.id));

          _subStreams.putIfAbsent(
            c.id,
            () => Classroom.submissionsForClass(c.id),
          );
        }

        final filter = ids.contains(_filter) ? _filter : null;

        final visible = classes
            .where((c) => filter == null || c.id == filter)
            .toList();

        return _collect(classes, visible, filter, 0, [], [], false, false);
      },
    );
  }

  Widget _collect(
    List<ClassRoom> all,
    List<ClassRoom> visible,
    String? filter,
    int index,
    List<ClassWork> works,
    List<Submission> submissions,
    bool workIncomplete,
    bool subIncomplete,
  ) {
    if (index >= visible.length) {
      return MinuteTicker(
        builder: (context, _) => _planner(
          all,
          visible,
          filter,
          works,
          submissions,
          workIncomplete,
          subIncomplete,
        ),
      );
    }

    final cls = visible[index];

    return StreamBuilder<List<ClassWork>>(
      key: ValueKey('teacher-works-${cls.id}'),
      stream: _workStreams[cls.id],
      builder: (context, ws) {
        return StreamBuilder<List<Submission>>(
          key: ValueKey('teacher-subs-${cls.id}'),
          stream: _subStreams[cls.id],
          builder: (context, ss) {
            return _collect(
              all,
              visible,
              filter,
              index + 1,
              [...works, ...?ws.data],
              [...submissions, ...?ss.data],
              workIncomplete || ws.hasError || !ws.hasData,
              subIncomplete || ss.hasError || !ss.hasData,
            );
          },
        );
      },
    );
  }

  Widget _planner(
    List<ClassRoom> all,
    List<ClassRoom> visible,
    String? filter,
    List<ClassWork> works,
    List<Submission> submissions,
    bool workIncomplete,
    bool subIncomplete,
  ) {
    final today = _today();
    final end = _week.add(const Duration(days: 7));

    final classes = {for (final c in visible) c.id: c};

    final validWorks = {for (final w in works) w.id: w};

    final dated = works.where((w) => w.dueDate != null).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    final weekly = dated.where((w) {
      final d = _date(Ph.toPh(w.dueDate!));
      return !d.isBefore(_week) && d.isBefore(end);
    }).toList();

    final dueToday = dated
        .where((w) => _sameDay(Ph.toPh(w.dueDate!), today))
        .toList();

    final pending = <String, int>{};

    for (final s in submissions) {
      final w = validWorks[s.workId];
      final c = classes[s.classId];

      if (w != null &&
          w.classId == s.classId &&
          c != null &&
          c.studentIds.contains(s.studentId) &&
          s.grade == null) {
        pending.update(s.workId, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    final pendingTotal = pending.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );

    final selectedWorks = dated
        .where((w) => _sameDay(Ph.toPh(w.dueDate!), _selected))
        .toList();

    final upcoming = dated
        .where((w) => w.dueDate!.isAfter(DateTime.now()))
        .take(5)
        .toList();

    final review = works.where((w) => pending.containsKey(w.id)).toList()
      ..sort((a, b) => pending[b.id]!.compareTo(pending[a.id]!));

    final incomplete = workIncomplete || subIncomplete;

    return LayoutBuilder(
      builder: (context, bc) {
        final wide = bc.maxWidth >= 1050;
        final metricCols = bc.maxWidth >= 760
            ? 4
            : bc.maxWidth >= 360
            ? 2
            : 1;

        final weekEnd = end.subtract(const Duration(days: 1));

        final metrics = [
          _metric(
            Icons.calendar_month_outlined,
            'Scheduled this week',
            workIncomplete ? '-' : '${weekly.length}',
          ),
          _metric(
            Icons.today_outlined,
            'Due today',
            workIncomplete ? '-' : '${dueToday.length}',
          ),
          _metric(
            Icons.fact_check_outlined,
            'Pending grading',
            incomplete ? '-' : '$pendingTotal',
          ),
          _metric(Icons.school_outlined, 'Teaching classes', '${all.length}'),
        ];

        final schedule = _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading('Weekly schedule'),
              const SizedBox(height: 4),
              Text(
                'Select a day to view its activities.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth < 700
                      ? 700.0
                      : constraints.maxWidth;

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: width,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < 7; i++)
                            Expanded(
                              child: _dayColumn(
                                _week.add(Duration(days: i)),
                                weekly,
                                classes,
                                pending,
                                !incomplete,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );

        final agenda = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading('Teaching priorities'),
                  const SizedBox(height: 4),
                  Text(
                    '${_days[_selected.weekday - 1]}, '
                    '${_shortDate(_selected)}',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  if (selectedWorks.isEmpty)
                    Text(
                      workIncomplete
                          ? 'Activities unavailable.'
                          : 'No deadlines on this day.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  for (final w in selectedWorks)
                    _activity(w, classes, pending[w.id] ?? 0, !incomplete),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading('Grading queue'),
                  const SizedBox(height: 10),
                  if (incomplete)
                    Text(
                      'Grading statistics are incomplete.',
                      style: TextStyle(color: AppColors.textMuted),
                    )
                  else if (review.isEmpty)
                    Text(
                      'No pending submissions to grade.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  for (final w in review.take(5))
                    _activity(w, classes, pending[w.id] ?? 0, !incomplete),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading('Upcoming deadlines'),
                  const SizedBox(height: 10),
                  if (upcoming.isEmpty)
                    Text(
                      workIncomplete
                          ? 'Deadlines unavailable.'
                          : 'No upcoming deadlines.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  for (final w in upcoming)
                    _activity(w, classes, pending[w.id] ?? 0, !incomplete),
                ],
              ),
            ),
          ],
        );

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Wrap(
              spacing: 14,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INSTRUCTOR / SCHEDULE',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Teaching Command Center',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Manage deadlines and classroom activities.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: all.isEmpty ? null : () => _create(all),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Create activity'),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width:
                        (bc.maxWidth - 36 - (metricCols - 1) * 10) / metricCols,
                    child: metric,
                  ),
              ],
            ),

            const SizedBox(height: 14),

            _panel(
              Wrap(
                spacing: 14,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Previous week',
                        onPressed: () => _moveWeek(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        '${_shortDate(_week)} - '
                        '${_shortDate(weekEnd)}, '
                        '${weekEnd.year}',
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next week',
                        onPressed: () => _moveWeek(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                      TextButton(
                        onPressed: _goToday,
                        child: const Text('Today'),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(filter ?? 'all'),
                      initialValue: filter ?? '',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Classroom filter',
                        isDense: true,
                        prefixIcon: Icon(Icons.filter_list, size: 18),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All classrooms'),
                        ),
                        for (final c in all)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _filter = value == '' ? null : value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),

            if (incomplete) ...[
              const SizedBox(height: 12),
              _notice(
                'Some activity or grading records are '
                'loading or unavailable. Incomplete '
                'statistics are not displayed as zero.',
              ),
            ],

            const SizedBox(height: 14),

            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: schedule),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: agenda),
                ],
              )
            else ...[
              schedule,
              const SizedBox(height: 14),
              agenda,
            ],
          ],
        );
      },
    );
  }

  Widget _dayColumn(
    DateTime day,
    List<ClassWork> works,
    Map<String, ClassRoom> classes,
    Map<String, int> pending,
    bool countsAvailable,
  ) {
    final selected = _sameDay(day, _selected);
    final today = _sameDay(day, _today());

    final activities = works
        .where((w) => _sameDay(Ph.toPh(w.dueDate!), day))
        .toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minHeight: 270),
      decoration: BoxDecoration(
        color: selected ? AppColors.brandSoft : AppColors.subtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected || today ? AppColors.brand : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _selected = day),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Text(
                    _days[day.weekday - 1],
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    today ? 'Today' : '${activities.length} tasks',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
          Divider(color: AppColors.border),
          for (final w in activities)
            _activity(
              w,
              classes,
              pending[w.id] ?? 0,
              countsAvailable,
              compact: true,
            ),
        ],
      ),
    );
  }

  Widget _activity(
    ClassWork w,
    Map<String, ClassRoom> classes,
    int pending,
    bool countsAvailable, {
    bool compact = false,
  }) {
    final cls = classes[w.classId];
    final color = cls?.color ?? AppColors.brand;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: () => _open(w),
          child: Container(
            padding: EdgeInsets.all(compact ? 7 : 10),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: color, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11 : 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  cls?.name ?? 'Classroom',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9 : 11,
                    color: AppColors.textMuted,
                  ),
                ),
                if (w.dueDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    Ph.dateTime(w.dueDate!),
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: compact ? 9 : 11,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  countsAvailable && pending > 0
                      ? '$pending to grade'
                      : compact
                      ? '${w.points} pts'
                      : 'Manage assignment',
                  style: TextStyle(
                    color: AppColors.brand,
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
