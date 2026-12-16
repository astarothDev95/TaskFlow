import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'features/tasks/data/task_api_service.dart';
import 'features/tasks/data/task_repository.dart';
import 'features/tasks/view/task_detail_screen.dart';
import 'features/tasks/view/task_form_screen.dart';
import 'features/tasks/view/task_list_screen.dart';
import 'features/tasks/viewmodel/task_list_viewmodel.dart';

void main() {
  runApp(TaskFlowApp(repository: TaskRepository(TaskApiService())));
}

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key, required this.repository});

  final TaskRepository repository;

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final TaskListViewModel _viewModel;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _viewModel = TaskListViewModel(widget.repository);
    _router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => TaskListScreen(viewModel: _viewModel),
        ),
        GoRoute(
          path: '/new',
          builder: (context, state) => TaskFormScreen(viewModel: _viewModel),
        ),
        GoRoute(
          path: '/task/:id',
          builder: (context, state) => TaskDetailScreen(
            viewModel: _viewModel,
            taskId: state.pathParameters['id']!,
          ),
        ),
      ],
    );
    _viewModel.load();
  }

  @override
  void dispose() {
    _router.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TaskFlow',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}
