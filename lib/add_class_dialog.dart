import 'package:flutter/material.dart';

import 'app_data.dart';

const List<Color> _kClassColors = [
  Color(0xFF1E8E3E), // green
  Color(0xFF1A73E8), // blue
  Color(0xFF7B1FA2), // purple
  Color(0xFFE65100), // orange
  Color(0xFFD93025), // red
  Color(0xFF0F9D8E), // teal
];

/// Opens the "Join a Class" dialog. The student only types the subject
/// they want to join; color, section and schedule are filled in automatically.
Future<void> showJoinClassDialog(BuildContext context) {
  final subjectController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final messenger = ScaffoldMessenger.of(context);

  return showDialog(
    context: context,
    builder: (dialogContext) {
      void submit() {
        if (!(formKey.currentState?.validate() ?? false)) return;
        final subject = subjectController.text.trim();
        AppData.addClass(
          title: subject,
          code: 'TBA',
          schedule: 'TBA',
          color: _kClassColors[AppData.classes.length % _kClassColors.length],
        );
        Navigator.of(dialogContext).pop();
        messenger.showSnackBar(SnackBar(content: Text('You joined $subject')));
      }

      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Join a Class',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 360,
            child: TextFormField(
              controller: subjectController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => submit(),
              decoration: const InputDecoration(
                labelText: 'Subject',
                hintText: 'e.g. Data Structures and Algorithms',
              ),
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return 'Type the subject you want to join';
                final alreadyJoined = AppData.classes.any(
                  (c) => c.title.toLowerCase() == value.toLowerCase(),
                );
                if (alreadyJoined) return 'You already joined this class';
                return null;
              },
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
              backgroundColor: const Color(0xFF0D8043),
              foregroundColor: Colors.white,
            ),
            onPressed: submit,
            child: const Text('Join'),
          ),
        ],
      );
    },
  );
}
