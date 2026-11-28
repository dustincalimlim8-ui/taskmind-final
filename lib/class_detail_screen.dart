import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';
import 'auth_service.dart';
import 'assignment_detail_screen.dart';
import 'compose_message_dialog.dart';

class ClassDetailScreen extends StatelessWidget {
  final String classId;
  const ClassDetailScreen({super.key, required this.classId});

  Future<void> _composeAnnouncement(BuildContext context, AppClass cls) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Post to ${cls.title}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 360,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Write an announcement for this class...',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please write something'
                  : null,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              AppData.addAnnouncement(
                classId: cls.id,
                author: AuthService.currentUser?.name ?? 'Guest',
                message: controller.text,
              );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final cls = AppData.classById(classId);
        final classAssignments = AppData.assignmentsForClass(classId)
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        final grade = AppData.gradeForClass(classId);
        final classAnnouncements = AppData.announcementsForClass(classId);

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            backgroundColor: cls.color,
            foregroundColor: Colors.white,
            title: Text(cls.title, style: const TextStyle(fontSize: 15)),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // ── Overview card ──
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cls.code,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cls.schedule,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.people_outline,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${cls.students} students',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 24, color: AppColors.subtle),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: const Color(0xFF1E293B),
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Instructor',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textFaint,
                                ),
                              ),
                              Text(
                                cls.instructor,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => showComposeMessageDialog(
                            context,
                            recipientName: cls.instructor,
                          ),
                          icon: const Icon(Icons.email_outlined, size: 14),
                          label: const Text(
                            'Message',
                            style: TextStyle(fontSize: 11),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: BorderSide(color: AppColors.border),
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 24, color: AppColors.subtle),
                    Row(
                      children: [
                        Text(
                          'Current Grade',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${grade.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: cls.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Assignments ──
              Text(
                'Assignments',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              if (classAssignments.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No assignments for this class yet.',
                    style: TextStyle(fontSize: 12, color: AppColors.textFaint),
                  ),
                )
              else
                ...classAssignments.map(
                  (a) => Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: ListTile(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AssignmentDetailScreen(assignmentId: a.id),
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
                        'Due ${a.dueDate.month}/${a.dueDate.day}/${a.dueDate.year}',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: a.status.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          a.status.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: a.status.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // ── Announcements ──
              Row(
                children: [
                  Text(
                    'Announcements',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _composeAnnouncement(context, cls),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Post'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (classAnnouncements.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No announcements posted for this class yet.',
                    style: TextStyle(fontSize: 12, color: AppColors.textFaint),
                  ),
                )
              else
                ...classAnnouncements.map(
                  (ann) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              ann.author,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _timeAgo(ann.postedAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textFaint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(ann.message, style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => AppData.toggleLike(ann.id),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ann.liked
                                    ? Icons.thumb_up
                                    : Icons.thumb_up_outlined,
                                size: 13,
                                color: ann.liked
                                    ? AppColors.accent
                                    : AppColors.textFaint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${ann.likes}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textFaint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
