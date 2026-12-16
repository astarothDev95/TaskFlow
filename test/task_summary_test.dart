import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

import 'support/test_app.dart';

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService({this.onFetch, this.onCreate});

  Future<List<Map<String, dynamic>>> Function()? onFetch;
  Future<Map<String, dynamic>> Function(String title)? onCreate;

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() async =>
      onFetch != null ? onFetch!() : [];

  @override
  Future<Map<String, dynamic>> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    if (onCreate == null) {
      throw StateError('createTask was not expected in this test');
    }
    return onCreate!(title);
  }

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

Future<TaskListViewModel> loadViewModel(
  Future<List<Map<String, dynamic>>> Function() onFetch, {
  Future<Map<String, dynamic>> Function(String title)? onCreate,
}) async {
  final api = FakeTaskApiService(onFetch: onFetch, onCreate: onCreate);
  final viewModel = TaskListViewModel(TaskRepository(api));
  await viewModel.load();
  return viewModel;
}

Future<void> pumpApp(
  WidgetTester tester, {
  Future<List<Map<String, dynamic>>> Function()? onFetch,
  Future<Map<String, dynamic>> Function(String title)? onCreate,
}) async {
  final api = FakeTaskApiService(
    onFetch: onFetch ?? () async => sampleJson(),
    onCreate: onCreate,
  );
  await tester.pumpWidget(buildTestApp(api));
  await tester.pumpAndSettle();
}

void main() {
  group('TaskListViewModel summary values', () {
    test('initial pending count excludes completed API tasks', () async {
      final viewModel = await loadViewModel(() async => sampleJson());

      expect(viewModel.pendingCount, 2);
      expect(viewModel.completedToday, 0);
      expect(TaskListViewModel.dailyGoal, 5);
    });

    test('pre-completed API tasks do not count as completed today', () async {
      final viewModel = await loadViewModel(
        () async => [
          {'id': 1, 'title': 'Ya hecha', 'completed': true},
          {'id': 2, 'title': 'Otra hecha', 'completed': true},
        ],
      );

      expect(viewModel.pendingCount, 0);
      expect(viewModel.completedToday, 0);
    });

    test(
      'toggling completed raises completedToday and lowers pending',
      () async {
        final viewModel = await loadViewModel(() async => sampleJson());

        await viewModel.toggle(1);

        expect(viewModel.pendingCount, 1);
        expect(viewModel.completedToday, 1);
      },
    );

    test('un-marking reverses completion and never goes negative', () async {
      final viewModel = await loadViewModel(() async => sampleJson());

      await viewModel.toggle(1);
      await viewModel.toggle(1);
      expect(viewModel.pendingCount, 2);
      expect(viewModel.completedToday, 0);

      // Un-marking a task that was already completed by the API.
      await viewModel.toggle(2);
      expect(viewModel.pendingCount, 3);
      expect(viewModel.completedToday, 0);
    });

    test('creating a task adds a pending task', () async {
      final viewModel = await loadViewModel(
        () async => sampleJson(),
        onCreate: (title) async => {
          'id': 201,
          'userId': 1,
          'title': title,
          'completed': false,
        },
      );

      final ok = await viewModel.addTask('Nueva tarea');

      expect(ok, isTrue);
      expect(viewModel.pendingCount, 3);
      expect(viewModel.completedToday, 0);
    });
  });

  group('TaskSummaryPanel UI', () {
    testWidgets('shows initial pending, status and daily goal', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      expect(find.byIcon(Icons.pending_actions), findsOneWidget);
      expect(find.text('Tareas pendientes: 2'), findsOneWidget);
      expect(find.text('Aún tienes tareas por organizar.'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
      expect(
        find.text('¡Excelente! No tienes tareas pendientes.'),
        findsNothing,
      );
    });

    testWidgets('marking completed updates pending and completed today', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(TaskCard).first,
          matching: find.byType(IconButton),
        ),
      );
      await tester.pump();

      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
      expect(find.text('Completadas hoy: 1 de 5'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TaskCard).first,
          matching: find.byType(IconButton),
        ),
      );
      await tester.pump();

      expect(find.text('Tareas pendientes: 2'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    });

    testWidgets('zero pending shows the congratulation message', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        onFetch: () async => [
          {'id': 1, 'title': 'Hacer la compra', 'completed': true},
        ],
      );

      expect(find.text('Tareas pendientes: 0'), findsOneWidget);
      expect(
        find.text('¡Excelente! No tienes tareas pendientes.'),
        findsOneWidget,
      );
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    });

    testWidgets('creating a task raises pending count', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        onCreate: (title) async => {
          'id': 201,
          'userId': 1,
          'title': title,
          'completed': false,
        },
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título'),
        'Nueva tarea',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Tareas pendientes: 3'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    });
  });
}
