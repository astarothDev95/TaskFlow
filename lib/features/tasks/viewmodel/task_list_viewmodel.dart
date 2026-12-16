import 'package:flutter/foundation.dart';

import '../data/task.dart';
import '../data/task_repository.dart';

enum TaskListStatus { loading, loaded, empty, error }

class TaskListViewModel extends ChangeNotifier {
  final TaskRepository _repository = TaskRepository();

  TaskListStatus _status = TaskListStatus.loading;
  List<Task> _tasks = const [];

  TaskListStatus get status => _status;
  List<Task> get tasks => _tasks;

  Future<void> load() async {
    _status = TaskListStatus.loading;
    notifyListeners();
    try {
      final result = await _repository.getTasks();
      _tasks = List.of(result);
      _status = _tasks.isEmpty ? TaskListStatus.empty : TaskListStatus.loaded;
    } catch (_) {
      _status = TaskListStatus.error;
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
