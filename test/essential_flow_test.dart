import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';

import 'support/test_app.dart';

class MockTaskApiService extends Mock implements TaskApiService {}

List<Map<String, dynamic>> sampleJson() => [
  {
    'id': 1,
    'userId': 2,
    'title': 'Estudiar Flutter',
    'description': 'Repasar widgets',
    'priority': 'Alta',
    'completed': false,
  },
  {
    'id': 2,
    'userId': 2,
    'title': 'Preparar la entrega',
    'description': '',
    'priority': 'Media',
    'completed': true,
  },
];

Future<void> pumpApp(WidgetTester tester, MockTaskApiService api) async {
  await tester.pumpWidget(buildTestApp(api));
  await tester.pumpAndSettle();
}

Finder titleField() => find.widgetWithText(TextFormField, 'Título');
Finder descriptionField() => find.widgetWithText(TextFormField, 'Descripción');

Future<void> openTask(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(const Task(id: 0, title: ''));
  });

  testWidgets(
    'list loads, opens detail, edits and deletes through the public UI',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      when(() => api.fetchTasks()).thenAnswer((_) async => sampleJson());
      when(() => api.updateTask(any())).thenAnswer((_) async {});
      when(() => api.deleteTask(any())).thenAnswer((_) async {});

      await pumpApp(tester, api);

      expect(find.text('TaskFlow'), findsOneWidget);
      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
      expect(find.text('Aún tienes tareas por organizar.'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
      verify(() => api.fetchTasks()).called(1);

      await openTask(tester, 'Estudiar Flutter');

      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
      expect(find.text('Prioridad: Alta'), findsOneWidget);
      expect(find.text('Repasar widgets'), findsOneWidget);
      expect(find.text('Estado: pendiente'), findsOneWidget);
      expect(find.text('Usuario: 2'), findsOneWidget);

      await tester.tap(find.text('Editar tarea'));
      await tester.pumpAndSettle();

      expect(find.text('Editar tarea'), findsOneWidget);
      await tester.enterText(titleField(), 'Estudiar Provider');
      await tester.enterText(descriptionField(), 'Repasar Provider');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baja').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      final captured = verify(() => api.updateTask(captureAny())).captured;
      final updated = captured.single as Task;
      expect(updated.id, 1);
      expect(updated.title, 'Estudiar Provider');
      expect(updated.description, 'Repasar Provider');
      expect(updated.priority, 'Baja');
      expect(updated.completed, isFalse);

      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(find.text('Estudiar Provider'), findsOneWidget);
      expect(find.text('Repasar Provider'), findsOneWidget);
      expect(find.text('Prioridad: Baja'), findsOneWidget);
      expect(find.text('Tarea actualizada'), findsOneWidget);

      await tester.tap(find.text('Eliminar tarea'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar esta tarea?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(find.text('Estudiar Provider'), findsOneWidget);
      verifyNever(() => api.deleteTask(any()));

      await tester.tap(find.text('Eliminar tarea'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      verify(() => api.deleteTask(1)).called(1);
      expect(find.text('TaskFlow'), findsOneWidget);
      expect(find.byType(TaskCard), findsOneWidget);
      expect(find.text('Estudiar Provider'), findsNothing);
      expect(find.text('Tarea eliminada'), findsOneWidget);
      expect(find.text('Tareas pendientes: 0'), findsOneWidget);
      expect(
        find.text('¡Excelente! No tienes tareas pendientes.'),
        findsOneWidget,
      );
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    },
  );

  testWidgets(
    'create validates, rejects empty input and shows the new task with counters',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      when(() => api.fetchTasks()).thenAnswer((_) async => sampleJson());
      when(
        () => api.createTask(
          'Preparar demo',
          description: 'Repasar widgets',
          priority: 'Alta',
        ),
      ).thenAnswer(
        (_) async => {
          'id': 300,
          'userId': 2,
          'title': 'Preparar demo',
          'completed': false,
        },
      );

      await pumpApp(tester, api);
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Nueva tarea'), findsOneWidget);

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('El título es obligatorio'), findsOneWidget);
      expect(find.text('Tarea creada'), findsNothing);
      verifyNever(
        () => api.createTask(
          any(),
          description: any(named: 'description'),
          priority: any(named: 'priority'),
        ),
      );

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(titleField(), '  Preparar demo  ');
      await tester.enterText(descriptionField(), '  Repasar widgets  ');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alta').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      verify(
        () => api.createTask(
          'Preparar demo',
          description: 'Repasar widgets',
          priority: 'Alta',
        ),
      ).called(1);
      expect(find.text('TaskFlow'), findsOneWidget);
      expect(find.byType(TaskCard), findsNWidgets(3));
      final firstCard = tester.widget<TaskCard>(find.byType(TaskCard).first);
      expect(firstCard.task.title, 'Preparar demo');
      expect(firstCard.task.description, 'Repasar widgets');
      expect(firstCard.task.priority, 'Alta');
      expect(firstCard.task.completed, isFalse);
      expect(find.text('Tarea creada'), findsOneWidget);
      expect(find.text('Tareas pendientes: 2'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    },
  );

  testWidgets(
    'failed create keeps the form open and leaves list and counters intact',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      when(() => api.fetchTasks()).thenAnswer((_) async => sampleJson());
      when(
        () =>
            api.createTask('Tarea fallida', description: '', priority: 'Media'),
      ).thenAnswer(
        (_) async => throw const TaskFailure(
          'La API respondió con HTTP 500.',
          kind: TaskFailureKind.server,
        ),
      );

      await pumpApp(tester, api);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(titleField(), 'Tarea fallida');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Nueva tarea'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('La API respondió con HTTP 500.'), findsOneWidget);
      expect(find.text('Tarea creada'), findsNothing);
      verify(
        () =>
            api.createTask('Tarea fallida', description: '', priority: 'Media'),
      ).called(1);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Tarea fallida'), findsNothing);
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    },
  );

  testWidgets(
    'load error shows the failure message and Reintentar reloads tasks',
    (WidgetTester tester) async {
      final api = MockTaskApiService();
      var calls = 0;
      when(() => api.fetchTasks()).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          throw const TaskFailure(
            'Revisa tu conexión a internet.',
            kind: TaskFailureKind.network,
          );
        }
        return sampleJson();
      });

      await pumpApp(tester, api);

      expect(find.text('Revisa tu conexión a internet.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.byType(TaskCard), findsNothing);
      expect(find.text('Tareas pendientes: 1'), findsNothing);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Revisa tu conexión a internet.'), findsNothing);
      expect(find.text('Reintentar'), findsNothing);
      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
      verify(() => api.fetchTasks()).called(2);
    },
  );
}
