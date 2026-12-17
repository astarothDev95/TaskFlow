import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/core/user_preferences_controller.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/viewmodel/task_list_viewmodel.dart';

class InMemoryUserPreferences implements UserPreferences {
  InMemoryUserPreferences({
    this.name = UserPreferences.defaultName,
    this.themeMode = UserPreferences.defaultThemeMode,
  });

  String name;
  ThemeMode themeMode;

  @override
  Future<String> readName() async => name;

  @override
  Future<void> saveName(String value) async {
    name = value.trim();
  }

  @override
  Future<ThemeMode> readThemeMode() async => themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    themeMode = mode;
  }
}

Widget buildTestApp(
  TaskApiService api, {
  UserPreferencesController? preferences,
}) {
  final preferencesController =
      preferences ?? UserPreferencesController(InMemoryUserPreferences());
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
      ChangeNotifierProvider<UserPreferencesController>.value(
        value: preferencesController,
      ),
    ],
    child: const TaskFlowApp(),
  );
}
