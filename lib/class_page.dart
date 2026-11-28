import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'assignment_page.dart';
import 'auth_service.dart';
import 'classroom_dialogs.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

class ClassPage extends StatefulWidget {
  final String classId;
  final bool embedded;
  final VoidCallback? onLeave;

  const ClassPage({
    super.key,
    required this.classId,
    this.embedded = false,
    this.onLeave,
  });
  @override
  State<ClassPage> createState() => _ClassPageState();
}

class _ClassPageState extends State<ClassPage> {
  late final Stream<ClassRoom?> _class = Classroom.classStream(widget.classId);

  Future<void> _leave(ClassRoom cls) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Leave ${cls.name}?'),
        content: const Text(
          'You will no longer see this class. You can rejoin with the class code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await Classroom.leaveClass(cls.id);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      if (widget.embedded) {
        widget.onLeave?.call();
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;

    return StreamBuilder<ClassRoom?>(
      stream: _class,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(automaticallyImplyLeading: !widget.embedded),
            body: const EmptyState(
              icon: Icons.error_outline,
              text: 'Could not load this class.',
            ),
          );
        }
        if (!snap.hasData) {
          return Scaffold(
            appBar: AppBar(automaticallyImplyLeading: !widget.embedded),
            body: snap.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: Icons.search_off,
                    text: 'This class no longer exists.',
                  ),
          );
        }
        final cls = snap.data!;

        if (isInstructor) {
          return _InstructorClassWorkspace(
            key: ValueKey(cls.id),
            cls: cls,
            embedded: widget.embedded,
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              automaticallyImplyLeading: !widget.embedded,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cls.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (cls.section.isNotEmpty)
                    Text(
                      cls.section,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
              actions: [
                if (!isInstructor)
                  PopupMenuButton<String>(
                    onSelected: (_) => _leave(cls),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'leave', child: Text('Leave class')),
                    ],
                  ),
              ],
              bottom: TabBar(
                labelColor: AppColors.brand,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.brand,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(text: 'Stream'),
                  Tab(text: 'Classwork'),
                  Tab(text: 'People'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _StreamTab(cls: cls),
                _ClassworkTab(cls: cls),
                _PeopleTab(cls: cls),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _centered(Widget child) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 920),
    child: child,
  ),
);

void _openWork(BuildContext context, ClassRoom cls, ClassWork w) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AssignmentPage(classId: cls.id, workId: w.id),
    ),
  );
}

// ───────────────────────── Stream tab ─────────────────────────

class _FeedItem {
  final DateTime time;
  final Widget widget;
  _FeedItem(this.time, this.widget);
}

class _StreamTab extends StatefulWidget {
  final ClassRoom cls;
  const _StreamTab({required this.cls});
  @override
  State<_StreamTab> createState() => _StreamTabState();
}

class _StreamTabState extends State<_StreamTab> {
  late final Stream<List<Announcement>> _ann = Classroom.announcements(
    widget.cls.id,
  );
  late final Stream<List<ClassWork>> _works = Classroom.works(widget.cls.id);
  final _text = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_text.text.trim().isEmpty || _posting) return;
    setState(() => _posting = true);
    final err = await Classroom.postAnnouncement(widget.cls.id, _text.text);
    if (!mounted) return;
    setState(() => _posting = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      _text.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cls = widget.cls;
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;

    return StreamBuilder<List<Announcement>>(
      stream: _ann,
      builder: (context, a) => StreamBuilder<List<ClassWork>>(
        stream: _works,
        builder: (context, w) {
          if (a.hasError || w.hasError) {
            return const EmptyState(
              icon: Icons.error_outline,
              text: 'Could not load the stream.',
            );
          }
          final items = <_FeedItem>[];
          for (final n in a.data ?? <Announcement>[]) {
            final t = n.createdAt ?? DateTime.now();
            items.add(
              _FeedItem(
                t,
                HoverCard(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: cls.color,
                              child: Text(
                                initialsOf(n.authorName),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  n.authorName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                Text(
                                  Ph.date(t),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          n.text,
                          style: TextStyle(color: AppColors.text, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
          for (final work in w.data ?? <ClassWork>[]) {
            final t = work.createdAt ?? DateTime.now();
            items.add(
              _FeedItem(
                t,
                HoverCard(
                  onTap: () => _openWork(context, cls, work),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: cls.color,
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '${cls.instructorName} posted a new assignment: ${work.title}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(Ph.date(t)),
                  ),
                ),
              ),
            );
          }
          items.sort((x, y) => y.time.compareTo(x.time));

          return _centered(
            ListView(
              padding: EdgeInsets.all(isInstructor ? 10 : 16),
              children: [
                if (!isInstructor)
                  ClassBanner(
                    color: cls.color,
                    height: 170,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            cls.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${cls.section}  •  ${cls.instructorName}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          if (isInstructor) ...[
                            const SizedBox(height: 10),
                            InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(text: cls.joinCode),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Class code copied'),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Class code: ${cls.joinCode}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.copy,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (!isInstructor) const SizedBox(height: 16),
                if (isInstructor)
                  Container(
                    padding: EdgeInsets.all(isInstructor ? 10 : 16),
                    margin: EdgeInsets.only(bottom: isInstructor ? 10 : 16),
                    decoration: cardDecoration(shadow: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TextField(
                          controller: _text,
                          minLines: 2,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'Announce something to your class',
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: _posting ? null : _post,
                          child: Text(_posting ? 'Posting...' : 'Post'),
                        ),
                      ],
                    ),
                  ),
                if (!a.hasData || !w.hasData)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  EmptyState(
                    icon: Icons.forum_outlined,
                    text: isInstructor
                        ? 'Nothing here yet. Post an announcement or create an assignment.'
                        : 'Nothing here yet. Your instructor has not posted anything.',
                  )
                else
                  for (var i = 0; i < items.length; i++)
                    FadeSlideIn(index: i, child: items[i].widget),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── Classwork tab ─────────────────────────

class _ClassworkTab extends StatefulWidget {
  final ClassRoom cls;
  const _ClassworkTab({required this.cls});
  @override
  State<_ClassworkTab> createState() => _ClassworkTabState();
}

class _ClassworkTabState extends State<_ClassworkTab> {
  late final Stream<List<ClassWork>> _works = Classroom.works(widget.cls.id);
  Stream<List<Submission>>? _mine;

  @override
  void initState() {
    super.initState();
    if (!(AuthService.currentUser?.isInstructor ?? false)) {
      _mine = Classroom.mySubmissionsInClass(widget.cls.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cls = widget.cls;
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;

    return StreamBuilder<List<ClassWork>>(
      stream: _works,
      builder: (context, w) {
        if (w.hasError) {
          return const EmptyState(
            icon: Icons.error_outline,
            text: 'Could not load classwork.',
          );
        }
        if (!w.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final works = w.data!;

        Widget list(Map<String, Submission> mine) {
          return MinuteTicker(
            builder: (context, now) => _centered(
              ListView(
                padding: EdgeInsets.all(isInstructor ? 10 : 16),
                children: [
                  if (works.isEmpty)
                    const EmptyState(
                      icon: Icons.assignment_outlined,
                      text: 'No assignments yet.',
                    ),
                  for (var i = 0; i < works.length; i++)
                    FadeSlideIn(
                      index: i,
                      child: HoverCard(
                        onTap: () => _openWork(context, cls, works[i]),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: cls.color,
                            child: const Icon(
                              Icons.assignment_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            works[i].title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            works[i].dueDate == null
                                ? 'No due date'
                                : 'Due ${Ph.dateTime(works[i].dueDate!)}',
                          ),
                          trailing: isInstructor
                              ? Text(
                                  '${works[i].points} pts',
                                  style: TextStyle(color: AppColors.textMuted),
                                )
                              : StatusChip(
                                  statusOf(works[i], mine[works[i].id], now),
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }

        if (isInstructor) return list(const {});
        return StreamBuilder<List<Submission>>(
          stream: _mine,
          builder: (context, s) {
            final map = {for (final x in s.data ?? <Submission>[]) x.workId: x};
            return list(map);
          },
        );
      },
    );
  }
}

// ───────────────────────── People tab ─────────────────────────

class _PeopleTab extends StatelessWidget {
  final ClassRoom cls;
  const _PeopleTab({required this.cls});

  Future<void> _remove(BuildContext context, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Remove $name?'),
        content: const Text(
          'They will lose access to this class. Their past submissions stay saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await Classroom.removeStudent(cls.id, id);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInstructor = AuthService.currentUser?.isInstructor ?? false;

    Widget header(String t, {String? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                t,
                style: TextStyle(
                  fontSize: 22,
                  color: cls.color,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (trailing != null)
                Text(
                  trailing,
                  style: TextStyle(
                    color: cls.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          Divider(color: cls.color, thickness: 1.5),
        ],
      ),
    );

    return _centered(
      ListView(
        padding: EdgeInsets.all(isInstructor ? 10 : 16),
        children: [
          header('Teacher'),
          HoverCard(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: cls.color,
                child: Text(
                  initialsOf(cls.instructorName),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(
                cls.instructorName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          header(
            isInstructor ? 'Enrolled students' : 'Classmates',
            trailing:
                '${cls.studentIds.length} student${cls.studentIds.length == 1 ? '' : 's'}',
          ),
          if (cls.studentIds.isEmpty)
            EmptyState(
              icon: Icons.group_add_outlined,
              text: 'No students yet. Share the class code: ${cls.joinCode}',
            )
          else
            FutureBuilder<Map<String, String>>(
              future: Classroom.names(cls.studentIds),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final names = snap.data!;
                final ids = [...cls.studentIds]
                  ..sort((a, b) => (names[a] ?? '').compareTo(names[b] ?? ''));
                return Column(
                  children: [
                    for (var i = 0; i < ids.length; i++)
                      FadeSlideIn(
                        index: i,
                        child: HoverCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.subtle,
                              child: Text(
                                initialsOf(names[ids[i]] ?? '?'),
                                style: TextStyle(color: AppColors.text),
                              ),
                            ),
                            title: Text(names[ids[i]] ?? 'Student'),
                            trailing: isInstructor
                                ? PopupMenuButton<String>(
                                    onSelected: (_) => _remove(
                                      context,
                                      ids[i],
                                      names[ids[i]] ?? 'this student',
                                    ),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'remove',
                                        child: Text('Remove from class'),
                                      ),
                                    ],
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _InstructorClassWorkspace extends StatefulWidget {
  final ClassRoom cls;

  final bool embedded;

  const _InstructorClassWorkspace({
    super.key,
    required this.cls,
    this.embedded = false,
  });

  @override
  State<_InstructorClassWorkspace> createState() =>
      _InstructorClassWorkspaceState();
}

class _InstructorClassWorkspaceState extends State<_InstructorClassWorkspace> {
  int _selected = 0;

  static const _labels = ['Stream', 'Classwork', 'People'];

  static const _icons = [
    Icons.forum_outlined,
    Icons.assignment_outlined,
    Icons.groups_outlined,
  ];

  static const _descriptions = [
    'Announcements and recent classroom activity.',
    'Manage assignments and review student work.',
    'View and manage classroom membership.',
  ];

  Future<void> _copyCode() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.cls.joinCode));

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Class code copied.')));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not copy the class code.')),
      );
    }
  }

  Widget _navigationItem(int index) {
    final selected = _selected == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.selectedBg : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          selected: selected,
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          leading: Icon(
            _icons[index],
            color: selected ? AppColors.brand : AppColors.textMuted,
            size: 20,
          ),
          title: Text(
            _labels[index],
            style: TextStyle(
              color: AppColors.text,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
          onTap: () => setState(() => _selected = index),
        ),
      ),
    );
  }

  Widget _sidebar() {
    final cls = widget.cls;

    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: cardDecoration(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: Text(
              'CLASSROOM',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ),

          for (var i = 0; i < _labels.length; i++) _navigationItem(i),

          const SizedBox(height: 8),

          Divider(color: AppColors.border),

          const SizedBox(height: 8),

          Text(
            'CLASS CODE',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.subtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    cls.joinCode,
                    style: TextStyle(
                      color: AppColors.brand,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy class code',
                  onPressed: _copyCode,
                  icon: Icon(
                    Icons.copy_outlined,
                    color: AppColors.brand,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Text(
            '${cls.studentIds.length} enrolled students',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),

          if (cls.room.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Room: ${cls.room}',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mobileNavigation() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: cardDecoration(),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (var i = 0; i < _labels.length; i++)
            ChoiceChip(
              label: Text(_labels[i]),
              avatar: Icon(_icons[i], size: 17, color: AppColors.brand),
              selected: _selected == i,
              selectedColor: AppColors.selectedBg,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: AppColors.text,
                fontWeight: _selected == i ? FontWeight.w700 : FontWeight.w500,
              ),
              onSelected: (_) => setState(() => _selected = i),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cls = widget.cls;

    return Scaffold(
      backgroundColor: AppColors.bg,

      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        toolbarHeight: 64,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              cls.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${cls.section} - ${cls.studentIds.length} students',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: 'Copy class code',
            onPressed: _copyCode,
            icon: Icon(Icons.key_outlined, color: AppColors.brand),
          ),

          const SizedBox(width: 8),

          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: FilledButton.icon(
              onPressed: () => showCreateWorkDialog(context, cls.id),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create work'),
            ),
          ),
        ],
      ),

      body: LayoutBuilder(
        builder: (context, bc) {
          final wide = !widget.embedded && bc.maxWidth >= 760;

          final content = Container(
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _labels[_selected],
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _descriptions[_selected],
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: 1, color: AppColors.border),

                Expanded(
                  child: IndexedStack(
                    index: _selected,
                    children: [
                      _StreamTab(cls: cls),
                      _ClassworkTab(cls: cls),
                      _PeopleTab(cls: cls),
                    ],
                  ),
                ),
              ],
            ),
          );

          return Padding(
            padding: EdgeInsets.all(wide ? 16 : 10),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sidebar(),
                      const SizedBox(width: 12),
                      Expanded(child: content),
                    ],
                  )
                : Column(
                    children: [
                      _mobileNavigation(),
                      const SizedBox(height: 10),
                      Expanded(child: content),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class ClassroomNavigation extends InheritedWidget {
  final ValueChanged<ClassRoom> onOpen;

  const ClassroomNavigation({
    super.key,
    required this.onOpen,
    required super.child,
  });

  static void open(BuildContext context, ClassRoom cls) {
    final scope = context.getInheritedWidgetOfExactType<ClassroomNavigation>();

    if (scope != null) {
      scope.onOpen(cls);
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ClassPage(classId: cls.id)));
    }
  }

  @override
  bool updateShouldNotify(ClassroomNavigation oldWidget) {
    return oldWidget.onOpen != onOpen;
  }
}
