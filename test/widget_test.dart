import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/main.dart';

void main() {
  testWidgets('shows TaskFlow title and sample tasks', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskFlowApp());
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);

    final tasks = await TaskRepository().getTasks();
    expect(tasks, isNotEmpty);
    for (final task in tasks) {
      expect(find.text(task.title), findsOneWidget);
    }
    expect(find.byType(Checkbox), findsNWidgets(tasks.length));
  });

  testWidgets('tapping a checkbox toggles completed state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskFlowApp());
    await tester.pumpAndSettle();

    final firstCheckbox = find.byType(Checkbox).first;
    expect(tester.widget<Checkbox>(firstCheckbox).value, isFalse);

    await tester.tap(firstCheckbox);
    await tester.pump();

    expect(tester.widget<Checkbox>(firstCheckbox).value, isTrue);
  });
}
