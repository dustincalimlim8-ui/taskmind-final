import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'attachments.dart';
import 'classroom_service.dart';
import 'classroom_widgets.dart';
import 'ph_time.dart';

Widget _compactDialogTitle(IconData icon, String title, String subtitle) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.brandSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 23, color: AppColors.brand),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

AlertDialog _compactDialog({
  required Widget title,
  required Widget content,
  required List<Widget> actions,
  double width = 440,
}) {
  return AlertDialog(
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 8,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: AppColors.border),
    ),
    titlePadding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
    actionsPadding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
    actionsAlignment: MainAxisAlignment.end,
    title: SizedBox(width: width, child: title),
    content: SizedBox(width: width, child: content),
    actions: actions,
  );
}

List<String> _parseLinks(String raw) => raw
    .split(RegExp(r'[\n,]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();

Future<void> showCreateClassDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _CreateClass());

class _CreateClass extends StatefulWidget {
  const _CreateClass();
  @override
  State<_CreateClass> createState() => _CreateClassState();
}

class _CreateClassState extends State<_CreateClass> {
  final _name = TextEditingController();
  final _section = TextEditingController();
  final _room = TextEditingController();
  int _color = Classroom.palette[2];
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _name.dispose();
    _section.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _err = 'Class name is required.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = await Classroom.createClass(
      name: name,
      section: _section.text.trim(),
      room: _room.text.trim(),
      colorValue: _color,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _compactDialog(
      width: 400,
      title: _compactDialogTitle(
        Icons.school_outlined,
        'Create classroom',
        'Set up your teaching space.',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Class name *',
                isDense: true,
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, bc) {
                final section = TextField(
                  controller: _section,
                  decoration: const InputDecoration(
                    labelText: 'Section',
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.next,
                );

                final room = TextField(
                  controller: _room,
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _busy ? null : _save(),
                );

                if (bc.maxWidth < 300) {
                  return Column(
                    children: [section, const SizedBox(height: 10), room],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: section),
                    const SizedBox(width: 10),
                    Expanded(child: room),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Classroom color',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: Classroom.palette.map((c) {
                final selected = c == _color;
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(c),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            if (_err != null) ...[
              const SizedBox(height: 10),
              Text(_err!, style: TextStyle(color: AppColors.redText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Creating...' : 'Create class'),
        ),
      ],
    );
  }
}

Future<void> showJoinClassDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _JoinClass());

class _JoinClass extends StatefulWidget {
  const _JoinClass();
  @override
  State<_JoinClass> createState() => _JoinClassState();
}

class _JoinClassState extends State<_JoinClass> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = await Classroom.joinClass(_code.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _compactDialog(
      width: 360,
      title: _compactDialogTitle(
        Icons.login_outlined,
        'Join classroom',
        'Enter the code from your instructor.',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Class code'),
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (_) => _busy ? null : _join(),
          ),
          if (_err != null) ...[
            const SizedBox(height: 10),
            Text(_err!, style: TextStyle(color: AppColors.redText)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _join,
          child: Text(_busy ? 'Joining...' : 'Join'),
        ),
      ],
    );
  }
}

Future<void> showCreateWorkDialog(
  BuildContext context,
  String classId, {
  ClassWork? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => _CreateWork(classId: classId, existing: existing),
);

class _CreateWork extends StatefulWidget {
  final String classId;
  final ClassWork? existing;
  const _CreateWork({required this.classId, this.existing});
  @override
  State<_CreateWork> createState() => _CreateWorkState();
}

class _CreateWorkState extends State<_CreateWork> {
  final _title = TextEditingController();
  final _instructions = TextEditingController();
  final _points = TextEditingController(text: '100');
  final _links = TextEditingController();
  DateTime? _date;
  TimeOfDay? _time;
  bool _lock = false;
  bool _busy = false;
  bool _uploading = false;
  List<Attachment> _files = [];
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _instructions.text = e.instructions;
      _points.text = e.points.toString();
      _links.text = e.links.join('\n');
      _files = [...e.attachments];
      _lock = e.lockAfterDue;
      if (e.dueDate != null) {
        final p = Ph.toPh(e.dueDate!);
        _date = DateTime(p.year, p.month, p.day);
        _time = TimeOfDay(hour: p.hour, minute: p.minute);
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _points.dispose();
    _links.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _time ??= const TimeOfDay(hour: 23, minute: 59);
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 23, minute: 59),
    );
    if (picked != null) {
      setState(() {
        _time = picked;
        _date ??= DateTime.now();
      });
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _err = 'Title is required.');
      return;
    }
    if (_uploading) {
      setState(() => _err = 'Please wait for your files to finish uploading.');
      return;
    }
    final pts = int.tryParse(_points.text.trim()) ?? 100;
    DateTime? due;
    if (_date != null) {
      final t = _time ?? const TimeOfDay(hour: 23, minute: 59);
      due = Ph.fromPh(_date!.year, _date!.month, _date!.day, t.hour, t.minute);
    }
    final links = _parseLinks(_links.text);

    setState(() {
      _busy = true;
      _err = null;
    });

    final e = widget.existing;
    final err = e == null
        ? await Classroom.createWork(
            classId: widget.classId,
            title: title,
            instructions: _instructions.text.trim(),
            points: pts,
            dueDate: due,
            lockAfterDue: _lock,
            links: links,
            attachments: _files,
          )
        : await Classroom.updateWork(
            e.id,
            title: title,
            instructions: _instructions.text.trim(),
            points: pts,
            dueDate: due,
            lockAfterDue: _lock,
            links: links,
            attachments: _files,
          );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dueLabel = _date == null
        ? 'No due date'
        : '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}'
              '${_time == null ? '' : ' ${_time!.format(context)}'}';

    return _compactDialog(
      width: 480,
      title: _compactDialogTitle(
        Icons.assignment_outlined,
        widget.existing == null ? 'Create assignment' : 'Edit assignment',
        'Manage activity details and submission settings.',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Title *',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _instructions,
              decoration: const InputDecoration(
                labelText: 'Instructions',
                isDense: true,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _points,
              decoration: const InputDecoration(
                labelText: 'Points',
                isDense: true,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Due date (PH Time)'),
              subtitle: Text(dueLabel),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Choose due date',
                    icon: const Icon(Icons.calendar_today, size: 20),
                    onPressed: _pickDate,
                  ),
                  IconButton(
                    tooltip: 'Choose due time',
                    icon: const Icon(Icons.access_time, size: 20),
                    onPressed: _pickTime,
                  ),
                  if (_date != null)
                    IconButton(
                      tooltip: 'Remove deadline',
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () => setState(() {
                        _date = null;
                        _time = null;
                        _lock = false;
                      }),
                    ),
                ],
              ),
            ),
            if (_date != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Lock after deadline'),
                value: _lock,
                onChanged: (v) => setState(() => _lock = v),
              ),
            const SizedBox(height: 10),
            AttachmentPicker(
              classId: widget.classId,
              initial: _files,
              onChanged: (l) => _files = l,
              onUploadingChanged: (v) => setState(() => _uploading = v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _links,
              decoration: const InputDecoration(
                labelText: 'Links (one per line)',
              ),
              maxLines: 2,
            ),
            if (_err != null) ...[
              const SizedBox(height: 10),
              Text(_err!, style: TextStyle(color: AppColors.redText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (_busy || _uploading) ? null : _save,
          child: Text(
            _busy ? 'Saving...' : (widget.existing == null ? 'Assign' : 'Save'),
          ),
        ),
      ],
    );
  }
}

Future<void> showGradeDialog(
  BuildContext context, {
  required ClassWork work,
  required Submission sub,
}) => showDialog<void>(
  context: context,
  builder: (_) => _GradeSub(work: work, sub: sub),
);

class _GradeSub extends StatefulWidget {
  final ClassWork work;
  final Submission sub;
  const _GradeSub({required this.work, required this.sub});
  @override
  State<_GradeSub> createState() => _GradeSubState();
}

class _GradeSubState extends State<_GradeSub> {
  late final TextEditingController _grade;
  late final TextEditingController _feedback;
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _grade = TextEditingController(
      text: widget.sub.grade == null ? '' : widget.sub.grade.toString(),
    );
    _feedback = TextEditingController(text: widget.sub.feedback);
  }

  @override
  void dispose() {
    _grade.dispose();
    _feedback.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _grade.text.trim();
    double? g;
    if (raw.isNotEmpty) {
      g = double.tryParse(raw);
      if (g == null) {
        setState(() => _err = 'Enter a valid grade.');
        return;
      }
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = await Classroom.grade(
      sub: widget.sub,
      grade: g,
      feedback: _feedback.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sub = widget.sub;
    final hasWork =
        sub.attachments.isNotEmpty ||
        sub.links.isNotEmpty ||
        sub.note.isNotEmpty;
    return _compactDialog(
      width: 440,
      title: _compactDialogTitle(
        Icons.grading_outlined,
        'Grade submission',
        sub.studentName,
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sub.submittedAt != null)
                Text(
                  'Turned in ${Ph.dateTime(sub.submittedAt!)}',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              if (sub.attachments.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Student files',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                AttachmentList(attachments: sub.attachments),
              ],
              if (sub.links.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Links',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                ...sub.links.map(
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
              if (sub.note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Note: ${sub.note}',
                  style: TextStyle(color: AppColors.text),
                ),
              ],
              if (hasWork) const Divider(height: 16),
              TextField(
                controller: _grade,
                decoration: InputDecoration(
                  labelText: 'Grade (out of ${widget.work.points})',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _feedback,
                decoration: const InputDecoration(labelText: 'Feedback'),
                maxLines: 3,
              ),
              if (_err != null) ...[
                const SizedBox(height: 10),
                Text(_err!, style: TextStyle(color: AppColors.redText)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
