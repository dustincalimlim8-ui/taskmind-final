import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'attachments.dart';
import 'auth_service.dart';
import 'classroom_dialogs.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

class AssignmentPage extends StatefulWidget {
  final String classId;
  final String workId;
  const AssignmentPage({
    super.key,
    required this.classId,
    required this.workId,
  });
  @override
  State<AssignmentPage> createState() => _AssignmentPageState();
}

class _AssignmentPageState extends State<AssignmentPage> {
  late final Stream<ClassWork?> _work = Classroom.work(widget.workId);
  late final Stream<ClassRoom?> _cls = Classroom.classStream(widget.classId);
  Stream<Submission?>? _mine;

  bool get _isInstructor => AuthService.currentUser?.isInstructor ?? false;

  @override
  void initState() {
    super.initState();
    if (!_isInstructor) _mine = Classroom.mySubmission(widget.workId);
  }

  Widget _shell(Widget body, {List<Widget>? actions}) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      title: const Text('Assignment'),
      actions: actions,
    ),
    body: body,
  );

  Future<void> _delete(ClassWork w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete assignment?'),
        content: const Text(
          'This removes the assignment for all students. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await Classroom.deleteWork(w.id);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ClassWork?>(
      stream: _work,
      builder: (context, ws) {
        if (ws.hasError) {
          return _shell(
            const Center(child: Text('Could not load this assignment.')),
          );
        }
        if (!ws.hasData) {
          return _shell(
            ws.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const Center(child: Text('This assignment was removed.')),
          );
        }
        final work = ws.data!;

        return StreamBuilder<ClassRoom?>(
          stream: _cls,
          builder: (context, cs) {
            final cls = cs.data;
            return _shell(
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _Header(work: work),
                      const SizedBox(height: 16),
                      if (_isInstructor)
                        (cls == null
                            ? const Center(child: CircularProgressIndicator())
                            : _InstructorPanel(cls: cls, work: work))
                      else
                        StreamBuilder<Submission?>(
                          stream: _mine,
                          builder: (context, ss) => MinuteTicker(
                            builder: (context, now) => _SubmitForm(
                              key: ValueKey('${work.id}_${ss.data?.id}'),
                              work: work,
                              existing: ss.data,
                              now: now,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: _isInstructor
                  ? [
                      IconButton(
                        tooltip: 'Edit assignment',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => showCreateWorkDialog(
                          context,
                          widget.classId,
                          existing: work,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete assignment',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(work),
                      ),
                    ]
                  : null,
            );
          },
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final ClassWork work;
  const _Header({required this.work});

  @override
  Widget build(BuildContext context) {
    final due = work.dueDate;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            work.title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${work.points} points  â€¢  ${due == null ? 'No due date' : 'Due ${Ph.dateTime(due)} (PH time)'}',
            style: TextStyle(color: AppColors.textMuted),
          ),
          if (due != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                work.lockAfterDue
                    ? 'Submissions close at the deadline.'
                    : 'Late submissions are allowed (marked Late).',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          Divider(height: 28, color: AppColors.border),
          Text(
            work.instructions.isEmpty ? 'No instructions.' : work.instructions,
            style: TextStyle(color: AppColors.text),
          ),
          if (work.attachments.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Attachments',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            AttachmentList(attachments: work.attachments),
          ],
          if (work.links.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...work.links.map(
              (l) => InkWell(
                onTap: () => openLink(context, l),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.link, size: 18, color: Colors.blue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Instructor: who submitted â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _InstructorPanel extends StatefulWidget {
  final ClassRoom cls;
  final ClassWork work;
  const _InstructorPanel({required this.cls, required this.work});
  @override
  State<_InstructorPanel> createState() => _InstructorPanelState();
}

class _InstructorPanelState extends State<_InstructorPanel> {
  late final Stream<List<Submission>> _subs = Classroom.submissionsFor(
    widget.cls.id,
    widget.work.id,
  );
  Future<Map<String, String>>? _names;
  String _namesKey = '';

  Future<Map<String, String>> _namesFor(List<String> ids) {
    final k = ids.join(',');
    if (_names == null || k != _namesKey) {
      _namesKey = k;
      _names = Classroom.names(ids);
    }
    return _names!;
  }

  @override
  Widget build(BuildContext context) {
    final cls = widget.cls;
    final work = widget.work;

    return StreamBuilder<List<Submission>>(
      stream: _subs,
      builder: (context, ss) {
        if (ss.hasError) {
          return const Center(child: Text('Could not load submissions.'));
        }
        if (!ss.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final subs = {for (final s in ss.data!) s.studentId: s};

        return FutureBuilder<Map<String, String>>(
          future: _namesFor(cls.studentIds),
          builder: (context, ns) {
            final names = ns.data ?? <String, String>{};
            return MinuteTicker(
              builder: (context, now) {
                final rows =
                    cls.studentIds.map((id) {
                      final s = subs[id];
                      return (id: id, sub: s, st: statusOf(work, s, now));
                    }).toList()..sort(
                      (a, b) =>
                          (names[a.id] ?? '').compareTo(names[b.id] ?? ''),
                    );

                final turned = rows.where((r) => r.sub != null).length;
                final missing = rows
                    .where((r) => r.st == WorkStatus.missing)
                    .length;
                final assigned = rows
                    .where((r) => r.st == WorkStatus.assigned)
                    .length;

                Widget stat(String label, int n, Color c) => Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: cardDecoration(),
                    child: Column(
                      children: [
                        Text(
                          '$n',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: c,
                          ),
                        ),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        stat('Turned in', turned, WorkStatus.turnedIn.color),
                        const SizedBox(width: 10),
                        stat('Assigned', assigned, WorkStatus.assigned.color),
                        const SizedBox(width: 10),
                        stat('Missing', missing, WorkStatus.missing.color),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Student work',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (rows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No students enrolled yet. Class code: ${cls.joinCode}',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    ...rows.map((r) {
                      final name =
                          names[r.id] ?? r.sub?.studentName ?? 'Student';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: cardDecoration(),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.subtle,
                            child: Text(
                              initialsOf(name),
                              style: TextStyle(color: AppColors.text),
                            ),
                          ),
                          title: Text(name),
                          subtitle: Text(
                            (r.sub?.submittedAt != null
                                    ? 'Submitted ${Ph.dateTime(r.sub!.submittedAt!)}'
                                    : (r.sub != null
                                          ? 'Submitted'
                                          : 'Not submitted')) +
                                ((r.sub?.attachments.length ?? 0) > 0
                                    ? '  â€¢  ${r.sub!.attachments.length} file(s)'
                                    : ''),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (r.sub?.grade != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Text(
                                    '${fmtScore(r.sub!.grade!)}/${work.points}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              StatusChip(r.st),
                            ],
                          ),
                          onTap: r.sub == null
                              ? null
                              : () => showGradeDialog(
                                  context,
                                  work: work,
                                  sub: r.sub!,
                                ),
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€ Student: submit work â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _SubmitForm extends StatefulWidget {
  final ClassWork work;
  final Submission? existing;
  final DateTime now;
  const _SubmitForm({
    super.key,
    required this.work,
    required this.existing,
    required this.now,
  });
  @override
  State<_SubmitForm> createState() => _SubmitFormState();
}

class _SubmitFormState extends State<_SubmitForm> {
  final _links = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;
  bool _uploading = false;
  List<Attachment> _files = [];
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _links.text = e.links.join('\n');
      _note.text = e.note;
      _files = [...e.attachments];
    }
  }

  @override
  void dispose() {
    _links.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final links = _links.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (_uploading) {
      setState(() => _err = 'Please wait for your files to finish uploading.');
      return;
    }
    final hasInvalidLink = links.any((link) {
      final uri = Uri.tryParse(link);
      return uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          !uri.host.contains('.') ||
          RegExp(r'\s').hasMatch(link);
    });

    if (hasInvalidLink) {
      setState(() => _err = 'Please submit a valid link or file.');
      return;
    }

    if (links.isEmpty && _files.isEmpty) {
      setState(() => _err = 'Please submit a valid link or file.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    // Google Drive references are validated separately from legacy files.
    final hasInvalidDriveFile = _files.any(
      (file) =>
          file.isDrive &&
          ((file.driveFileId ?? '').isEmpty || (file.driveUrl ?? '').isEmpty),
    );

    // Preserve existing mobile/Firestore restrictions.
    final hasInvalidLegacyFile = _files.any(
      (file) =>
          !file.isDrive &&
          (!const [
                'image/jpeg',
                'image/png',
                'application/pdf',
              ].contains(file.contentType) ||
              file.size <= 0 ||
              file.size > kMaxAttachmentBytes),
    );

    if (hasInvalidDriveFile || hasInvalidLegacyFile) {
      setState(() {
        _busy = false;
        _err =
            'One or more attached files are invalid. Please check your files.';
      });
      return;
    }

    final err = await Classroom.submit(
      work: widget.work,
      links: links,
      attachments: _files,
      note: _note.text.trim(),
      isResubmit: widget.existing != null,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _err = err);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Your work was turned in.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.work;
    final e = widget.existing;
    final now = widget.now;
    final st = statusOf(w, e, now);
    final open = isOpen(w, now);
    final graded = e?.grade != null;
    final readOnly = graded || (!open && e != null);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Your work',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              StatusChip(st),
            ],
          ),
          const SizedBox(height: 12),

          if (graded) ...[
            Text(
              'Grade: ${fmtScore(e!.grade!)} / ${w.points}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: WorkStatus.graded.color,
              ),
            ),
            if (e.feedback.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Feedback: ${e.feedback}',
                style: TextStyle(color: AppColors.text),
              ),
            ],
            const SizedBox(height: 12),
          ],

          if (!open && e == null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.redBorder),
              ),
              child: Text(
                'The deadline has passed and submissions are closed. This assignment is Missing.',
                style: TextStyle(color: AppColors.redText),
              ),
            )
          else if (readOnly) ...[
            if (e != null && e.submittedAt != null)
              Text(
                'Turned in ${Ph.dateTime(e.submittedAt!)}',
                style: TextStyle(color: AppColors.textMuted),
              ),
            const SizedBox(height: 8),
            ...?e?.links.map(
              (l) => InkWell(
                onTap: () => openLink(context, l),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.link, size: 18, color: Colors.blue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (e != null && e.attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              AttachmentList(attachments: e.attachments),
            ],
            if ((e?.note ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Note: ${e!.note}', style: TextStyle(color: AppColors.text)),
            ],
          ] else ...[
            if (w.dueDate != null && now.isAfter(w.dueDate!))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'The deadline has passed. You can still turn this in, but it will be marked Late.',
                  style: TextStyle(color: WorkStatus.late.color, fontSize: 13),
                ),
              ),
            AttachmentPicker(
              classId: w.classId,
              submissionOnly: true,
              initial: _files,
              onChanged: (l) => _files = l,
              onUploadingChanged: (v) => setState(() => _uploading = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _links,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Links (optional, one per line)',
                hintText: 'Google Drive / OneDrive / GitHub link',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'If you paste a Drive link, set it to Anyone with the link can view.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note to instructor (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_err != null) ...[
              const SizedBox(height: 10),
              Text(_err!, style: TextStyle(color: AppColors.redText)),
            ],
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: (_busy || _uploading) ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D8043),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  _busy
                      ? 'Submitting...'
                      : (e == null ? 'Turn in' : 'Resubmit'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
