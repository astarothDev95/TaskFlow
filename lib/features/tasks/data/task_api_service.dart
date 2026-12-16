import 'package:dio/dio.dart';

class TaskApiService {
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
      queryParameters: const {'_limit': 20},
    );
    final data = response.data as List<dynamic>? ?? const [];
    return [
      for (final item in data) Map<String, dynamic>.from(item as Map),
    ];
  }

  Future<Map<String, dynamic>> createTask(String title) async {
    final response = await _dio.post<dynamic>(
      '/todos',
      data: {'title': title, 'completed': false, 'userId': 1},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
