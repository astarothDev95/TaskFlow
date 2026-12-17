import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('TaskCard', () {
    testWidgets('shows title and the priority · description subtitle', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const TaskCard(
            task: Task(
              id: 1,
              title: 'Estudiar Flutter',
              description: 'Repasar widgets',
              priority: 'Alta',
            ),
          ),
        ),
      );

      expect(find.text('Estudiar Flutter'), findsOneWidget);
      expect(find.text('Alta · Repasar widgets'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('shows only the priority when description is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const TaskCard(
            task: Task(id: 1, title: 'Estudiar Flutter', priority: 'Baja'),
          ),
        ),
      );

      expect(find.text('Baja'), findsOneWidget);
      expect(find.textContaining('·'), findsNothing);
    });

    testWidgets('pending task shows the unchecked icon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(const TaskCard(task: Task(id: 1, title: 'Estudiar Flutter'))),
      );

      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });

    testWidgets('completed task shows the green check icon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const TaskCard(
            task: Task(id: 1, title: 'Estudiar Flutter', completed: true),
          ),
        ),
      );

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);
      final icon = tester.widget<Icon>(find.byIcon(Icons.check_circle));
      expect(icon.color, Colors.green);
    });

    testWidgets('tapping the leading icon calls onToggle, not onTap', (
      WidgetTester tester,
    ) async {
      var toggles = 0;
      var taps = 0;
      await tester.pumpWidget(
        wrap(
          TaskCard(
            task: const Task(id: 1, title: 'Estudiar Flutter'),
            onTap: () => taps++,
            onToggle: () => toggles++,
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.radio_button_unchecked));
      await tester.pump();

      expect(toggles, 1);
      expect(taps, 0);
    });

    testWidgets('tapping the row calls onTap, not onToggle', (
      WidgetTester tester,
    ) async {
      var toggles = 0;
      var taps = 0;
      await tester.pumpWidget(
        wrap(
          TaskCard(
            task: const Task(id: 1, title: 'Estudiar Flutter'),
            onTap: () => taps++,
            onToggle: () => toggles++,
          ),
        ),
      );

      await tester.tap(find.text('Estudiar Flutter'));
      await tester.pump();

      expect(taps, 1);
      expect(toggles, 0);
    });

    testWidgets('toggle icon exposes a tooltip label and a 48dp target', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          TaskCard(
            task: const Task(id: 1, title: 'Estudiar Flutter'),
            onToggle: () {},
          ),
        ),
      );

      final toggle = find.byTooltip('Marcar como completada');
      expect(toggle, findsOneWidget);
      final size = tester.getSize(toggle);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('completed task toggle tooltip asks to mark it pending', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          TaskCard(
            task: const Task(id: 1, title: 'Estudiar Flutter', completed: true),
            onToggle: () {},
          ),
        ),
      );

      expect(find.byTooltip('Marcar como pendiente'), findsOneWidget);
    });
  });
}
