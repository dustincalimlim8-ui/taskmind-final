import 'package:flutter/material.dart';

import 'classroom_shell.dart';

/// Kept so main.dart and auth_screen.dart keep working unchanged.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) => const ClassroomShell();
}
