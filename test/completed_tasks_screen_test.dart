import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewardbrick_app/screens/completed_tasks_screen.dart';

void main() {
  testWidgets('completed tasks are shown as scrollable rows', (tester) async {
    final tasks = List.generate(
      20,
      (index) => {
        'task_title': 'Finished task $index',
        'source_type': index.isEven ? 'daily_task' : 'offerwall',
        'reward_coins': (index + 1) * 100,
        'completed_at': DateTime(2026, 12, 1).toIso8601String(),
      },
    );

    await tester.pumpWidget(
      MaterialApp(home: CompletedTasksScreen(tasks: tasks)),
    );
    await tester.pumpAndSettle();

    expect(find.text('20 tasks completed'), findsOneWidget);
    expect(find.text('Finished task 0'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Finished task 19'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Finished task 19'), findsOneWidget);
    expect(find.text('+2000 coins'), findsOneWidget);
  });
}
