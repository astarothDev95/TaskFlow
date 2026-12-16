import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';
import 'package:taskflow/main.dart';

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService(this.onFetch);

  Future<List<Map<String, dynamic>>> Function() onFetch;

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() => onFetch();
}

List<Map<String, dynamic>> sampleJson() => [
  {'id': 1, 'userId': 1, 'title': 'Estudiar Flutter', 'completed': false},
  {'id': 2, 'userId': 1, 'title': 'Preparar la entrega', 'completed': true},
  {'id': 3, 'userId': 1, 'title': 'Hacer la compra', 'completed': false},
];

void main() {
  testWidgets('shows loaded tasks from the API', (WidgetTester tester) async {
    final api = FakeTaskApiService(() async => sampleJson());
    final repository = TaskRepository(api);

    await tester.pumpWidget(TaskFlowApp(repository: repository));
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
    await tester.pumpWidget(TaskFlowApp(repository: TaskRepository(api)));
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
    final repository = TaskRepository(api);

    await tester.pumpWidget(TaskFlowApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('No hay tareas'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);
  });

  testWidgets('shows error message and retry button on failure', (
    WidgetTester tester,
  ) async {
    final api = FakeTaskApiService(() async => throw Exception('network down'));
    final repository = TaskRepository(api);

    await tester.pumpWidget(TaskFlowApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar las tareas'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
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
    final repository = TaskRepository(api);

    await tester.pumpWidget(TaskFlowApp(repository: repository));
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
    final repository = TaskRepository(api);

    await tester.pumpWidget(TaskFlowApp(repository: repository));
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
}
