import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

import 'support/test_app.dart';

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService({
    this.onFetch,
    this.onCreate,
    this.onUpdate,
    this.onDelete,
  });

  Future<List<Map<String, dynamic>>> Function()? onFetch;
  Future<Map<String, dynamic>> Function(String title)? onCreate;
  Future<void> Function(Task task)? onUpdate;
  Future<void> Function(int id)? onDelete;

  int createCalls = 0;
  final List<Task> updatedTasks = [];
  final List<int> deletedIds = [];

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() async =>
      onFetch != null ? onFetch!() : [];

  @override
  Future<Map<String, dynamic>> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    createCalls++;
    if (onCreate == null) {
      throw StateError('createTask was not expected in this test');
    }
    return onCreate!(title);
  }

  @override
  Future<void> updateTask(Task task) async {
    updatedTasks.add(task);
    if (onUpdate != null) {
      await onUpdate!(task);
    }
  }

  @override
  Future<void> deleteTask(int id) async {
    deletedIds.add(id);
    if (onDelete != null) {
      await onDelete!(id);
    }
  }
}

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.initialTasks);

  List<Task> initialTasks;
  final List<Task> updatedTasks = [];
  final List<int> deletedIds = [];
  int createCalls = 0;
  bool failUpdate = false;
  bool failDelete = false;

  @override
  Future<List<Task>> getTasks() async => initialTasks;

  @override
  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    createCalls++;
    return Task(
      id: 201,
      title: title,
      description: description,
      priority: priority,
      userId: TaskApiService.userId,
    );
  }

  @override
  Future<void> updateTask(Task task) async {
    if (failUpdate) {
      throw Exception('network down');
    }
    updatedTasks.add(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    if (failDelete) {
      throw Exception('network down');
    }
    deletedIds.add(id);
  }
}

List<Map<String, dynamic>> sampleJson() => [
  {
    'id': 1,
    'userId': 1,
    'title': 'Estudiar Flutter',
    'description': 'Repasar widgets',
    'priority': 'Alta',
    'completed': false,
  },
  {'id': 2, 'userId': 1, 'title': 'Preparar la entrega', 'completed': true},
  {'id': 3, 'userId': 1, 'title': 'Hacer la compra', 'completed': false},
];

Future<void> pumpSampleApp(WidgetTester tester, FakeTaskApiService api) async {
  await tester.pumpWidget(buildTestApp(api));
  await tester.pumpAndSettle();
}

Future<void> openTask(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

Future<void> openEditForm(WidgetTester tester) async {
  await tester.tap(find.text('Editar tarea'));
  await tester.pumpAndSettle();
}

Finder titleField() => find.widgetWithText(TextFormField, 'Título');
Finder descriptionField() => find.widgetWithText(TextFormField, 'Descripción');

void main() {
  group('TaskListViewModel CRUD operations', () {
    test(
      'updateTask replaces the task after the repository succeeds',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        final repository = FakeTaskRepository([original]);
        final viewModel = TaskListViewModel(repository);
        await viewModel.load();

        final updated = original.copyWith(title: 'Estudiar Provider');
        final ok = await viewModel.updateTask(updated);

        expect(ok, isTrue);
        expect(repository.updatedTasks.single.title, 'Estudiar Provider');
        expect(viewModel.tasks.single.title, 'Estudiar Provider');
        expect(viewModel.isSaving, isFalse);
        expect(viewModel.errorMessage, isNull);
      },
    );

    test(
      'updateTask failure keeps the list unchanged and sets error',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        final repository = FakeTaskRepository([original])..failUpdate = true;
        final viewModel = TaskListViewModel(repository);
        await viewModel.load();

        final ok = await viewModel.updateTask(
          original.copyWith(title: 'Otro título'),
        );

        expect(ok, isFalse);
        expect(viewModel.tasks.single.title, 'Estudiar Flutter');
        expect(viewModel.errorMessage, 'No se pudo actualizar la tarea');
        expect(viewModel.isSaving, isFalse);
      },
    );

    test(
      'toggle persists completed through updateTask and updates summary',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        final repository = FakeTaskRepository([original]);
        final viewModel = TaskListViewModel(repository);
        await viewModel.load();

        final ok = await viewModel.toggle(1);

        expect(ok, isTrue);
        expect(repository.updatedTasks.single.completed, isTrue);
        expect(viewModel.tasks.single.completed, isTrue);
        expect(viewModel.completedToday, 1);
        expect(viewModel.pendingCount, 0);
      },
    );

    test('toggle failure leaves completion and summary unchanged', () async {
      const original = Task(id: 1, title: 'Estudiar Flutter');
      final repository = FakeTaskRepository([original])..failUpdate = true;
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.toggle(1);

      expect(ok, isFalse);
      expect(viewModel.tasks.single.completed, isFalse);
      expect(viewModel.completedToday, 0);
      expect(viewModel.pendingCount, 1);
      expect(viewModel.errorMessage, 'No se pudo actualizar la tarea');
    });

    test('deleteTask removes the task after the repository succeeds', () async {
      const first = Task(id: 1, title: 'Estudiar Flutter');
      const second = Task(id: 2, title: 'Hacer la compra');
      final repository = FakeTaskRepository([first, second]);
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.deleteTask(1);

      expect(ok, isTrue);
      expect(repository.deletedIds, [1]);
      expect(viewModel.tasks.single.id, 2);
      expect(viewModel.status, TaskListStatus.loaded);
      expect(viewModel.errorMessage, isNull);
    });

    test('deleting the last task moves the list to empty', () async {
      final repository = FakeTaskRepository([
        const Task(id: 1, title: 'Estudiar Flutter'),
      ]);
      final viewModel = TaskListViewModel(repository);
      await viewModel.load();

      final ok = await viewModel.deleteTask(1);

      expect(ok, isTrue);
      expect(viewModel.tasks, isEmpty);
      expect(viewModel.status, TaskListStatus.empty);
    });

    test(
      'deleteTask failure keeps the list unchanged and sets error',
      () async {
        const original = Task(id: 1, title: 'Estudiar Flutter');
        final repository = FakeTaskRepository([original])..failDelete = true;
        final viewModel = TaskListViewModel(repository);
        await viewModel.load();

        final ok = await viewModel.deleteTask(1);

        expect(ok, isFalse);
        expect(viewModel.tasks.single.id, 1);
        expect(viewModel.errorMessage, 'No se pudo eliminar la tarea');
      },
    );

    test(
      'locally created tasks edit, toggle and delete without server calls',
      () async {
        final repository = FakeTaskRepository([]);
        final viewModel = TaskListViewModel(repository);
        await viewModel.load();

        expect(await viewModel.addTask('Tarea local'), isTrue);
        final local = viewModel.tasks.single;
        expect(repository.createCalls, 1);

        final updated = local.copyWith(title: 'Tarea local editada');
        expect(await viewModel.updateTask(updated), isTrue);
        expect(await viewModel.toggle(local.id), isTrue);
        expect(viewModel.tasks.single.title, 'Tarea local editada');
        expect(viewModel.tasks.single.completed, isTrue);

        expect(await viewModel.deleteTask(local.id), isTrue);

        expect(repository.updatedTasks, isEmpty);
        expect(repository.deletedIds, isEmpty);
        expect(viewModel.tasks, isEmpty);
      },
    );
  });

  group('Task CRUD UI', () {
    testWidgets(
      'edit form is prefilled, validates and updates detail and list',
      (WidgetTester tester) async {
        final api = FakeTaskApiService(onFetch: () async => sampleJson());
        await pumpSampleApp(tester, api);
        await openTask(tester, 'Estudiar Flutter');

        await openEditForm(tester);

        expect(find.text('Editar tarea'), findsOneWidget);
        expect(find.text('Estudiar Flutter'), findsOneWidget);
        expect(find.text('Repasar widgets'), findsOneWidget);
        expect(find.text('Alta'), findsOneWidget);

        await tester.enterText(titleField(), '  Estudiar Provider  ');
        await tester.enterText(descriptionField(), '  Repasar MVVM  ');
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Baja').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        expect(api.updatedTasks, hasLength(1));
        final updated = api.updatedTasks.single;
        expect(updated.id, 1);
        expect(updated.title, 'Estudiar Provider');
        expect(updated.description, 'Repasar MVVM');
        expect(updated.priority, 'Baja');
        expect(updated.completed, isFalse);

        expect(find.text('Detalle de tarea'), findsOneWidget);
        expect(find.text('Estudiar Provider'), findsOneWidget);
        expect(find.text('Repasar MVVM'), findsOneWidget);
        expect(find.text('Prioridad: Baja'), findsOneWidget);
        expect(find.text('Tarea actualizada'), findsOneWidget);

        await tester.tap(find.text('Volver al listado'));
        await tester.pumpAndSettle();

        final card = tester.widget<TaskCard>(find.byKey(const ValueKey(1)));
        expect(card.task.title, 'Estudiar Provider');
        expect(card.task.description, 'Repasar MVVM');
        expect(card.task.priority, 'Baja');
      },
    );

    testWidgets(
      'edit form validates title and does not update on invalid input',
      (WidgetTester tester) async {
        final api = FakeTaskApiService(onFetch: () async => sampleJson());
        await pumpSampleApp(tester, api);
        await openTask(tester, 'Estudiar Flutter');
        await openEditForm(tester);

        await tester.enterText(titleField(), '');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();
        expect(find.text('El título es obligatorio'), findsOneWidget);

        await tester.enterText(titleField(), 'ab');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();
        expect(find.text('Mínimo 3 caracteres'), findsOneWidget);
        expect(api.updatedTasks, isEmpty);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.text('Detalle de tarea'), findsOneWidget);
        expect(api.updatedTasks, isEmpty);
      },
    );

    testWidgets('failed edit keeps detail unchanged and shows error SnackBar', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onUpdate: (_) async => throw Exception('network down'),
      );
      await pumpSampleApp(tester, api);
      await openTask(tester, 'Estudiar Flutter');
      await openEditForm(tester);

      await tester.enterText(titleField(), 'Título fallido');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Editar tarea'), findsOneWidget);
      expect(find.text('No se pudo actualizar la tarea'), findsOneWidget);
      expect(find.text('Tarea actualizada'), findsNothing);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
    });

    testWidgets('toggling from list persists completion through updateTask', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(onFetch: () async => sampleJson());
      await pumpSampleApp(tester, api);

      final firstCard = find.byType(TaskCard).first;
      final toggle = find.descendant(
        of: firstCard,
        matching: find.byType(IconButton),
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(api.updatedTasks, hasLength(1));
      expect(api.updatedTasks.single.id, 1);
      expect(api.updatedTasks.single.completed, isTrue);
      expect(
        find.descendant(
          of: firstCard,
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
      expect(find.text('Completadas hoy: 1 de 5'), findsOneWidget);
      expect(find.text('Tarea actualizada'), findsOneWidget);
    });

    testWidgets('failed toggle keeps list state and shows error SnackBar', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => sampleJson(),
        onUpdate: (_) async => throw Exception('network down'),
      );
      await pumpSampleApp(tester, api);

      final firstCard = find.byType(TaskCard).first;
      final toggle = find.descendant(
        of: firstCard,
        matching: find.byType(IconButton),
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: firstCard,
          matching: find.byIcon(Icons.radio_button_unchecked),
        ),
        findsOneWidget,
      );
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
      expect(find.text('No se pudo actualizar la tarea'), findsOneWidget);
    });

    testWidgets('delete asks for confirmation and Cancelar keeps the task', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(onFetch: () async => sampleJson());
      await pumpSampleApp(tester, api);
      await openTask(tester, 'Estudiar Flutter');

      await tester.tap(find.text('Eliminar tarea'));
      await tester.pumpAndSettle();

      expect(find.text('¿Eliminar esta tarea?'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Eliminar'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de tarea'), findsOneWidget);
      expect(api.deletedIds, isEmpty);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
    });

    testWidgets('confirmed delete removes the task and returns to the list', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(onFetch: () async => sampleJson());
      await pumpSampleApp(tester, api);
      await openTask(tester, 'Estudiar Flutter');

      await tester.tap(find.text('Eliminar tarea'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      expect(api.deletedIds, [1]);
      expect(find.text('TaskFlow'), findsOneWidget);
      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(TaskCard),
          matching: find.text('Estudiar Flutter'),
        ),
        findsNothing,
      );
      expect(find.text('Tarea eliminada'), findsOneWidget);
      expect(find.text('Tareas pendientes: 1'), findsOneWidget);
    });

    testWidgets(
      'failed delete keeps detail and list intact with error SnackBar',
      (WidgetTester tester) async {
        final api = FakeTaskApiService(
          onFetch: () async => sampleJson(),
          onDelete: (_) async => throw Exception('network down'),
        );
        await pumpSampleApp(tester, api);
        await openTask(tester, 'Estudiar Flutter');

        await tester.tap(find.text('Eliminar tarea'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Eliminar'));
        await tester.pumpAndSettle();

        expect(find.text('Detalle de tarea'), findsOneWidget);
        expect(find.text('Estudiar Flutter'), findsOneWidget);
        expect(find.text('No se pudo eliminar la tarea'), findsOneWidget);
        expect(find.text('Tarea eliminada'), findsNothing);

        await tester.tap(find.text('Volver al listado'));
        await tester.pumpAndSettle();
        expect(find.byType(TaskCard), findsNWidgets(3));
      },
    );

    testWidgets('locally created task edits and deletes without API writes', (
      WidgetTester tester,
    ) async {
      final api = FakeTaskApiService(
        onFetch: () async => [],
        onCreate: (title) async => {
          'id': 201,
          'userId': 1,
          'title': title,
          'completed': false,
        },
      );
      await pumpSampleApp(tester, api);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(titleField(), 'Tarea local');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      await openTask(tester, 'Tarea local');
      await openEditForm(tester);
      await tester.enterText(titleField(), 'Tarea local editada');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(api.updatedTasks, isEmpty);
      expect(find.text('Tarea local editada'), findsOneWidget);

      await tester.tap(find.text('Eliminar tarea'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      expect(api.deletedIds, isEmpty);
      expect(find.text('No hay tareas'), findsOneWidget);
      expect(find.text('Tarea eliminada'), findsOneWidget);
    });
  });
}
