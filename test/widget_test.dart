import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  testWidgets('shows loaded tasks from the API', (WidgetTester tester) async {
    final api = FakeTaskApiService(() async => sampleJson());

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
    expect(find.text('Preparar la entrega'), findsOneWidget);
    expect(find.text('Hacer la compra'), findsOneWidget);
    expect(find.byType(TaskCard), findsNWidgets(3));
  });

  testWidgets('shows one TaskCard per task in the API list', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(() async => sampleJson());
    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    final cards = tester.widgetList<TaskCard>(find.byType(TaskCard));
    expect(cards.map((card) => card.task.id).toList(), [1, 2, 3]);
    expect(find.text('Media'), findsNWidgets(3));
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
  });

  testWidgets('shows empty message when API returns no tasks', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(() async => []);

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    expect(find.text('No hay tareas'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);
    expect(find.text('Reintentar'), findsNothing);
    expect(find.text('Actualizar'), findsOneWidget);
  });

  testWidgets('shows error message and retry button on failure', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(() async => throw Exception('network down'));

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar las tareas'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Actualizar'), findsNothing);
  });

  testWidgets('tapping Reintentar reloads tasks after an error', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final api = FakeTaskApiService(() async {
      if (shouldFail) {
        throw Exception('network down');
      }
      return sampleJson();
    });

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    expect(find.text('Reintentar'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Estudiar Flutter'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('tapping a checkbox toggles completed state', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(() async => sampleJson());

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();

    final firstCard = find.byType(TaskCard).first;
    final toggle = find.descendant(
      of: firstCard,
      matching: find.byType(IconButton),
    );
    expect(
      find.descendant(
        of: firstCard,
        matching: find.byIcon(Icons.radio_button_unchecked),
      ),
      findsOneWidget,
    );

    await tester.tap(toggle);
    await tester.pump();

    expect(
      find.descendant(of: firstCard, matching: find.byIcon(Icons.check_circle)),
      findsOneWidget,
    );
    expect(find.text('Detalle de tarea'), findsNothing);
  });

  testWidgets('shows a loading indicator while the request is pending', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Map<String, dynamic>>>();
    final api = FakeTaskApiService(() => completer.future);

    await tester.pumpWidget(buildTestApp(api));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);

    completer.complete(sampleJson());
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(TaskCard), findsNWidgets(3));
  });

  testWidgets('app bar refresh button reloads tasks from the API', (
    WidgetTester tester,
  ) async {
    var calls = 0;
    final api = FakeTaskApiService(() async {
      calls++;
      if (calls == 1) {
        return sampleJson();
      }
      return [
        {'id': 9, 'userId': 1, 'title': 'Tarea recargada', 'completed': false},
      ];
    });

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Estudiar Flutter'), findsOneWidget);

    await tester.tap(find.byTooltip('Actualizar tareas'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Tarea recargada'), findsOneWidget);
    expect(find.text('Estudiar Flutter'), findsNothing);
  });

  testWidgets('refresh button is disabled while loading', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Map<String, dynamic>>>();
    final api = FakeTaskApiService(() => completer.future);

    await tester.pumpWidget(buildTestApp(api));
    await tester.pump();

    final refreshButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.refresh),
    );
    expect(refreshButton.onPressed, isNull);

    completer.complete(sampleJson());
    await tester.pumpAndSettle();

    final enabledButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.refresh),
    );
    expect(enabledButton.onPressed, isNotNull);
  });

  testWidgets('pull to refresh reloads tasks from the API', (
    WidgetTester tester,
  ) async {
    var calls = 0;
    final api = FakeTaskApiService(() async {
      calls++;
      if (calls == 1) {
        return sampleJson();
      }
      return [
        {'id': 9, 'userId': 1, 'title': 'Tarea recargada', 'completed': false},
      ];
    });

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.byType(RefreshIndicator), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Tarea recargada'), findsOneWidget);
  });

  testWidgets('empty state Actualizar button reloads tasks', (
    WidgetTester tester,
  ) async {
    var calls = 0;
    final api = FakeTaskApiService(() async {
      calls++;
      if (calls == 1) {
        return [];
      }
      return sampleJson();
    });

    await tester.pumpWidget(buildTestApp(api));
    await tester.pumpAndSettle();
    expect(find.text('No hay tareas'), findsOneWidget);

    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Estudiar Flutter'), findsOneWidget);
    expect(find.text('No hay tareas'), findsNothing);
  });
}
