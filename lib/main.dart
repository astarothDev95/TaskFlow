import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/taskflow_app.dart';
import 'core/user_preferences.dart';
import 'core/user_preferences_controller.dart';
import 'features/tasks/data/task_api_service.dart';
import 'features/tasks/data/task_repository.dart';
import 'features/tasks/viewmodel/task_list_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = SharedPreferencesUserPreferences(
    SharedPreferencesAsync(),
  );
  final preferencesController = UserPreferencesController(preferences);
  await preferencesController.load();

  runApp(
    MultiProvider(
      providers: [
        Provider<UserPreferences>.value(value: preferences),
        ChangeNotifierProvider<UserPreferencesController>.value(
          value: preferencesController,
        ),
        Provider<TaskApiService>(create: (_) => TaskApiService()),
        Provider<TaskRepository>(
          create: (context) => TaskRepository(context.read<TaskApiService>()),
        ),
        ChangeNotifierProvider<TaskListViewModel>(
          create: (context) =>
              TaskListViewModel(context.read<TaskRepository>(), preferences)
                ..restoreFilters()
                ..load(),
        ),
      ],
      child: const TaskFlowApp(),
    ),
  );
}
