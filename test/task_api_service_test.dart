import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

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
    test(
      'posts title, description and priority with the configured userId',
      () async {
        final adapter = _FakeAdapter(
          (options) async => jsonBody({
            'id': 201,
            'userId': TaskApiService.userId,
            'title': options.data['title'],
            'description': options.data['description'],
            'priority': options.data['priority'],
            'completed': false,
          }, statusCode: 201),
        );
        final service = _buildService(adapter);

        final row = await service.createTask(
          'Nueva tarea',
          description: 'Revisar checklist',
          priority: 'Alta',
        );

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/todos');
        expect(request.data, {
          'title': 'Nueva tarea',
          'description': 'Revisar checklist',
          'priority': 'Alta',
          'completed': false,
          'userId': TaskApiService.userId,
        });
        expect(row['title'], 'Nueva tarea');
        expect(row['description'], 'Revisar checklist');
        expect(row['priority'], 'Alta');
        expect(row['userId'], TaskApiService.userId);
      },
    );

    test('uses empty description and Media priority by default', () async {
      final adapter = _FakeAdapter(
        (options) async => jsonBody({
          'id': 201,
          'userId': TaskApiService.userId,
          'title': options.data['title'],
          'completed': false,
        }, statusCode: 201),
      );
      final service = _buildService(adapter);

      await service.createTask('Nueva tarea');

      expect(adapter.requests.single.data, {
        'title': 'Nueva tarea',
        'description': '',
        'priority': 'Media',
        'completed': false,
        'userId': TaskApiService.userId,
      });
    });
  });

  group('TaskApiService.updateTask', () {
    test('sends a PATCH with title and completed', () async {
      final adapter = _FakeAdapter(
        (_) async => jsonBody({
          'id': 7,
          'title': 'Título actualizado',
          'completed': true,
        }),
      );
      final service = _buildService(adapter);

      await service.updateTask(
        const Task(
          id: 7,
          title: 'Título actualizado',
          description: 'Solo local',
          priority: 'Alta',
          completed: true,
        ),
      );

      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.path, '/todos/7');
      expect(request.data, {'title': 'Título actualizado', 'completed': true});
    });

    test('propagates a server failure', () async {
      final adapter = _FakeAdapter(
        (_) async => ResponseBody.fromString('error', 500),
      );
      final service = _buildService(adapter);

      await expectLater(
        service.updateTask(const Task(id: 7, title: 'Título actualizado')),
        throwsA(isA<DioException>()),
      );
    });
  });

  group('TaskApiService.deleteTask', () {
    test('sends a DELETE to /todos/:id', () async {
      final adapter = _FakeAdapter((_) async => jsonBody({}));
      final service = _buildService(adapter);

      await service.deleteTask(7);

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/todos/7');
    });

    test('propagates a server failure', () async {
      final adapter = _FakeAdapter(
        (_) async => ResponseBody.fromString('error', 500),
      );
      final service = _buildService(adapter);

      await expectLater(service.deleteTask(7), throwsA(isA<DioException>()));
    });
  });
}
