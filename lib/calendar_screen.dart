import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';
import 'assignment_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();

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
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final dueSelectedDay = AppData.dueOn(_selectedDay);
        final upcoming = AppData.upcoming(limit: 8);

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Calendar',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap a date to see what\'s due that day. Flutter\'s built-in '
                  'calendar can\'t show a dot on every due date, so upcoming '
                  'items are also listed below.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                Card(
                  child: CalendarDatePicker(
                    initialDate: _selectedDay,
                    firstDate: DateTime(2025),
                    lastDate: DateTime(2030),
                    onDateChanged: (date) =>
                        setState(() => _selectedDay = date),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Selected day ──
                Text(
                  'Due on ${_formatDate(_selectedDay)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (dueSelectedDay.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Nothing due this day.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  )
                else
                  ...dueSelectedDay.map((a) => _AssignmentTile(assignment: a)),

                const SizedBox(height: 28),

                // ── Everything coming up, regardless of selected day ──
                const Text(
                  'Upcoming Assignments',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (upcoming.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Nothing upcoming. You\'re all caught up!',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  )
                else
                  ...upcoming.map((a) => _AssignmentTile(assignment: a)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  final AppAssignment assignment;
  const _AssignmentTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final cls = AppData.classById(assignment.classId);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AssignmentDetailScreen(assignmentId: assignment.id),
          ),
        ),
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: cls.color,
          child: const Icon(
            Icons.assignment_outlined,
            color: Colors.white,
            size: 15,
          ),
        ),
        title: Text(
          assignment.title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          cls.title,
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: assignment.status.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            assignment.status.label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: assignment.status.color,
            ),
          ),
        ),
      ),
    );
  }
}
