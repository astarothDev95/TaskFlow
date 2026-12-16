import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';
import 'package:taskflow/main.dart';

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService({this.onFetch, this.onCreate});

  Future<List<Map<String, dynamic>>> Function()? onFetch;
  Future<Map<String, dynamic>> Function(String title)? onCreate;
  int createCalls = 0;
  final List<String> createdTitles = [];

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() async =>
      onFetch != null ? onFetch!() : [];

  @override
  Future<Map<String, dynamic>> createTask(String title) async {
    createCalls++;
    createdTitles.add(title);
    if (onCreate == null) {
      throw StateError('createTask was not expected in this test');
    }
    return onCreate!(title);
  }
}

List<Map<String, dynamic>> sampleJson() => [
  {'id': 1, 'userId': 1, 'title': 'Estudiar Flutter', 'completed': false},
  {'id': 2, 'userId': 1, 'title': 'Preparar la entrega', 'completed': true},
  {'id': 3, 'userId': 1, 'title': 'Hacer la compra', 'completed': false},
];

Map<String, dynamic> createdJson([String title = 'Nueva tarea']) => {
  'id': 201,
  'userId': 1,
  'title': title,
  'completed': false,
};

Future<void> openCreateForm(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
}

Future<void> submitTitle(WidgetTester tester, String title) async {
  await tester.enterText(find.byType(TextFormField), title);
  await tester.tap(find.text('Guardar'));
  await tester.pumpAndSettle();
}

void main() {
  group('TaskListViewModel.addTask', () {
    test('assigns a unique local id and inserts at the top', () async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (title) async => createdJson(title),
      );
      final viewModel = TaskListViewModel(TaskRepository(api));
      await viewModel.load();

      final ok = await viewModel.addTask('Nueva tarea');

      expect(ok, isTrue);
      expect(api.createCalls, 1);
      expect(api.createdTitles, ['Nueva tarea']);
      expect(viewModel.tasks.first.title, 'Nueva tarea');
      expect(viewModel.tasks.first.completed, isFalse);
      expect(viewModel.tasks.first.id, 4);
      expect(viewModel.tasks.map((t) => t.id).toSet().length, 4);
      expect(viewModel.status, TaskListStatus.loaded);
    });

    test('moves state from empty to loaded', () async {
      final api = FakeTaskApiService(
        onFetch: () async => [],
        onCreate: (title) async => createdJson(title),
      );
      final viewModel = TaskListViewModel(TaskRepository(api));
      await viewModel.load();
      expect(viewModel.status, TaskListStatus.empty);

      final ok = await viewModel.addTask('Primera tarea');

      expect(ok, isTrue);
      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.tasks.single.title, 'Primera tarea');
      expect(viewModel.tasks.single.id, 1);
    });

    test('exposes isSaving while the request is in flight', () async {
      final completer = Completer<Map<String, dynamic>>();
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (_) => completer.future,
      );
      final viewModel = TaskListViewModel(TaskRepository(api));
      await viewModel.load();
      expect(viewModel.isSaving, isFalse);

      final future = viewModel.addTask('Nueva tarea');
      expect(viewModel.isSaving, isTrue);

      completer.complete(createdJson());
      await future;
      expect(viewModel.isSaving, isFalse);
    });

    test('keeps list and status on failure and sets error message', () async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (_) async => throw Exception('network down'),
      );
      final viewModel = TaskListViewModel(TaskRepository(api));
      await viewModel.load();
      final before = List.of(viewModel.tasks);

      final ok = await viewModel.addTask('Nueva tarea');

      expect(ok, isFalse);
      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.tasks, before);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.errorMessage, 'No se pudo crear la tarea');
    });
  });

  group('Create task UI', () {
    testWidgets('shows Spanish validation messages and makes no API call', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(onFetch: () async => sampleJson());
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();

      await openCreateForm(tester);

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('El título es obligatorio'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'ab');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Mínimo 3 caracteres'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'a' * 81);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Máximo 80 caracteres'), findsOneWidget);

      expect(api.createCalls, 0);
      expect(find.byType(TextFormField), findsOneWidget);
    });

    testWidgets('trims input before saving', (WidgetTester tester) async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (title) async => createdJson(title),
      );
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();

      await openCreateForm(tester);
      await submitTitle(tester, '  Nueva tarea  ');

      expect(api.createdTitles, ['Nueva tarea']);
      expect(find.text('Nueva tarea'), findsOneWidget);
    });

    testWidgets('successful create adds task on top and shows Tarea creada', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (title) async => createdJson(title),
      );
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsOneWidget);
      await openCreateForm(tester);
      await submitTitle(tester, 'Nueva tarea');

      expect(find.text('Tarea creada'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byType(CheckboxListTile), findsNWidgets(4));

      final firstTile = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile).first,
      );
      expect((firstTile.title as Text).data, 'Nueva tarea');
      expect(firstTile.value, isFalse);
    });

    testWidgets('create from empty state shows the new task', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => [],
        onCreate: (title) async => createdJson(title),
      );
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();
      expect(find.text('No hay tareas'), findsOneWidget);

      await openCreateForm(tester);
      await submitTitle(tester, 'Primera tarea');

      expect(find.text('No hay tareas'), findsNothing);
      expect(find.text('Primera tarea'), findsOneWidget);
      expect(find.text('Tarea creada'), findsOneWidget);
    });

    testWidgets('failed create keeps the form open and list intact', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (_) async => throw Exception('network down'),
      );
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();

      await openCreateForm(tester);
      await submitTitle(tester, 'Nueva tarea');

      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('Guardar'), findsOneWidget);
      expect(find.text('No se pudo crear la tarea'), findsOneWidget);
      expect(find.text('Tarea creada'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(CheckboxListTile), findsNWidgets(3));
      expect(find.text('Nueva tarea'), findsNothing);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
    });

    testWidgets('Guardar is disabled with spinner while saving', (
      WidgetTester tester,
    ) async {
      final completer = Completer<Map<String, dynamic>>();
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onCreate: (_) => completer.future,
      );
      await tester.pumpWidget(
        TaskFlowApp(repository: TaskRepository(api)),
      );
      await tester.pumpAndSettle();

      await openCreateForm(tester);
      await tester.enterText(find.byType(TextFormField), 'Nueva tarea');
      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      completer.complete(createdJson());
      await tester.pumpAndSettle();
      expect(find.text('Tarea creada'), findsOneWidget);
    });
  });
}
