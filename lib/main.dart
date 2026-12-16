import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/taskflow_app.dart';
import 'features/tasks/data/task_api_service.dart';
import 'features/tasks/data/task_repository.dart';
import 'features/tasks/viewmodel/task_list_viewmodel.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<TaskApiService>(create: (_) => TaskApiService()),
        Provider<TaskRepository>(
          create: (context) => TaskRepository(context.read<TaskApiService>()),
        ),
        ChangeNotifierProvider<TaskListViewModel>(
          create: (context) =>
              TaskListViewModel(context.read<TaskRepository>())..load(),
        ),
      ],
      child: const TaskFlowApp(),
    ),
  );
}
