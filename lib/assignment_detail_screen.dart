import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_data.dart';

class AssignmentDetailScreen extends StatelessWidget {
  final String assignmentId;
  const AssignmentDetailScreen({super.key, required this.assignmentId});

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

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickFiles(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: true);
      if (result == null) return; // user cancelled
      for (final f in result.files) {
        AppData.addAttachment(
          assignmentId,
          AppAttachment(name: f.name, size: f.size),
        );
      }
      messenger.showSnackBar(
        SnackBar(content: Text('${result.files.length} file(s) added')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not add file: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppData.version,
      builder: (context, _, _) {
        final assignment = AppData.assignments.firstWhere(
          (a) => a.id == assignmentId,
        );
        final cls = AppData.classById(assignment.classId);
        final isOverdue =
            assignment.status != AssignmentStatus.completed &&
            assignment.dueDate.isBefore(DateTime.now());

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
            iconTheme: IconThemeData(color: AppColors.text),
            title: Text(
              assignment.title,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.text,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: cls.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      cls.title,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: assignment.status.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        assignment.status.label,
                        style: TextStyle(
                          color: assignment.status.color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isOverdue)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.redBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Overdue',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Due ${_formatDate(assignment.dueDate)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  assignment.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.attach_file,
                            size: 18,
                            color: AppColors.textFaint,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              assignment.attachments.isEmpty
                                  ? 'No attachments yet'
                                  : '${assignment.attachments.length} attachment(s)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textFaint,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _pickFiles(context),
                            child: const Text('Add File'),
                          ),
                        ],
                      ),
                      for (final att in assignment.attachments)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.insert_drive_file_outlined,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  att.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              Text(
                                _formatSize(att.size),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textFaint,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                color: AppColors.textFaint,
                                tooltip: 'Remove',
                                onPressed: () => AppData.removeAttachment(
                                  assignment.id,
                                  att,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: assignment.status == AssignmentStatus.completed
                      ? OutlinedButton(
                          onPressed: () {
                            AppData.setAssignmentStatus(
                              assignment.id,
                              AssignmentStatus.pending,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Submission undone'),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Undo Submission'),
                        )
                      : ElevatedButton(
                          onPressed: () {
                            AppData.setAssignmentStatus(
                              assignment.id,
                              AssignmentStatus.completed,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Marked as submitted'),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0D8043),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Submit / Mark Complete'),
                        ),
                ),
                if (assignment.status == AssignmentStatus.pending) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        AppData.setAssignmentStatus(
                          assignment.id,
                          AssignmentStatus.inProgress,
                        );
                      },
                      child: const Text('Mark as In Progress'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
