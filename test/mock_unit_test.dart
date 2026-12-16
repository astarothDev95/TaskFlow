import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

class MockTaskApiService extends Mock implements TaskApiService {}

DioException dioFailure(DioExceptionType type, {int? statusCode}) {
  final requestOptions = RequestOptions(path: '/todos');
  return DioException(
    requestOptions: requestOptions,
    type: type,
    response: statusCode == null
        ? null
        : Response(requestOptions: requestOptions, statusCode: statusCode),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const Task(id: 0, title: ''));
  });

  group('Task model JSON conversion', () {
    test('maps completed and fills absent defaults', () {
      final task = Task.fromJson({
        'id': 7,
        'title': 'Preparar demo',
        'completed': true,
        'userId': 1,
      });

      expect(task.id, 7);
      expect(task.title, 'Preparar demo');
      expect(task.completed, isTrue);
      expect(task.priority, 'Media');
      expect(task.description, '');
    });
  });

  group('TaskListViewModel with mocked repository', () {
    late MockTaskRepository repository;
    late TaskListViewModel viewModel;

    setUp(() {
      repository = MockTaskRepository();
      viewModel = TaskListViewModel(repository);
    });

    test('load exposes tasks and clears the error', () async {
      when(
        () => repository.getTasks(),
      ).thenAnswer((_) async => const [Task(id: 1, title: 'Estudiar Flutter')]);

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.tasks.single.title, 'Estudiar Flutter');
      expect(viewModel.errorMessage, isNull);
      verify(() => repository.getTasks()).called(1);
    });

    test('load with zero tasks moves to empty', () async {
      when(() => repository.getTasks()).thenAnswer((_) async => const []);

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.empty);
      expect(viewModel.tasks, isEmpty);
      expect(viewModel.errorMessage, isNull);
      verify(() => repository.getTasks()).called(1);
    });

    test('load keeps the TaskFailure message and clears tasks', () async {
      when(() => repository.getTasks()).thenAnswer(
        (_) async => throw const TaskFailure(
          'Revisa tu conexión a internet.',
          kind: TaskFailureKind.network,
        ),
      );

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.errorMessage, 'Revisa tu conexión a internet.');
      expect(viewModel.tasks, isEmpty);
      verify(() => repository.getTasks()).called(1);
    });

    test('load uses the generic message for unexpected errors', () async {
      when(() => repository.getTasks())
          .thenAnswer((_) async => throw StateError('unexpected'));

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.errorMessage, 'No se pudieron cargar las tareas');
      expect(viewModel.tasks, isEmpty);
      verify(() => repository.getTasks()).called(1);
    });

    test('retry clears the error and loads tasks again', () async {
      var calls = 0;
      when(() => repository.getTasks()).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          throw const TaskFailure(
            'El servidor tardó demasiado.',
            kind: TaskFailureKind.timeout,
          );
        }
        return const [Task(id: 1, title: 'Estudiar Flutter')];
      });

      await viewModel.load();
      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.errorMessage, 'El servidor tardó demasiado.');

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.tasks.single.title, 'Estudiar Flutter');
      verify(() => repository.getTasks()).called(2);
    });

    test(
      'addTask trims fields, inserts at the top and raises pending count',
      () async {
        when(() => repository.getTasks()).thenAnswer(
          (_) async => const [
            Task(id: 1, title: 'Estudiar Flutter', completed: true),
          ],
        );
        await viewModel.load();
        expect(viewModel.pendingCount, 0);

        when(
          () => repository.createTask(
            'Preparar demo',
            description: 'Repasar widgets',
            priority: 'Alta',
          ),
        ).thenAnswer((_) async => const Task(id: 201, title: 'Preparar demo'));

        final ok = await viewModel.addTask(
          '  Preparar demo  ',
          description: '  Repasar widgets  ',
          priority: 'Alta',
        );

        expect(ok, isTrue);
        expect(viewModel.tasks.first.id, 2);
        expect(viewModel.tasks.first.title, 'Preparar demo');
        expect(viewModel.tasks.first.description, 'Repasar widgets');
        expect(viewModel.tasks.first.priority, 'Alta');
        expect(viewModel.tasks.first.completed, isFalse);
        expect(viewModel.pendingCount, 1);
        expect(viewModel.status, TaskListStatus.loaded);
        expect(viewModel.isSaving, isFalse);
        verify(
          () => repository.createTask(
            'Preparar demo',
            description: 'Repasar widgets',
            priority: 'Alta',
          ),
        ).called(1);
      },
    );

    test(
      'addTask failure keeps list and counters and sets the error message',
      () async {
        when(() => repository.getTasks()).thenAnswer(
          (_) async => const [Task(id: 1, title: 'Estudiar Flutter')],
        );
        await viewModel.load();
        final before = viewModel.tasks;
        final pendingBefore = viewModel.pendingCount;

        when(
          () => repository.createTask(
            'Tarea fallida',
            description: '',
            priority: 'Media',
          ),
        ).thenAnswer(
          (_) async => throw const TaskFailure(
            'La API respondió con HTTP 500.',
            kind: TaskFailureKind.server,
          ),
        );

        final ok = await viewModel.addTask('Tarea fallida');

        expect(ok, isFalse);
        expect(viewModel.errorMessage, 'La API respondió con HTTP 500.');
        expect(viewModel.tasks, before);
        expect(viewModel.pendingCount, pendingBefore);
        expect(viewModel.status, TaskListStatus.loaded);
        expect(viewModel.isSaving, isFalse);
        verify(
          () => repository.createTask(
            'Tarea fallida',
            description: '',
            priority: 'Media',
          ),
        ).called(1);
      },
    );

    test(
      'updateTask replaces the task after the repository succeeds',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        when(() => repository.getTasks())
            .thenAnswer((_) async => const [original]);
        await viewModel.load();
        final updated = original.copyWith(title: 'Estudiar Provider');
        when(() => repository.updateTask(updated)).thenAnswer((_) async {});

        final ok = await viewModel.updateTask(updated);

        expect(ok, isTrue);
        expect(viewModel.tasks.single.title, 'Estudiar Provider');
        expect(viewModel.errorMessage, isNull);
        verify(() => repository.updateTask(updated)).called(1);
      },
    );

    test(
      'updateTask failure keeps the task and sets the TaskFailure message',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        when(() => repository.getTasks())
            .thenAnswer((_) async => const [original]);
        await viewModel.load();
        final updated = original.copyWith(title: 'Otro título');
        when(() => repository.updateTask(updated)).thenAnswer(
          (_) async => throw const TaskFailure(
            'La API respondió con HTTP 500.',
            kind: TaskFailureKind.server,
          ),
        );

        final ok = await viewModel.updateTask(updated);

        expect(ok, isFalse);
        expect(viewModel.errorMessage, 'La API respondió con HTTP 500.');
        expect(viewModel.tasks.single.title, 'Estudiar Flutter');
        expect(viewModel.pendingCount, 1);
        verify(() => repository.updateTask(updated)).called(1);
      },
    );

    test(
      'toggle updates completion, pending count and completedToday',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        when(() => repository.getTasks())
            .thenAnswer((_) async => const [original]);
        await viewModel.load();
        when(() => repository.updateTask(any())).thenAnswer((_) async {});

        final ok = await viewModel.toggle(1);

        expect(ok, isTrue);
        expect(viewModel.tasks.single.completed, isTrue);
        expect(viewModel.pendingCount, 0);
        expect(viewModel.completedToday, 1);
        final captured = verify(() => repository.updateTask(captureAny()))
            .captured;
        final persisted = captured.single as Task;
        expect(persisted.id, 1);
        expect(persisted.completed, isTrue);
      },
    );

    test('toggle failure keeps completion and counters unchanged', () async {
      const original = Task(id: 1, title: 'Estudiar Flutter');
      when(() => repository.getTasks())
          .thenAnswer((_) async => const [original]);
      await viewModel.load();
      when(() => repository.updateTask(any())).thenAnswer(
        (_) async => throw const TaskFailure(
          'Revisa tu conexión a internet.',
          kind: TaskFailureKind.network,
        ),
      );

      final ok = await viewModel.toggle(1);

      expect(ok, isFalse);
      expect(viewModel.errorMessage, 'Revisa tu conexión a internet.');
      expect(viewModel.tasks.single.completed, isFalse);
      expect(viewModel.pendingCount, 1);
      expect(viewModel.completedToday, 0);
      verify(() => repository.updateTask(any())).called(1);
    });

    test(
      'deleteTask removes the task and clears its completedToday counter',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        when(() => repository.getTasks())
            .thenAnswer((_) async => const [original]);
        await viewModel.load();
        when(() => repository.updateTask(any())).thenAnswer((_) async {});
        when(() => repository.deleteTask(1)).thenAnswer((_) async {});
        await viewModel.toggle(1);
        expect(viewModel.completedToday, 1);

        final ok = await viewModel.deleteTask(1);

        expect(ok, isTrue);
        expect(viewModel.tasks, isEmpty);
        expect(viewModel.status, TaskListStatus.empty);
        expect(viewModel.pendingCount, 0);
        expect(viewModel.completedToday, 0);
        expect(viewModel.errorMessage, isNull);
        verify(() => repository.deleteTask(1)).called(1);
      },
    );

    test(
      'deleteTask failure keeps the task and sets the error message',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        when(() => repository.getTasks())
            .thenAnswer((_) async => const [original]);
        await viewModel.load();
        when(() => repository.deleteTask(1)).thenAnswer(
          (_) async => throw const TaskFailure(
            'La API devolvió datos inesperados.',
            kind: TaskFailureKind.parse,
          ),
        );

        final ok = await viewModel.deleteTask(1);

        expect(ok, isFalse);
        expect(viewModel.errorMessage, 'La API devolvió datos inesperados.');
        expect(viewModel.tasks.single.id, 1);
        expect(viewModel.pendingCount, 1);
        expect(viewModel.status, TaskListStatus.loaded);
        verify(() => repository.deleteTask(1)).called(1);
      },
    );

    test(
      'locally created task edits, toggles and deletes without API writes',
      () async {
        when(
          () => repository.getTasks(),
        ).thenAnswer((_) async => const [Task(id: 200, title: 'Tarea remota')]);
        await viewModel.load();
        when(
          () => repository.createTask(
            'Tarea local',
            description: '',
            priority: 'Media',
          ),
        ).thenAnswer((_) async => const Task(id: 201, title: 'Tarea local'));

        expect(await viewModel.addTask('Tarea local'), isTrue);
        final local = viewModel.tasks.first;
        expect(local.id, 201);

        expect(
          await viewModel.updateTask(
            local.copyWith(title: 'Tarea local editada'),
          ),
          isTrue,
        );
        expect(await viewModel.toggle(local.id), isTrue);
        expect(await viewModel.deleteTask(local.id), isTrue);

        verifyNever(() => repository.updateTask(any()));
        verifyNever(() => repository.deleteTask(any()));
        expect(viewModel.tasks.single.title, 'Tarea remota');
      },
    );
  });

  group('TaskRepository with mocked API service', () {
    late MockTaskApiService api;
    late TaskRepository repository;

    setUp(() {
      api = MockTaskApiService();
      repository = TaskRepository(api);
    });

    test('getTasks maps rows from the API service', () async {
      when(() => api.fetchTasks()).thenAnswer(
        (_) async => [
          {
            'id': 1,
            'userId': 2,
            'title': 'Estudiar Flutter',
            'completed': false,
          },
          {
            'id': 2,
            'userId': 2,
            'title': 'Preparar la entrega',
            'completed': true,
          },
        ],
      );

      final tasks = await repository.getTasks();

      expect(tasks, hasLength(2));
      expect(tasks.first.id, 1);
      expect(tasks.first.title, 'Estudiar Flutter');
      expect(tasks.first.completed, isFalse);
      expect(tasks.last.completed, isTrue);
      verify(() => api.fetchTasks()).called(1);
    });

    test(
      'getTasks returns an empty list when the API returns no rows',
      () async {
        when(() => api.fetchTasks()).thenAnswer((_) async => []);

        final tasks = await repository.getTasks();

        expect(tasks, isEmpty);
        verify(() => api.fetchTasks()).called(1);
      },
    );

    test('getTasks maps timeouts to a timeout TaskFailure', () async {
      when(() => api.fetchTasks()).thenAnswer(
        (_) async => throw dioFailure(DioExceptionType.connectionTimeout),
      );

      await expectLater(
        repository.getTasks(),
        throwsA(
          isA<TaskFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                TaskFailureKind.timeout,
              )
              .having(
                (failure) => failure.message,
                'message',
                'El servidor tardó demasiado.',
              ),
        ),
      );
      verify(() => api.fetchTasks()).called(1);
    });

    test('getTasks maps HTTP errors to a server TaskFailure', () async {
      when(() => api.fetchTasks()).thenAnswer(
        (_) async =>
            throw dioFailure(DioExceptionType.badResponse, statusCode: 500),
      );

      await expectLater(
        repository.getTasks(),
        throwsA(
          isA<TaskFailure>()
              .having((failure) => failure.kind, 'kind', TaskFailureKind.server)
              .having(
                (failure) => failure.message,
                'message',
                'La API respondió con HTTP 500.',
              ),
        ),
      );
      verify(() => api.fetchTasks()).called(1);
    });

    test('getTasks maps parse errors to a parse TaskFailure', () async {
      when(() => api.fetchTasks())
          .thenAnswer((_) async => throw const FormatException('bad body'));

      await expectLater(
        repository.getTasks(),
        throwsA(
          isA<TaskFailure>()
              .having((failure) => failure.kind, 'kind', TaskFailureKind.parse)
              .having(
                (failure) => failure.message,
                'message',
                'La API devolvió datos inesperados.',
              ),
        ),
      );
      verify(() => api.fetchTasks()).called(1);
    });

    test('createTask forwards fields and maps the response JSON', () async {
      when(
        () => api.createTask(
          'Preparar demo',
          description: 'Repasar widgets',
          priority: 'Alta',
        ),
      ).thenAnswer(
        (_) async => {
          'id': 300,
          'userId': 2,
          'title': 'Preparar demo',
          'description': 'Repasar widgets',
          'priority': 'Alta',
          'completed': false,
        },
      );

      final task = await repository.createTask(
        'Preparar demo',
        description: 'Repasar widgets',
        priority: 'Alta',
      );

      expect(task.id, 300);
      expect(task.title, 'Preparar demo');
      expect(task.description, 'Repasar widgets');
      expect(task.priority, 'Alta');
      expect(task.userId, 2);
      verify(
        () => api.createTask(
          'Preparar demo',
          description: 'Repasar widgets',
          priority: 'Alta',
        ),
      ).called(1);
    });

    test('createTask maps network failures to a network TaskFailure', () async {
      when(
        () =>
            api.createTask('Preparar demo', description: '', priority: 'Media'),
      ).thenAnswer(
        (_) async => throw dioFailure(DioExceptionType.connectionError),
      );

      await expectLater(
        repository.createTask('Preparar demo'),
        throwsA(
          isA<TaskFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                TaskFailureKind.network,
              )
              .having(
                (failure) => failure.message,
                'message',
                'Revisa tu conexión a internet.',
              ),
        ),
      );
      verify(
        () =>
            api.createTask('Preparar demo', description: '', priority: 'Media'),
      ).called(1);
    });

    test(
      'updateTask forwards the task and skips local ids above 200',
      () async {
        const remote = Task(id: 10, title: 'Estudiar Flutter');
        when(() => api.updateTask(remote)).thenAnswer((_) async {});

        await repository.updateTask(remote);

        verify(() => api.updateTask(remote)).called(1);

        await repository.updateTask(const Task(id: 201, title: 'Tarea local'));
        verifyNever(
          () => api.updateTask(const Task(id: 201, title: 'Tarea local')),
        );
      },
    );

    test('deleteTask forwards the id and skips local ids above 200', () async {
      when(() => api.deleteTask(10)).thenAnswer((_) async {});

      await repository.deleteTask(10);

      verify(() => api.deleteTask(10)).called(1);

      await repository.deleteTask(201);
      verifyNever(() => api.deleteTask(201));
    });
  });
}
