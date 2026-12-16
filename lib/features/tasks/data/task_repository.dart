import '../domain/task.dart';
import 'task_api_service.dart';

class TaskRepository {
  TaskRepository(this._apiService);

  final TaskApiService _apiService;

  Future<List<Task>> getTasks() async {
    final json = await _apiService.fetchTasks();
    return json.map(Task.fromJson).toList();
  }

  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    final json = await _apiService.createTask(
      title,
      description: description,
      priority: priority,
    );
    return Task.fromJson(json);
  }

  Future<void> updateTask(Task task) async {
    if (task.id > _maxRemoteTodoId) {
      return;
    }
    await _apiService.updateTask(task);
  }

  Future<void> deleteTask(int id) async {
    if (id > _maxRemoteTodoId) {
      return;
    }
    await _apiService.deleteTask(id);
  }

  static const int _maxRemoteTodoId = 200;
}
