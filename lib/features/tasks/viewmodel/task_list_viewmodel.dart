import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/task.dart';
import '../data/task_repository.dart';

enum TaskListStatus { loading, loaded, empty, error }

class TaskListViewModel extends ChangeNotifier {
  TaskListViewModel(this._repository);

  static const String _loadErrorMessage =
      'No se pudieron cargar las tareas';
  static const String _createErrorMessage = 'No se pudo crear la tarea';

  final TaskRepository _repository;

  TaskListStatus _status = TaskListStatus.loading;
  List<Task> _tasks = const [];
  String? _errorMessage;
  bool _isSaving = false;

  TaskListStatus get status => _status;
  List<Task> get tasks => _tasks;
  String? get errorMessage => _errorMessage;
  bool get isSaving => _isSaving;

  Future<void> load() async {
    _status = TaskListStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.getTasks();
      _tasks = List.of(result);
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.loaded;
    } catch (_) {
      _status = TaskListStatus.error;
      _errorMessage = _loadErrorMessage;
    }
    notifyListeners();
  }

  Future<bool> addTask(String title) async {
    final trimmed = title.trim();
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _repository.createTask(trimmed);
      final nextId = _tasks.isEmpty
          ? 1
          : _tasks.map((task) => task.id).reduce(math.max) + 1;
      final task = created.copyWith(
        id: nextId,
        title: trimmed,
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
        if (task.id == id) task.copyWith(completed: !task.completed) else task,
    ];
    notifyListeners();
  }
}
