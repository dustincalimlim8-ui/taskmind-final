import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';
import 'app_search_field.dart';
import 'add_class_dialog.dart';
import 'class_detail_screen.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  int _selectedFilterIndex = 0; // 0 = All, 1 = Active, 2 = Archived
  final List<String> _filters = ['All Classes', 'Active', 'Archived'];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AppClass> _applyFilters(List<AppClass> classes) {
    return classes.where((c) {
      final matchesTab =
          _selectedFilterIndex == 0 ||
          (_selectedFilterIndex == 1 && !c.archived) ||
          (_selectedFilterIndex == 2 && c.archived);
      final matchesSearch = matchesQuery(_query, [c.title, c.code, c.schedule]);
      return matchesTab && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final classes = _applyFilters(AppData.classes);

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 32.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Portal',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                        Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                        Text(
                          'Classes Dashboard',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        AppSearchField(
                          controller: _searchController,
                          hintText: 'Search classes...',
                          onChanged: (value) => setState(() => _query = value),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () => showJoinClassDialog(context),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Join Class'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D8043),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Classes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Track your semester schedule, progress, and performance.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.subtle,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: List.generate(_filters.length, (index) {
                          bool isSelected = _selectedFilterIndex == index;
                          return InkWell(
                            onTap: () =>
                                setState(() => _selectedFilterIndex = index),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.05,
                                          ),
                                          blurRadius: 2,
                                          offset: const Offset(0, 1),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Text(
                                _filters[index],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.indigoText
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                if (classes.isEmpty)
                  SearchEmptyState(
                    query: _query.isEmpty
                        ? _filters[_selectedFilterIndex]
                        : _query,
                    what: 'classes',
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxisCount = constraints.maxWidth > 900
                          ? 3
                          : (constraints.maxWidth > 600 ? 2 : 1);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          mainAxisExtent: 280,
                        ),
                        itemCount: classes.length,
                        itemBuilder: (context, index) {
                          final cls = classes[index];
                          final grade = AppData.gradeForClass(cls.id);
                          final pendingCount =
                              AppData.assignmentsForClass(cls.id)
                                  .where(
                                    (a) =>
                                        a.status != AssignmentStatus.completed,
                                  )
                                  .length;

                          return Card(
                            elevation: 0,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: AppColors.border),
                            ),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ClassDetailScreen(classId: cls.id),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 90,
                                    width: double.infinity,
                                    color: cls.color,
                                    child: Stack(
                                      children: [
                                        if (cls.archived)
                                          const Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Icon(
                                              Icons.archive_outlined,
                                              color: Colors.white70,
                                              size: 18,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cls.title,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: AppColors.text,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            cls.code,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          const Spacer(),
                                          Divider(
                                            height: 1,
                                            color: AppColors.subtle,
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${grade.toStringAsFixed(0)}%',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: cls.color,
                                                ),
                                              ),
                                              Text(
                                                pendingCount == 0
                                                    ? 'All caught up'
                                                    : '$pendingCount pending',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: pendingCount == 0
                                                      ? const Color(0xFF16A34A)
                                                      : const Color(0xFFD97706),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              TextButton.icon(
                                                onPressed: () {
                                                  AppData.toggleArchived(
                                                    cls.id,
                                                  );
                                                },
                                                icon: Icon(
                                                  cls.archived
                                                      ? Icons.unarchive_outlined
                                                      : Icons.archive_outlined,
                                                  size: 14,
                                                ),
                                                label: Text(
                                                  cls.archived
                                                      ? 'Unarchive'
                                                      : 'Archive',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                  ),
                                                ),
                                                style: TextButton.styleFrom(
                                                  padding: EdgeInsets.zero,
                                                  minimumSize: const Size(0, 0),
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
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
                        },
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
}
