import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

import 'support/test_app.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object? body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

TaskApiService _serviceWithAdapter(_FakeAdapter adapter) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://jsonplaceholder.typicode.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  )..httpClientAdapter = adapter;
  return TaskApiService(dio: dio);
}

DioException dioFailure(DioExceptionType type) {
  return DioException(
    requestOptions: RequestOptions(path: '/todos'),
    type: type,
  );
}

List<Map<String, dynamic>> sampleJson() => [
  {'id': 1, 'userId': 2, 'title': 'Estudiar Flutter', 'completed': false},
];

Future<TaskFailure> expectTaskFailure(Future<Object?> Function() action) async {
  try {
    await action();
  } on TaskFailure catch (failure) {
    return failure;
  }
  fail('Expected TaskFailure');
}

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({
    this.onGetTasks,
    this.onCreateTask,
    this.onUpdateTask,
    this.onDeleteTask,
  });

  Future<List<Task>> Function()? onGetTasks;
  Future<Task> Function(String title, String description, String priority)?
  onCreateTask;
  Future<void> Function(Task task)? onUpdateTask;
  Future<void> Function(int id)? onDeleteTask;
  int getCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<Task>> getTasks() {
    getCalls++;
    return onGetTasks != null ? onGetTasks!() : Future.value(const []);
  }

  @override
  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) {
    createCalls++;
    if (onCreateTask == null) {
      throw UnimplementedError();
    }
    return onCreateTask!(title, description, priority);
  }

  @override
  Future<void> updateTask(Task task) {
    updateCalls++;
    return onUpdateTask != null ? onUpdateTask!(task) : Future.value();
  }

  @override
  Future<void> deleteTask(int id) {
    deleteCalls++;
    return onDeleteTask != null ? onDeleteTask!(id) : Future.value();
  }
}

Future<void> openCreateForm(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
}

void main() {
  group('TaskRepository error mapping', () {
    test('maps connection timeout to a timeout failure', () async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.connectionTimeout),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.timeout);
      expect(failure.message, 'El servidor tardó demasiado.');
      expect(failure.toString(), 'El servidor tardó demasiado.');
    });

    test('maps receive timeout to a timeout failure', () async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.receiveTimeout),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.timeout);
      expect(failure.message, 'El servidor tardó demasiado.');
    });

    test('maps an HTTP error response to a server failure', () async {
      final adapter = _FakeAdapter(
        (_) async => ResponseBody.fromString('error', 500),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.server);
      expect(failure.message, 'La API respondió con HTTP 500.');
    });

    test('maps connection errors to a network failure', () async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.connectionError),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.network);
      expect(failure.message, 'Revisa tu conexión a internet.');
    });

    test('maps an invalid response body to a parse failure', () async {
      final adapter = _FakeAdapter((_) async => jsonBody(null));
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.parse);
      expect(failure.message, 'La API devolvió datos inesperados.');
    });

    test('maps malformed task rows to a parse failure', () async {
      final adapter = _FakeAdapter(
        (_) async => jsonBody([
          {'id': 'not-a-number', 'title': 'Tarea rota'},
        ]),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(repository.getTasks);

      expect(failure.kind, TaskFailureKind.parse);
      expect(failure.message, 'La API devolvió datos inesperados.');
    });

    test('maps create HTTP errors to a server failure', () async {
      final adapter = _FakeAdapter(
        (_) async => ResponseBody.fromString('error', 503),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(
        () => repository.createTask('Nueva tarea'),
      );

      expect(failure.kind, TaskFailureKind.server);
      expect(failure.message, 'La API respondió con HTTP 503.');
    });

    test('maps update timeouts to a timeout failure', () async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.receiveTimeout),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(
        () => repository.updateTask(
          const Task(id: 7, title: 'Título actualizado'),
        ),
      );

      expect(failure.kind, TaskFailureKind.timeout);
      expect(failure.message, 'El servidor tardó demasiado.');
    });

    test('maps delete connection errors to a network failure', () async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.connectionError),
      );
      final repository = TaskRepository(_serviceWithAdapter(adapter));

      final failure = await expectTaskFailure(() => repository.deleteTask(7));

      expect(failure.kind, TaskFailureKind.network);
      expect(failure.message, 'Revisa tu conexión a internet.');
    });

    test(
      'logs the original DioException before throwing TaskFailure',
      () async {
        final logs = <String>[];
        final originalDebugPrint = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) {
          logs.add(message ?? '');
        };
        addTearDown(() => debugPrint = originalDebugPrint);

        final adapter = _FakeAdapter(
          (_) async => ResponseBody.fromString('error', 500),
        );
        final repository = TaskRepository(_serviceWithAdapter(adapter));

        await expectTaskFailure(repository.getTasks);

        expect(logs.any((line) => line.contains('DioException')), isTrue);
      },
    );
  });

  group('TaskListViewModel failures', () {
    test('shows the TaskFailure message when loading fails', () async {
      final repository = FakeTaskRepository(
        onGetTasks: () async => throw const TaskFailure(
          'El servidor tardó demasiado.',
          kind: TaskFailureKind.timeout,
        ),
      );
      final viewModel = TaskListViewModel(repository);

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.errorMessage, 'El servidor tardó demasiado.');
      expect(viewModel.tasks, isEmpty);
    });

    test('shows the TaskFailure message when create fails', () async {
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [Task(id: 1, title: 'Estudiar Flutter')],
        onCreateTask: (_, _, _) async => throw const TaskFailure(
          'La API respondió con HTTP 500.',
          kind: TaskFailureKind.server,
        ),
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.addTask('Nueva tarea');

      expect(ok, isFalse);
      expect(viewModel.errorMessage, 'La API respondió con HTTP 500.');
      expect(viewModel.tasks, hasLength(1));
      expect(viewModel.isSaving, isFalse);
    });

    test('shows the TaskFailure message when update fails', () async {
      const original = Task(id: 1, title: 'Estudiar Flutter');
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [original],
        onUpdateTask: (_) async => throw const TaskFailure(
          'Revisa tu conexión a internet.',
          kind: TaskFailureKind.network,
        ),
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.updateTask(
        original.copyWith(title: 'Otro título'),
      );

      expect(ok, isFalse);
      expect(viewModel.errorMessage, 'Revisa tu conexión a internet.');
      expect(viewModel.tasks.single.title, 'Estudiar Flutter');
    });

    test('shows the TaskFailure message when delete fails', () async {
      const original = Task(id: 1, title: 'Estudiar Flutter');
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [original],
        onDeleteTask: (_) async => throw const TaskFailure(
          'La API devolvió datos inesperados.',
          kind: TaskFailureKind.parse,
        ),
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.deleteTask(1);

      expect(ok, isFalse);
      expect(viewModel.errorMessage, 'La API devolvió datos inesperados.');
      expect(viewModel.tasks.single.id, 1);
    });

    test('logs technical errors for create, update and delete', () async {
      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        logs.add(message ?? '');
      };
      addTearDown(() => debugPrint = originalDebugPrint);

      const original = Task(id: 1, title: 'Estudiar Flutter');
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [original],
        onCreateTask: (_, _, _) async => throw Exception('create down'),
        onUpdateTask: (_) async => throw Exception('update down'),
        onDeleteTask: (_) async => throw Exception('delete down'),
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      await viewModel.addTask('Nueva tarea');
      await viewModel.updateTask(original.copyWith(title: 'Otro título'));
      await viewModel.deleteTask(1);

      expect(logs, contains('Error al crear tarea: Exception: create down'));
      expect(
        logs,
        contains('Error al actualizar tarea: Exception: update down'),
      );
      expect(logs, contains('Error al eliminar tarea: Exception: delete down'));
    });

    test('ignores a second create while one is already saving', () async {
      final completer = Completer<Task>();
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [],
        onCreateTask: (title, description, priority) => completer.future,
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final first = viewModel.addTask('Primera tarea');
      final second = await viewModel.addTask('Segunda tarea');

      expect(second, isFalse);
      expect(repository.createCalls, 1);
      expect(viewModel.isSaving, isTrue);

      completer.complete(
        const Task(id: 201, title: 'Primera tarea', userId: 2),
      );
      expect(await first, isTrue);
      expect(viewModel.tasks, hasLength(1));
      expect(viewModel.tasks.single.title, 'Primera tarea');
      expect(viewModel.isSaving, isFalse);
    });

    test('ignores update and delete while another save is in flight', () async {
      final completer = Completer<void>();
      const original = Task(id: 1, title: 'Estudiar Flutter');
      final repository = FakeTaskRepository(
        onGetTasks: () async => const [original],
        onUpdateTask: (_) => completer.future,
      );
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final first = viewModel.updateTask(
        original.copyWith(title: 'Título actualizado'),
      );
      final secondUpdate = await viewModel.updateTask(
        original.copyWith(title: 'Otro título'),
      );
      final deleteResult = await viewModel.deleteTask(1);

      expect(secondUpdate, isFalse);
      expect(deleteResult, isFalse);
      expect(repository.updateCalls, 1);
      expect(repository.deleteCalls, 0);

      completer.complete();
      expect(await first, isTrue);
    });
  });

  group('Error handling UI', () {
    testWidgets('shows the HTTP failure message and recovers with Reintentar', (
      WidgetTester tester,
    ) async {
      var calls = 0;
      final adapter = _FakeAdapter((_) async {
        calls++;
        if (calls == 1) {
          return ResponseBody.fromString('error', 500);
        }
        return jsonBody(sampleJson());
      });

      await tester.pumpWidget(buildTestApp(_serviceWithAdapter(adapter)));
      await tester.pumpAndSettle();

      expect(find.text('La API respondió con HTTP 500.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('shows the network failure message', (
      WidgetTester tester,
    ) async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.connectionError),
      );

      await tester.pumpWidget(buildTestApp(_serviceWithAdapter(adapter)));
      await tester.pumpAndSettle();

      expect(find.text('Revisa tu conexión a internet.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('shows the timeout failure message', (
      WidgetTester tester,
    ) async {
      final adapter = _FakeAdapter(
        (_) async => throw dioFailure(DioExceptionType.connectionTimeout),
      );

      await tester.pumpWidget(buildTestApp(_serviceWithAdapter(adapter)));
      await tester.pumpAndSettle();

      expect(find.text('El servidor tardó demasiado.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('create failure shows the TaskFailure message in the form', (
      WidgetTester tester,
    ) async {
      final adapter = _FakeAdapter((options) async {
        if (options.method == 'POST') {
          return ResponseBody.fromString('error', 500);
        }
        return jsonBody(sampleJson());
      });

      await tester.pumpWidget(buildTestApp(_serviceWithAdapter(adapter)));
      await tester.pumpAndSettle();

      await openCreateForm(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título'),
        'Nueva tarea',
      );
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('La API respondió con HTTP 500.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });
  });
}
