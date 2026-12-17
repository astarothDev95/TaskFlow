import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';

class TaskRepository {
  TaskRepository(this._apiService);

  final TaskApiService _apiService;

  Future<List<Task>> getTasks() {
    return _guard('getTasks', () async {
      final json = await _apiService.fetchTasks();
      return json.map(Task.fromJson).toList();
    });
  }

  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) {
    return _guard('createTask', () async {
      final json = await _apiService.createTask(
        title,
        description: description,
        priority: priority,
      );
      return Task.fromJson(json);
    });
  }

  /// Highest todo id JSONPlaceholder serves; larger ids exist only locally.
  static const int maxRemoteTodoId = 200;

  Future<void> updateTask(Task task) {
    if (task.id > maxRemoteTodoId) {
      return Future.value();
    }
    return _guard('updateTask', () => _apiService.updateTask(task));
  }

  Future<void> deleteTask(int id) {
    if (id > maxRemoteTodoId) {
      return Future.value();
    }
    return _guard('deleteTask', () => _apiService.deleteTask(id));
  }

  Future<T> _guard<T>(String operation, Future<T> Function() action) async {
    try {
      return await action();
    } on TaskFailure {
      rethrow;
    } on DioException catch (error) {
      throw _mapDioException(error, operation);
    } on FormatException catch (error) {
      throw _mapParseError(error, operation);
    } on TypeError catch (error) {
      throw _mapParseError(error, operation);
    }
  }

  TaskFailure _mapDioException(DioException error, String operation) {
    debugPrint('Error técnico en $operation: $error');
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const TaskFailure(
        'El servidor tardó demasiado.',
        kind: TaskFailureKind.timeout,
      );
    }
    final statusCode = error.response?.statusCode;
    if (statusCode != null) {
      return TaskFailure(
        'La API respondió con HTTP $statusCode.',
        kind: TaskFailureKind.server,
      );
    }
    return const TaskFailure(
      'Revisa tu conexión a internet.',
      kind: TaskFailureKind.network,
    );
  }

  TaskFailure _mapParseError(Object error, String operation) {
    debugPrint('Error técnico en $operation: $error');
    return const TaskFailure(
      'La API devolvió datos inesperados.',
      kind: TaskFailureKind.parse,
    );
  }
}
