import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.onGetTasks);

  Future<List<Task>> Function() onGetTasks;
  int getTasksCalls = 0;

  @override
  Future<List<Task>> getTasks() {
    getTasksCalls++;
    return onGetTasks();
  }

  @override
  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> updateTask(Task task) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteTask(int id) async {
    throw UnimplementedError();
  }
}

void main() {
  group('TaskListViewModel.load', () {
    test('starts loading and moves to loaded with repository tasks', () async {
      final repository = FakeTaskRepository(
        () async => const [Task(id: 1, title: 'Estudiar Flutter')],
      );
      final viewModel = TaskListViewModel(repository);

      expect(viewModel.status, TaskListStatus.loading);
      expect(viewModel.tasks, isEmpty);

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.tasks.single.title, 'Estudiar Flutter');
      expect(viewModel.errorMessage, isNull);
    });

    test('moves to empty when the repository returns no tasks', () async {
      final repository = FakeTaskRepository(() async => const []);
      final viewModel = TaskListViewModel(repository);

      await viewModel.load();

      expect(viewModel.status, TaskListStatus.empty);
      expect(viewModel.tasks, isEmpty);
      expect(viewModel.errorMessage, isNull);
    });

    test('moves to error and clears tasks when the repository fails', () async {
      var shouldFail = false;
      final repository = FakeTaskRepository(() async {
        if (shouldFail) {
          throw Exception('network down');
        }
        return const [Task(id: 1, title: 'Estudiar Flutter')];
      });
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();
      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.tasks, hasLength(1));

      shouldFail = true;
      await viewModel.load();

      expect(viewModel.status, TaskListStatus.error);
      expect(viewModel.errorMessage, 'No se pudieron cargar las tareas');
      expect(viewModel.tasks, isEmpty);
    });

    test('retry clears the error and loads tasks again', () async {
      var shouldFail = true;
      final repository = FakeTaskRepository(() async {
        if (shouldFail) {
          throw Exception('network down');
        }
        return const [Task(id: 1, title: 'Estudiar Flutter')];
      });
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();
      expect(viewModel.status, TaskListStatus.error);

      shouldFail = false;
      await viewModel.load();

      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.tasks.single.title, 'Estudiar Flutter');
      expect(repository.getTasksCalls, 2);
    });

    test('ignores a second load while one is already in flight', () async {
      final completer = Completer<List<Task>>();
      final repository = FakeTaskRepository(() => completer.future);
      final viewModel = TaskListViewModel(repository);

      final first = viewModel.load();
      final second = viewModel.load();

      expect(repository.getTasksCalls, 1);
      expect(viewModel.status, TaskListStatus.loading);

      completer.complete(const [Task(id: 1, title: 'Estudiar Flutter')]);
      await Future.wait([first, second]);

      expect(repository.getTasksCalls, 1);
      expect(viewModel.status, TaskListStatus.loaded);
    });

    test(
      'logs the technical error while keeping the friendly message',
      () async {
        final logs = <String>[];
        final originalDebugPrint = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) {
          logs.add(message ?? '');
        };
        addTearDown(() => debugPrint = originalDebugPrint);

        final repository = FakeTaskRepository(
          () async => throw Exception('network down'),
        );
        final viewModel = TaskListViewModel(repository);

        await viewModel.load();

        expect(viewModel.errorMessage, 'No se pudieron cargar las tareas');
        expect(
          logs,
          contains('Error al cargar tareas: Exception: network down'),
        );
      },
    );
  });
}
