import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'auth_screen.dart';
import 'auth_service.dart';
import 'calendar_view.dart';
import 'class_home_screen.dart';
import 'class_page.dart';
import 'classroom_dialogs.dart';
import 'classroom_service.dart';
import 'grades_view.dart';
import 'notification_bell.dart';
import 'responsive.dart';
import 'settings_screen.dart';
import 'todo_screen.dart';

class _Nav {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget Function() page;
  const _Nav(this.label, this.icon, this.activeIcon, this.page);
}

class ClassroomShell extends StatefulWidget {
  const ClassroomShell({super.key});
  @override
  State<ClassroomShell> createState() => _ClassroomShellState();
}

class _ClassroomShellState extends State<ClassroomShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;
  ClassRoom? _selectedClass;
  Stream<List<ClassRoom>>? _classes;

  List<_Nav> _navs(AppUser u) => [
    _Nav(
      'Home',
      Icons.home_outlined,
      Icons.home_rounded,
      () => const ClassHomeScreen(),
    ),
    _Nav(
      'Calendar',
      Icons.calendar_month_outlined,
      Icons.calendar_month_rounded,
      () => const CalendarView(),
    ),
    if (!u.isInstructor)
      _Nav(
        'To-do',
        Icons.checklist_rtl,
        Icons.checklist_rtl,
        () => const TodoScreen(),
      ),
    _Nav(
      u.isInstructor ? 'Gradebook' : 'Grades',
      Icons.grading_outlined,
      Icons.grading_rounded,
      () => const GradesView(),
    ),
    _Nav(
      'Settings',
      Icons.settings_outlined,
      Icons.settings_rounded,
      () => const SettingsScreen(),
    ),
  ];

  void _logout() {
    AuthService.logout();
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
  }

  void _go(int i) {
    _scaffoldKey.currentState?.closeDrawer();
    setState(() {
      _index = i;
      _selectedClass = null;
    });
  }

  void _openClass(ClassRoom c) {
    _scaffoldKey.currentState?.closeDrawer();
    setState(() {
      _index = 0;
      _selectedClass = c;
    });
  }

  Widget _sidebar(AppUser user, List<_Nav> navs) {
    _classes ??= Classroom.myClasses();
    return Container(
      width: 276,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.82),
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A4D39), Color(0xFF14916B)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'TaskMind',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var i = 0; i < navs.length; i++)
                    _SideItem(
                      icon: Icon(
                        _selectedClass == null && _index == i
                            ? navs[i].activeIcon
                            : navs[i].icon,
                        color: _selectedClass == null && _index == i
                            ? AppColors.brand
                            : AppColors.textMuted,
                      ),
                      label: navs[i].label,
                      selected: _selectedClass == null && _index == i,
                      onTap: () => _go(i),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
                    child: Text(
                      user.isInstructor ? 'TEACHING' : 'ENROLLED',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ),
                  StreamBuilder<List<ClassRoom>>(
                    stream: _classes,
                    builder: (context, snap) => Column(
                      children: (snap.data ?? <ClassRoom>[])
                          .map(
                            (c) => _SideItem(
                              icon: CircleAvatar(
                                radius: 13,
                                backgroundColor: c.color,
                                child: Text(
                                  c.name.isEmpty
                                      ? '?'
                                      : c.name[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              label: c.name,
                              selected: _selectedClass?.id == c.id,
                              onTap: () => _openClass(c),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.subtle,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.brand,
                    foregroundImage: user.photoBytes == null
                        ? null
                        : MemoryImage(user.photoBytes!),
                    child: Text(
                      user.initials,
                      style: TextStyle(
                        color: AppColors.isDark ? Colors.black : Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          UserRole.label(user.role),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Log out',
                    icon: const Icon(Icons.logout, size: 20),
                    color: AppColors.coral,
                    onPressed: _logout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppUser?>(
      valueListenable: AuthService.currentUserNotifier,
      builder: (context, user, _) {
        if (user == null) return const AuthScreen();
        final desktop = ResponsiveLayout.isDesktop(context);
        final navs = _navs(user);
        if (_index >= navs.length) _index = 0;
        final bottomCount = navs.length - 1; // Settings lives in the drawer

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.bg,
          drawer: desktop ? null : Drawer(child: _sidebar(user, navs)),
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: desktop
                ? null
                : IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
            titleSpacing: desktop ? 24 : 0,
            title: Text(
              _selectedClass?.name ??
                  (desktop ? navs[_index].label : 'TaskMind'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            actions: [
              const NotificationBell(),
              const SizedBox(width: 4),
              if (desktop)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: ElevatedButton.icon(
                    onPressed: () => user.isInstructor
                        ? showCreateClassDialog(context)
                        : showJoinClassDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      user.isInstructor ? 'Create class' : 'Join class',
                    ),
                  ),
                )
              else
                IconButton(
                  tooltip: user.isInstructor ? 'Create class' : 'Join class',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => user.isInstructor
                      ? showCreateClassDialog(context)
                      : showJoinClassDialog(context),
                ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppColors.isDark
                    ? const [
                        Color(0xFF17343B),
                        Color(0xFF294B49),
                        Color(0xFF326253),
                      ]
                    : const [
                        Color(0xFFEAF5EF),
                        Color(0xFFDCEEE6),
                        Color(0xFFB4D8CA),
                      ],
              ),
            ),
            child: Row(
              children: [
                if (desktop)
                  ClipRect(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: _sidebar(user, navs),
                    ),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(
                        '${user.role}-${_selectedClass?.id ?? "nav-$_index"}',
                      ),
                      child: ClassroomNavigation(
                        onOpen: _openClass,
                        child: _selectedClass == null
                            ? navs[_index].page()
                            : ClassPage(
                                key: ValueKey(_selectedClass!.id),
                                classId: _selectedClass!.id,
                                embedded: true,
                                onLeave: () => _go(0),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: desktop
              ? null
              : NavigationBar(
                  backgroundColor: AppColors.surface,
                  indicatorColor: AppColors.brandSoft,
                  selectedIndex: _index.clamp(0, bottomCount - 1),
                  onDestinationSelected: _go,
                  destinations: [
                    for (var i = 0; i < bottomCount; i++)
                      NavigationDestination(
                        icon: Icon(navs[i].icon),
                        selectedIcon: Icon(
                          navs[i].activeIcon,
                          color: AppColors.brand,
                        ),
                        label: navs[i].label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _SideItem extends StatefulWidget {
  final Widget icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SideItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? AppColors.brandSoft
        : (_hover ? AppColors.subtle : Colors.transparent);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: EdgeInsets.fromLTRB(_hover ? 16 : 12, 11, 12, 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              widget.icon,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: widget.selected
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: widget.selected ? AppColors.brand : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
