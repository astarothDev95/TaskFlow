import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/core/user_preferences_controller.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/view/task_card.dart';
import 'package:taskflow/features/tasks/view/task_list_screen.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

import 'support/test_app.dart';

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.tasks);

  List<Task> tasks;
  int getTasksCalls = 0;

  @override
  Future<List<Task>> getTasks() async {
    getTasksCalls++;
    return tasks;
  }

  @override
  Future<Task> createTask(
    String title, {
    String description = '',
    String priority = 'Media',
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> updateTask(Task task) async {}

  @override
  Future<void> deleteTask(int id) async {}
}

class FakeTaskApiService extends TaskApiService {
  FakeTaskApiService(this.onFetch);

  Future<List<Map<String, dynamic>>> Function() onFetch;

  @override
  Future<List<Map<String, dynamic>>> fetchTasks() => onFetch();

  @override
  Future<void> updateTask(Task task) async {}

  @override
  Future<void> deleteTask(int id) async {}
}

const sampleTasks = [
  Task(
    id: 1,
    title: 'Estudiar Flutter',
    description: 'Repasar widgets',
    priority: 'Alta',
  ),
  Task(
    id: 2,
    title: 'Preparar la entrega',
    description: 'Revisar checklist',
    priority: 'Media',
    completed: true,
  ),
  Task(id: 3, title: 'Hacer la compra', priority: 'Baja'),
];

List<Map<String, dynamic>> sampleJson() => [
  {
    'id': 1,
    'userId': 1,
    'title': 'Estudiar Flutter',
    'description': 'Repasar widgets',
    'priority': 'Alta',
    'completed': false,
  },
  {
    'id': 2,
    'userId': 1,
    'title': 'Preparar la entrega',
    'description': 'Revisar checklist',
    'priority': 'Media',
    'completed': true,
  },
  {
    'id': 3,
    'userId': 1,
    'title': 'Hacer la compra',
    'description': '',
    'priority': 'Baja',
    'completed': false,
  },
];

Finder searchField() =>
    find.widgetWithText(TextField, 'Buscar por título o descripción');

Finder statusChip(String label) => find.widgetWithText(ChoiceChip, label);

Future<void> pumpApp(
  WidgetTester tester, {
  required FakeTaskApiService api,
  required InMemoryUserPreferences storage,
}) async {
  await tester.pumpWidget(buildTestApp(api, storage: storage));
  await tester.pumpAndSettle();
}

void main() {
  group('TaskListViewModel search and filters', () {
    late InMemoryUserPreferences storage;
    late TaskListViewModel viewModel;

    setUp(() async {
      storage = InMemoryUserPreferences();
      viewModel = TaskListViewModel(
        FakeTaskRepository(List.of(sampleTasks)),
        storage,
      );
      await viewModel.load();
    });

    test('visibleTasks keeps every task without filters', () {
      expect(viewModel.tasks, hasLength(3));
      expect(viewModel.visibleTasks.map((task) => task.id), [1, 2, 3]);
      expect(viewModel.query, '');
      expect(viewModel.statusFilter, TaskStatusFilter.all);
    });

    test('query filters title case-insensitively and trims spaces', () async {
      await viewModel.setQuery('  estudiar  ');

      expect(viewModel.visibleTasks.map((task) => task.id), [1]);
      expect(viewModel.tasks, hasLength(3));
    });

    test('query filters description case-insensitively', () async {
      await viewModel.setQuery('CHECKLIST');

      expect(viewModel.visibleTasks.map((task) => task.id), [2]);
    });

    test(
      'status filter shows pending and completed tasks separately',
      () async {
        await viewModel.setStatusFilter(TaskStatusFilter.pending);
        expect(viewModel.visibleTasks.map((task) => task.id), [1, 3]);

        await viewModel.setStatusFilter(TaskStatusFilter.completed);
        expect(viewModel.visibleTasks.map((task) => task.id), [2]);
      },
    );

    test('query and status filter combine in visibleTasks', () async {
      await viewModel.setQuery('a');
      await viewModel.setStatusFilter(TaskStatusFilter.completed);

      expect(viewModel.visibleTasks.map((task) => task.id), [2]);
    });

    test(
      'counters keep reflecting the full task list while filtered',
      () async {
        await viewModel.setQuery('estudiar');

        expect(viewModel.visibleTasks, hasLength(1));
        expect(viewModel.pendingCount, 2);
        expect(viewModel.tasks, hasLength(3));
      },
    );

    test(
      'clearFilters resets query and status and restores all tasks',
      () async {
        await viewModel.setQuery('estudiar');
        await viewModel.setStatusFilter(TaskStatusFilter.completed);
        expect(viewModel.visibleTasks, isEmpty);

        await viewModel.clearFilters();

        expect(viewModel.query, '');
        expect(viewModel.statusFilter, TaskStatusFilter.all);
        expect(viewModel.visibleTasks, hasLength(3));
      },
    );

    test(
      'filters persist through preferences and restore on a new model',
      () async {
        await viewModel.setQuery('checklist');
        await viewModel.setStatusFilter(TaskStatusFilter.completed);

        expect(storage.taskQuery, 'checklist');
        expect(storage.taskStatusFilter, TaskStatusFilter.completed);

        final restored = TaskListViewModel(
          FakeTaskRepository(List.of(sampleTasks)),
          storage,
        );
        await restored.restoreFilters();
        await restored.load();

        expect(restored.query, 'checklist');
        expect(restored.statusFilter, TaskStatusFilter.completed);
        expect(restored.visibleTasks.map((task) => task.id), [2]);
      },
    );

    test('clearFilters persists the cleared filters', () async {
      await viewModel.setQuery('estudiar');
      await viewModel.setStatusFilter(TaskStatusFilter.pending);
      await viewModel.clearFilters();

      final restored = TaskListViewModel(
        FakeTaskRepository(List.of(sampleTasks)),
        storage,
      );
      await restored.restoreFilters();

      expect(restored.query, '');
      expect(restored.statusFilter, TaskStatusFilter.all);
    });
  });

  group('TaskListScreen search and filter UI', () {
    testWidgets('filters by title/description and keeps summary counters', (
      WidgetTester tester,
    ) async {
      final storage = InMemoryUserPreferences();
      final api = FakeTaskApiService(() async => sampleJson());

      await pumpApp(tester, api: api, storage: storage);
      expect(find.byType(TaskCard), findsNWidgets(3));
      expect(find.text('Tareas pendientes: 2'), findsOneWidget);

      await tester.enterText(searchField(), 'checklist');
      await tester.pumpAndSettle();

      expect(find.byType(TaskCard), findsOneWidget);
      expect(find.text('Preparar la entrega'), findsOneWidget);
      expect(find.text('Tareas pendientes: 2'), findsOneWidget);
      expect(find.text('Completadas hoy: 0 de 5'), findsOneWidget);
    });

    testWidgets('status chips filter completed and pending tasks', (
      WidgetTester tester,
    ) async {
      final storage = InMemoryUserPreferences();
      final api = FakeTaskApiService(() async => sampleJson());

      await pumpApp(tester, api: api, storage: storage);

      await tester.tap(statusChip('Completadas'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard), findsOneWidget);
      expect(find.text('Preparar la entrega'), findsOneWidget);

      await tester.tap(statusChip('Pendientes'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard), findsNWidgets(2));
      expect(find.text('Estudiar Flutter'), findsOneWidget);
      expect(find.text('Hacer la compra'), findsOneWidget);
    });

    testWidgets(
      'zero matches shows the dedicated no-results message and clear restores list',
      (WidgetTester tester) async {
        final storage = InMemoryUserPreferences();
        final api = FakeTaskApiService(() async => sampleJson());

        await pumpApp(tester, api: api, storage: storage);

        await tester.enterText(searchField(), 'zzz');
        await tester.tap(statusChip('Completadas'));
        await tester.pumpAndSettle();

        expect(
          find.text('No hay resultados para estos filtros.'),
          findsOneWidget,
        );
        expect(find.text('No hay tareas'), findsNothing);
        expect(find.text('Reintentar'), findsNothing);
        expect(find.byType(TaskCard), findsNothing);

        await tester.tap(find.text('Limpiar filtros'));
        await tester.pumpAndSettle();

        expect(
          find.text('No hay resultados para estos filtros.'),
          findsNothing,
        );
        expect(find.byType(TaskCard), findsNWidgets(3));
        expect(
          tester.widget<TextField>(searchField()).controller?.text,
          isEmpty,
        );
        expect(tester.widget<ChoiceChip>(statusChip('Todas')).selected, isTrue);
      },
    );

    testWidgets('empty API state stays distinct from no-results state', (
      WidgetTester tester,
    ) async {
      final storage = InMemoryUserPreferences();
      final api = FakeTaskApiService(() async => []);

      await pumpApp(tester, api: api, storage: storage);

      expect(find.text('No hay tareas'), findsOneWidget);
      expect(find.text('No hay resultados para estos filtros.'), findsNothing);
      expect(searchField(), findsNothing);
    });

    testWidgets('restores the last persisted filter on restart', (
      WidgetTester tester,
    ) async {
      final storage = InMemoryUserPreferences();
      final api = FakeTaskApiService(() async => sampleJson());

      await pumpApp(tester, api: api, storage: storage);
      await tester.enterText(searchField(), 'repasar');
      await tester.tap(statusChip('Pendientes'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(tester, api: api, storage: storage);

      expect(
        tester.widget<TextField>(searchField()).controller?.text,
        'repasar',
      );
      expect(
        tester.widget<ChoiceChip>(statusChip('Pendientes')).selected,
        isTrue,
      );
      expect(find.byType(TaskCard), findsOneWidget);
      expect(find.text('Estudiar Flutter'), findsOneWidget);
    });

    testWidgets(
      'icon buttons and filter controls have accessible labels and 48dp targets',
      (WidgetTester tester) async {
        final storage = InMemoryUserPreferences();
        final api = FakeTaskApiService(() async => sampleJson());

        await pumpApp(tester, api: api, storage: storage);

        expect(find.byTooltip('Actualizar tareas'), findsOneWidget);
        expect(find.byTooltip('Configuración'), findsOneWidget);
        expect(find.byTooltip('Marcar como completada'), findsNWidgets(2));
        expect(find.byTooltip('Marcar como pendiente'), findsOneWidget);

        for (final finder in [
          find.byTooltip('Actualizar tareas'),
          find.byTooltip('Configuración'),
          find.widgetWithText(TextButton, 'Limpiar filtros'),
          statusChip('Todas'),
        ]) {
          final size = tester.getSize(finder);
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
      },
    );

    testWidgets(
      'large text scaling renders controls and list without overflow',
      (WidgetTester tester) async {
        final storage = InMemoryUserPreferences();
        final viewModel = TaskListViewModel(
          FakeTaskRepository(List.of(sampleTasks)),
          storage,
        );
        await viewModel.load();

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: MultiProvider(
                providers: [
                  ChangeNotifierProvider<TaskListViewModel>.value(
                    value: viewModel,
                  ),
                  ChangeNotifierProvider<UserPreferencesController>(
                    create: (_) =>
                        UserPreferencesController(InMemoryUserPreferences()),
                  ),
                ],
                child: const TaskListScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Buscar por título o descripción'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(TaskCard), findsWidgets);
      },
    );
  });
}
