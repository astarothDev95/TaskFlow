import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/settings_screen.dart';
import '../core/user_preferences_controller.dart';
import '../features/tasks/view/task_detail_screen.dart';
import '../features/tasks/view/task_form_screen.dart';
import '../features/tasks/view/task_list_screen.dart';

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key});

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const TaskListScreen()),
        GoRoute(
          path: '/new',
          builder: (context, state) => const TaskFormScreen(),
        ),
        GoRoute(
          path: '/task/:id',
          builder: (context, state) =>
              TaskDetailScreen(taskId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/task/:id/edit',
          builder: (context, state) =>
              TaskFormScreen(taskId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<UserPreferencesController>();
    return MaterialApp.router(
      title: 'TaskFlow',
      theme: appTheme,
      darkTheme: darkAppTheme,
      themeMode: preferences.themeMode,
      routerConfig: _router,
    );
  }
}
