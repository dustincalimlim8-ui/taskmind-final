import 'package:flutter_test/flutter_test.dart';
import 'package:taskmind/main.dart';

void main() {
  testWidgets('TaskMind App loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskMindApp());
    expect(find.text('TaskMind - Student Dashboard'), findsOneWidget);
  });
}