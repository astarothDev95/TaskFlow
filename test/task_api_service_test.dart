import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

TaskApiService _buildService(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://jsonplaceholder.typicode.com'))
    ..httpClientAdapter = adapter;
  return TaskApiService(dio: dio);
}

ResponseBody jsonBody(Object? body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('TaskApiService.fetchTasks', () {
    test('requests /todos filtered by the configured userId', () async {
      final adapter = _FakeAdapter(
        (_) async => jsonBody([
          {
            'userId': TaskApiService.userId,
            'id': 1,
            'title': 'delectus aut autem',
            'completed': false,
          },
        ]),
      );
      final service = _buildService(adapter);

      final rows = await service.fetchTasks();

      expect(adapter.requests, hasLength(1));
      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(
        request.uri.toString(),
        'https://jsonplaceholder.typicode.com/todos'
        '?userId=${TaskApiService.userId}',
      );
      expect(rows, hasLength(1));
      expect(rows.single['title'], 'delectus aut autem');
    });

    test('logs the HTTP status of the successful request', () async {
      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        logs.add(message ?? '');
      };
      addTearDown(() => debugPrint = originalDebugPrint);

      final adapter = _FakeAdapter((_) async => jsonBody(const []));
      final service = _buildService(adapter);

      await service.fetchTasks();

      expect(
        logs,
        contains('GET /todos?userId=${TaskApiService.userId} → HTTP 200'),
      );
    });

    test('throws FormatException when the response has no list', () async {
      final adapter = _FakeAdapter((_) async => jsonBody(null));
      final service = _buildService(adapter);

      await expectLater(
        service.fetchTasks(),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            'La respuesta no contiene una lista.',
          ),
        ),
      );
    });
  });

  group('TaskApiService.createTask', () {
    test('posts the title with the configured userId', () async {
      final adapter = _FakeAdapter(
        (options) async => jsonBody({
          'id': 201,
          'userId': TaskApiService.userId,
          'title': options.data['title'],
          'completed': false,
        }, statusCode: 201),
      );
      final service = _buildService(adapter);

      final row = await service.createTask('Nueva tarea');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/todos');
      expect(request.data, {
        'title': 'Nueva tarea',
        'completed': false,
        'userId': TaskApiService.userId,
      });
      expect(row['title'], 'Nueva tarea');
      expect(row['userId'], TaskApiService.userId);
    });
  });
}
