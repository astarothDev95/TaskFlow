import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

enum TaskListStatus { loading, loaded, empty, error }

class TaskListViewModel extends ChangeNotifier {
  TaskListViewModel(this._repository);

  static const String _loadErrorMessage = 'No se pudieron cargar las tareas';
  static const String _createErrorMessage = 'No se pudo crear la tarea';
  static const int dailyGoal = 5;

  final TaskRepository _repository;

  TaskListStatus _status = TaskListStatus.loading;
  List<Task> _tasks = const [];
  final Set<int> _completedTodayIds = <int>{};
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
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.loaded;
    } catch (error) {
      _tasks = const [];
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
      _tasks = [task, ..._tasks];
      _status = TaskListStatus.loaded;
      return true;
    } catch (_) {
      _errorMessage = _createErrorMessage;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void toggle(int id) {
    _tasks = [
      for (final task in _tasks)
        if (task.id == id) _toggleTask(task) else task,
    ];
    notifyListeners();
  }

  Task _toggleTask(Task task) {
    final toggled = task.copyWith(completed: !task.completed);
    if (toggled.completed) {
      _completedTodayIds.add(task.id);
    } else {
      _completedTodayIds.remove(task.id);
    }
    return toggled;
  }
}
