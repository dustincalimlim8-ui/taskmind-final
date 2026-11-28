import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';
import 'assignment_detail_screen.dart';

class AssignmentsScreen extends StatelessWidget {
  const AssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final assignments = List<AppAssignment>.from(AppData.assignments)
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        return Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Assignments',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Track and submit your coursework tasks',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (assignments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Text(
                        'No assignments yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ...assignments.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _AssignmentCard(assignment: a),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final AppAssignment assignment;
  const _AssignmentCard({required this.assignment});

  String _formatDate(DateTime d) {
    const months = [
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
    final overdue =
        assignment.status != AssignmentStatus.completed &&
        d.isBefore(DateTime.now());
    final prefix = assignment.status == AssignmentStatus.completed
        ? 'Submitted'
        : overdue
        ? 'Overdue'
        : 'Due';
    return '$prefix: ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  IconData _iconFor(String classId) {
    switch (classId) {
      case 'appdev':
        return Icons.code;
      case 'ias':
        return Icons.security;
      case 'webtech':
        return Icons.language;
      case 'dbms':
        return Icons.storage;
      default:
        return Icons.assignment_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cls = AppData.classById(assignment.classId);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentDetailScreen(assignmentId: assignment.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: cls.color.withValues(alpha: 0.15),
                child: Icon(_iconFor(cls.id), color: cls.color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cls.title,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(assignment.dueDate),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<AssignmentStatus>(
                tooltip: 'Change status',
                onSelected: (status) =>
                    AppData.setAssignmentStatus(assignment.id, status),
                itemBuilder: (context) => AssignmentStatus.values
                    .map((s) => PopupMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                child: Chip(
                  label: Text(
                    assignment.status.label,
                    style: TextStyle(
                      color: assignment.status.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: assignment.status.color.withValues(
                    alpha: 0.1,
                  ),
                  side: BorderSide.none,
                  avatar: Icon(
                    Icons.arrow_drop_down,
                    size: 16,
                    color: assignment.status.color,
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
