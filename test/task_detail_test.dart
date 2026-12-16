import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';

import 'support/test_app.dart';

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService(this.onFetch);

  Future<List<Map<String, dynamic>>> Function() onFetch;

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() => onFetch();

  @override
  Future<void> updateTask(Task task) async {}

  @override
  Future<void> deleteTask(int id) async {}
}

List<Map<String, dynamic>> sampleJson() => [
  {'id': 1, 'userId': 1, 'title': 'Estudiar Flutter', 'completed': false},
  {'id': 2, 'userId': 1, 'title': 'Preparar la entrega', 'completed': true},
  {'id': 3, 'userId': 1, 'title': 'Hacer la compra', 'completed': false},
];

Future<void> pumpApp(WidgetTester tester) async {
  final api = FakeTaskApiService(() async => sampleJson());
  await tester.pumpWidget(buildTestApp(api));
  await tester.pumpAndSettle();
}

Future<void> openTask(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tapping a task opens its detail screen', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await openTask(tester, 'Estudiar Flutter');

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
    expect(find.text('Estado: pendiente'), findsOneWidget);
  });

  testWidgets('Volver al listado returns to the task list', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await openTask(tester, 'Estudiar Flutter');

    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsNothing);
    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
  });

  testWidgets('system back returns to the task list', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await openTask(tester, 'Estudiar Flutter');

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsNothing);
    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
  });

  testWidgets('detail shows completed state for a completed task', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await openTask(tester, 'Preparar la entrega');

    expect(find.text('Estado: completada'), findsOneWidget);
    expect(find.text('Marcar como pendiente'), findsOneWidget);
  });

  testWidgets('toggling from detail updates its state and the list', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await openTask(tester, 'Estudiar Flutter');

    expect(find.text('Estado: pendiente'), findsOneWidget);
    await tester.tap(find.text('Marcar como completada'));
    await tester.pumpAndSettle();
    expect(find.text('Estado: completada'), findsOneWidget);
    expect(find.text('Marcar como pendiente'), findsOneWidget);

    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();
    final card = tester.widget<TaskCard>(find.byKey(const ValueKey(1)));
    expect(card.task.completed, isTrue);
  });

  testWidgets('detail shows priority and description when provided', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(
      () async => [
        {
          'id': 1,
          'userId': 1,
          'title': 'Estudiar Flutter',
          'completed': false,
          'priority': 'Alta',
          'description': 'Repasar widgets',
        },
      ],
    );
    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    await openTask(tester, 'Estudiar Flutter');

    expect(find.text('Prioridad: Alta'), findsOneWidget);
    expect(find.text('Repasar widgets'), findsOneWidget);
  });

  testWidgets('detail shows the task user id', (WidgetTester tester) async {
    final api = FakeTaskApiService(
      () async => [
        {'id': 1, 'userId': 3, 'title': 'Estudiar Flutter', 'completed': false},
      ],
    );
    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    await openTask(tester, 'Estudiar Flutter');

    expect(find.text('Usuario: 3'), findsOneWidget);
  });

  testWidgets('detail shows default priority and hides empty description', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await openTask(tester, 'Estudiar Flutter');

    expect(find.text('Prioridad: Media'), findsOneWidget);
    expect(find.text(''), findsNothing);
  });

  testWidgets('unknown id shows Tarea no encontrada with a way back', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/task/999');
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(find.text('Tarea no encontrada'), findsOneWidget);

    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
  });

  testWidgets('non-numeric id shows Tarea no encontrada with a way back', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/task/abc');
    await tester.pumpAndSettle();

    expect(find.text('Detalle de tarea'), findsOneWidget);
    expect(find.text('Tarea no encontrada'), findsOneWidget);

    await tester.tap(find.text('Volver al listado'));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
  });
}
