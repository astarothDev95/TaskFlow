import 'package:flutter/foundation.dart';

import '../data/task.dart';
import '../data/task_repository.dart';

enum TaskListStatus { loading, loaded, empty, error }

class TaskListViewModel extends ChangeNotifier {
  TaskListViewModel(this._repository);

  static const String _loadErrorMessage =
      'No se pudieron cargar las tareas';

  final TaskRepository _repository;

  TaskListStatus _status = TaskListStatus.loading;
  List<Task> _tasks = const [];
  String? _errorMessage;

  TaskListStatus get status => _status;
  List<Task> get tasks => _tasks;
  String? get errorMessage => _errorMessage;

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

  void toggle(int id) {
    _tasks = [
      for (final task in _tasks)
        if (task.id == id) task.copyWith(completed: !task.completed) else task,
    ];
    notifyListeners();
  }
}
