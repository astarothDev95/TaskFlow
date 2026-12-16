import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../data/task_repository.dart';
import '../domain/task.dart';

enum TaskListStatus { loading, loaded, empty, error }

class TaskListViewModel extends ChangeNotifier {
  TaskListViewModel(this._repository);

  static const String _loadErrorMessage = 'No se pudieron cargar las tareas';
  static const String _createErrorMessage = 'No se pudo crear la tarea';
  static const String _updateErrorMessage = 'No se pudo actualizar la tarea';
  static const String _deleteErrorMessage = 'No se pudo eliminar la tarea';
  static const int dailyGoal = 5;
  static const int _maxRemoteTodoId = 200;

  final TaskRepository _repository;

  TaskListStatus _status = TaskListStatus.loading;
  List<Task> _tasks = const [];
  final Set<int> _completedTodayIds = <int>{};
  final Set<int> _localTaskIds = <int>{};
  String? _errorMessage;
  bool _isSaving = false;
  bool _isLoading = false;

  TaskListStatus get status => _status;
  List<Task> get tasks => _tasks;
  String? get errorMessage => _errorMessage;
  bool get isSaving => _isSaving;
  int get pendingCount => _tasks.where((task) => !task.completed).length;
  int get completedToday => _completedTodayIds.length;

  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _status = TaskListStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getTasks();
      _tasks = List.of(result);
      _localTaskIds.clear();
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.loaded;
    } on TaskFailure catch (failure) {
      _tasks = const [];
      _localTaskIds.clear();
      _status = TaskListStatus.error;
      _errorMessage = failure.message;
      debugPrint('Error al cargar tareas: $failure');
    } catch (error) {
      _tasks = const [];
      _localTaskIds.clear();
      _status = TaskListStatus.error;
      _errorMessage = _loadErrorMessage;
      debugPrint('Error al cargar tareas: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    if (_isSaving) return false;
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final normalizedPriority = priority.trim().isEmpty
        ? 'Media'
        : priority.trim();
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _repository.createTask(
        trimmedTitle,
        description: trimmedDescription,
        priority: normalizedPriority,
      );
      final nextId = _tasks.isEmpty
          ? 1
          : _tasks.map((task) => task.id).reduce(math.max) + 1;
      final task = created.copyWith(
        id: nextId,
        title: trimmedTitle,
        description: trimmedDescription,
        priority: normalizedPriority,
        completed: false,
      );
      _localTaskIds.add(task.id);
      _tasks = [task, ..._tasks];
      _status = TaskListStatus.loaded;
      return true;
    } on TaskFailure catch (failure) {
      _errorMessage = failure.message;
      debugPrint('Error al crear tarea: $failure');
      return false;
    } catch (error) {
      _errorMessage = _createErrorMessage;
      debugPrint('Error al crear tarea: $error');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateTask(Task task) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (!_isLocalOnly(task.id)) {
        await _repository.updateTask(task);
      }
      _tasks = [
        for (final item in _tasks)
          if (item.id == task.id) task else item,
      ];
      return true;
    } on TaskFailure catch (failure) {
      _errorMessage = failure.message;
      debugPrint('Error al actualizar tarea: $failure');
      return false;
    } catch (error) {
      _errorMessage = _updateErrorMessage;
      debugPrint('Error al actualizar tarea: $error');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTask(int id) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (!_isLocalOnly(id)) {
        await _repository.deleteTask(id);
      }
      _localTaskIds.remove(id);
      _completedTodayIds.remove(id);
      _tasks = _tasks.where((task) => task.id != id).toList();
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.loaded;
      return true;
    } on TaskFailure catch (failure) {
      _errorMessage = failure.message;
      debugPrint('Error al eliminar tarea: $failure');
      return false;
    } catch (error) {
      _errorMessage = _deleteErrorMessage;
      debugPrint('Error al eliminar tarea: $error');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> toggle(int id) async {
    Task? target;
    for (final task in _tasks) {
      if (task.id == id) {
        target = task;
        break;
      }
    }
    if (target == null) {
      return false;
    }
    final updated = target.copyWith(completed: !target.completed);
    final ok = await updateTask(updated);
    if (!ok) {
      return false;
    }
    if (updated.completed) {
      _completedTodayIds.add(id);
    } else {
      _completedTodayIds.remove(id);
    }
    notifyListeners();
    return true;
  }

  bool _isLocalOnly(int id) =>
      _localTaskIds.contains(id) || id > _maxRemoteTodoId;
}
