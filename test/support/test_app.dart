import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

Widget buildTestApp(TaskApiService api) {
  return MultiProvider(
    providers: [
      Provider<TaskApiService>.value(value: api),
      Provider<TaskRepository>(
        create: (context) => TaskRepository(context.read<TaskApiService>()),
      ),
      ChangeNotifierProvider<TaskListViewModel>(
        create: (context) =>
            TaskListViewModel(context.read<TaskRepository>())..load(),
      ),
    ],
    child: const TaskFlowApp(),
  );
}
