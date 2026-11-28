import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';
import 'app_search_field.dart';
import 'auth_service.dart';
import 'add_class_dialog.dart';
import 'class_detail_screen.dart';
import 'assignment_detail_screen.dart';

const Color _kPrimaryGreen = Color(0xFF0D8043);
Color get _kTextDark => AppColors.text;
Color get _kTextMuted => AppColors.textMuted;
Color get _kBorder => AppColors.border;

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const DashboardScreen({super.key, this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String get _firstName {
    final name = AuthService.currentUser?.name.trim() ?? '';
    if (name.isEmpty) return '';
    final first = name.split(RegExp(r'\s+')).first;
    return first[0].toUpperCase() + first.substring(1);
  }

  void _openNotifications() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final dueSoon = AppData.dueSoon();
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Notifications',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (dueSoon.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'You\'re all caught up. Nothing due soon.',
                      style: TextStyle(color: _kTextMuted),
                    ),
                  ),
                )
              else
                ...dueSoon.map((a) {
                  final cls = AppData.classById(a.classId);
                  final overdue = a.dueDate.isBefore(DateTime.now());
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: cls.color,
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    title: Text(
                      a.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      overdue
                          ? '${cls.title} - overdue'
                          : '${cls.title} - due soon',
                      style: TextStyle(
                        fontSize: 11,
                        color: overdue ? Colors.red : _kTextMuted,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AssignmentDetailScreen(assignmentId: a.id),
                        ),
                      );
                    },
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final greeting = _firstName.isEmpty
            ? '$_greeting! '
            : '$_greeting, $_firstName! ';
        final activeClasses = AppData.classes
            .where((c) => !c.archived)
            .toList();
        final classes = activeClasses
            .where((c) => matchesQuery(_query, [c.title, c.code]))
            .take(4)
            .toList();
        final upcoming = AppData.upcoming(limit: 4).where((a) {
          final cls = AppData.classById(a.classId);
          return matchesQuery(_query, [a.title, cls.title]);
        }).toList();
        final announcements = AppData.announcements
            .where((a) => matchesQuery(_query, [a.message, a.author]))
            .take(4)
            .toList();

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(),
                const SizedBox(height: 28),
                Text(
                  greeting,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: _kTextDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Here's what's happening in your classes today.",
                  style: TextStyle(fontSize: 13, color: _kTextMuted),
                ),
                const SizedBox(height: 28),
                _buildClassesHeader(),
                const SizedBox(height: 16),
                _buildClassGrid(classes),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final upcomingCard = _UpcomingCard(
                      items: upcoming,
                      onViewAll: () => widget.onNavigate?.call(3),
                    );
                    final announcementsCard = _AnnouncementsCard(
                      announcements: announcements,
                    );

                    if (constraints.maxWidth >= 760) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: upcomingCard),
                          const SizedBox(width: 20),
                          Expanded(child: announcementsCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        upcomingCard,
                        const SizedBox(height: 20),
                        announcementsCard,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar() {
    final initials = AuthService.currentUser?.initials ?? '?';
    final dueSoonCount = AppData.dueSoon().length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: AppSearchField(
                  controller: _searchController,
                  hintText: 'Search for classes, assignments, and more',
                  width: null,
                  height: 40,
                  fillColor: AppColors.subtle,
                  bordered: false,
                  borderRadius: 8,
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: _openNotifications,
                icon: Icon(
                  Icons.notifications_none_outlined,
                  size: 22,
                  color: _kTextDark,
                ),
              ),
              if (dueSoonCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      '$dueSoonCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFF1E293B),
            child: Text(
              initials,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassesHeader() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      children: [
        Text(
          'Your Classes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTextDark,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => widget.onNavigate?.call(1),
              child: const Text(
                'View all classes',
                style: TextStyle(
                  color: _kPrimaryGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () => showJoinClassDialog(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Join Class'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildClassGrid(List<AppClass> classes) {
    if (classes.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'No matching classes.',
          style: TextStyle(color: _kTextMuted),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 900 ? 4 : (w >= 560 ? 2 : 1);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 190,
          ),
          itemCount: classes.length,
          itemBuilder: (context, index) => _ClassCard(cls: classes[index]),
        );
      },
    );
  }
}

class _ClassCard extends StatelessWidget {
  final AppClass cls;
  const _ClassCard({required this.cls});

  @override
  Widget build(BuildContext context) {
    final grade = AppData.gradeForClass(cls.id);
    final pending = AppData.assignmentsForClass(cls.id)
        .where((a) => a.status != AssignmentStatus.completed)
        .length;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: _kBorder),
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ClassDetailScreen(classId: cls.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 60, width: double.infinity, color: cls.color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cls.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _kTextDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cls.code,
                      style: TextStyle(fontSize: 11, color: _kTextMuted),
                    ),
                    const Spacer(),
                    Divider(height: 1, color: AppColors.subtle),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            pending == 0 ? 'All caught up' : '$pending pending',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: pending == 0 ? _kPrimaryGreen : Colors.red,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${grade.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: cls.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  final List<AppAssignment> items;
  final VoidCallback onViewAll;

  const _UpcomingCard({required this.items, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upcoming',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Nothing upcoming.',
                style: TextStyle(fontSize: 12, color: _kTextMuted),
              ),
            ),
          ...items.map((item) {
            final cls = AppData.classById(item.classId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AssignmentDetailScreen(assignmentId: item.id),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cls.color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _kTextDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cls.title,
                            style: TextStyle(fontSize: 11, color: _kTextMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${item.dueDate.month}/${item.dueDate.day}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _kTextDark,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onViewAll,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'View all assignments',
                  style: TextStyle(
                    color: _kPrimaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementsCard extends StatelessWidget {
  final List<AppAnnouncement> announcements;
  const _AnnouncementsCard({required this.announcements});

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inHours < 24) {
      return diff.inHours <= 0 ? 'Just now' : '${diff.inHours}h ago';
    }
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Announcements',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _kTextDark,
            ),
          ),
          const SizedBox(height: 16),
          if (announcements.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'No announcements yet.',
                style: TextStyle(fontSize: 12, color: _kTextMuted),
              ),
            ),
          for (int i = 0; i < announcements.length; i++) ...[
            _buildAnnouncement(context, announcements[i]),
            if (i != announcements.length - 1)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: _kBorder),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnnouncement(BuildContext context, AppAnnouncement item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: AppColors.borderStrong,
              child: Icon(Icons.person, size: 15, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${item.author} - ${_timeAgo(item.postedAt)}',
                style: TextStyle(fontSize: 10, color: _kTextMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(item.message, style: TextStyle(fontSize: 12, color: _kTextDark)),
        const SizedBox(height: 10),
        InkWell(
          onTap: () => AppData.toggleLike(item.id),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Icon(
                  item.liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  size: 14,
                  color: item.liked ? _kPrimaryGreen : _kTextMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  '${item.likes}',
                  style: TextStyle(fontSize: 11, color: _kTextMuted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
