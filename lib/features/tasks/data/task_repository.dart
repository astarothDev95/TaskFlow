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
}
