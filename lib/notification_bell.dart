import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'assignment_page.dart';
import 'auth_service.dart';
import 'class_page.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

class _Note {
  final IconData icon;
  final Color color;
  final String text;
  final String sub;
  final VoidCallback onTap;
  _Note(this.icon, this.color, this.text, this.sub, this.onTap);
}

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  late final Stream<List<AppNotification>> _notes = Classroom.myNotifications();
  Stream<List<ClassRoom>>? _classes;
  Stream<List<Submission>>? _subs;
  Stream<List<ClassWork>>? _works;
  String _key = '';

  Stream<List<ClassWork>> _worksFor(List<String> ids) {
    final k = ids.join(',');
    if (_works == null || k != _key) {
      _key = k;
      _works = Classroom.worksForClasses(ids);
    }
    return _works!;
  }

  void _open(String classId, String? workId) {
    if (workId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AssignmentPage(classId: classId, workId: workId),
        ),
      );
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ClassPage(classId: classId)));
    }
  }

  /// Automatic reminders: due today / due tomorrow / missing.
  List<_Note> _reminders(
    List<ClassWork> works,
    List<Submission> subs,
    DateTime now,
  ) {
    final done = {for (final s in subs) s.workId};
    final today = Ph.now();
    final todayUtc = DateTime.utc(today.year, today.month, today.day);
    final out = <_Note>[];
    for (final w in works) {
      final due = w.dueDate;
      if (due == null || done.contains(w.id)) continue;
      if (now.isAfter(due)) {
        if (now.difference(due) < const Duration(days: 7)) {
          out.add(
            _Note(
              Icons.error_outline,
              AppColors.coral,
              'Missing: ${w.title}',
              'Was due ${Ph.dateTime(due)}',
              () => _open(w.classId, w.id),
            ),
          );
        }
        continue;
      }
      final p = Ph.toPh(due);
      final d = DateTime.utc(
        p.year,
        p.month,
        p.day,
      ).difference(todayUtc).inDays;
      if (d == 0 || d == 1) {
        out.add(
          _Note(
            Icons.alarm,
            AppColors.amber,
            '${w.title} is due ${d == 0 ? 'today' : 'tomorrow'}',
            Ph.dateTime(due),
            () => _open(w.classId, w.id),
          ),
        );
      }
    }
    return out;
  }

  Widget _button(List<AppNotification> notes, List<_Note> reminders) {
    final unread = notes.where((n) => !n.read).length;
    final count = unread + reminders.length;
    final stored = notes
        .take(15)
        .map(
          (n) => _Note(
            Icons.notifications_active_outlined,
            AppColors.brand,
            n.text,
            '${n.fromName}${n.createdAt != null ? '  •  ${Ph.dateTime(n.createdAt!)}' : ''}',
            () => _open(n.classId, n.workId),
          ),
        )
        .toList();
    final all = [...reminders, ...stored];

    return PopupMenuButton<VoidCallback>(
      tooltip: 'Notifications',
      offset: const Offset(0, 46),
      constraints: const BoxConstraints(minWidth: 300, maxWidth: 380),
      onOpened: () {
        if (unread > 0) Classroom.markAllRead(notes);
      },
      onSelected: (f) => f(),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.notifications_none_rounded),
      ),
      itemBuilder: (_) {
        if (all.isEmpty) {
          return [
            PopupMenuItem<VoidCallback>(
              enabled: false,
              child: Text(
                'You are all caught up 🎉',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ];
        }
        return all
            .map(
              (n) => PopupMenuItem<VoidCallback>(
                value: n.onTap,
                child: Row(
                  children: [
                    Icon(n.icon, color: n.color, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            n.sub,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;

    return StreamBuilder<List<AppNotification>>(
      stream: _notes,
      builder: (context, n) {
        final notes = n.data ?? <AppNotification>[];
        if (isInstructor) return _button(notes, const []);

        return StreamBuilder<List<ClassRoom>>(
          stream: _classes ??= Classroom.myClasses(),
          builder: (context, cs) {
            final ids = (cs.data ?? <ClassRoom>[]).map((e) => e.id).toList();
            return StreamBuilder<List<ClassWork>>(
              stream: _worksFor(ids),
              builder: (context, ws) => StreamBuilder<List<Submission>>(
                stream: _subs ??= Classroom.mySubmissions(),
                builder: (context, ss) => MinuteTicker(
                  builder: (context, now) => _button(
                    notes,
                    _reminders(ws.data ?? [], ss.data ?? [], now),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
