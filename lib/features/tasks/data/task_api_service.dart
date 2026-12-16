import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../domain/task.dart';

class TaskApiService {
  static const int userId = 2;

  TaskApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://jsonplaceholder.typicode.com',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          );

  final Dio _dio;

  Future<List<Map<String, dynamic>>> fetchTasks() async {
    final response = await _dio.get<dynamic>(
      '/todos',
      queryParameters: const {'userId': userId},
    );
    debugPrint('GET /todos?userId=$userId → HTTP ${response.statusCode}');
    final rows = response.data as List<dynamic>?;
    if (rows == null) {
      throw const FormatException('La respuesta no contiene una lista.');
    }
    return [for (final item in rows) Map<String, dynamic>.from(item as Map)];
  }

  Future<Map<String, dynamic>> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    final response = await _dio.post<dynamic>(
      '/todos',
      data: {
        'title': title,
        'description': description,
        'priority': priority,
        'completed': false,
        'userId': userId,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> updateTask(Task task) async {
    final response = await _dio.patch<dynamic>(
      '/todos/${task.id}',
      data: {'title': task.title, 'completed': task.completed},
    );
    debugPrint('PATCH /todos/${task.id} → HTTP ${response.statusCode}');
  }

  Future<void> deleteTask(int id) async {
    final response = await _dio.delete<dynamic>('/todos/$id');
    debugPrint('DELETE /todos/$id → HTTP ${response.statusCode}');
  }
}
