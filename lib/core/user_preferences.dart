import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TaskStatusFilter { all, pending, completed }

/// Small, non-sensitive user preferences stored locally on the device.
abstract interface class UserPreferences {
  static const String defaultName = 'Estudiante';
  static const ThemeMode defaultThemeMode = ThemeMode.system;
  static const TaskStatusFilter defaultTaskStatusFilter = TaskStatusFilter.all;

  Future<String> readName();

  Future<void> saveName(String name);

  Future<ThemeMode> readThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);

  Future<String> readTaskQuery();

  Future<void> saveTaskQuery(String query);

  Future<TaskStatusFilter> readTaskStatusFilter();

  Future<void> saveTaskStatusFilter(TaskStatusFilter filter);
}

class SharedPreferencesUserPreferences implements UserPreferences {
  SharedPreferencesUserPreferences(this._preferences);

  static const String nameKey = 'user_name';
  static const String themeKey = 'theme_mode';
  static const String taskQueryKey = 'task_filter_query';
  static const String taskStatusKey = 'task_filter_status';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String> readName() async {
    final stored = await _preferences.getString(nameKey);
    final trimmed = stored?.trim() ?? '';
    return trimmed.isEmpty ? UserPreferences.defaultName : trimmed;
  }

  @override
  Future<void> saveName(String name) async {
    await _preferences.setString(nameKey, name.trim());
  }

  @override
  Future<ThemeMode> readThemeMode() async {
    final stored = await _preferences.getString(themeKey);
    return switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => UserPreferences.defaultThemeMode,
    };
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _preferences.setString(themeKey, value);
  }

  @override
  Future<String> readTaskQuery() async {
    return await _preferences.getString(taskQueryKey) ?? '';
  }

  @override
  Future<void> saveTaskQuery(String query) async {
    await _preferences.setString(taskQueryKey, query);
  }

  @override
  Future<TaskStatusFilter> readTaskStatusFilter() async {
    final stored = await _preferences.getString(taskStatusKey);
    return switch (stored) {
      'pending' => TaskStatusFilter.pending,
      'completed' => TaskStatusFilter.completed,
      _ => UserPreferences.defaultTaskStatusFilter,
    };
  }

  @override
  Future<void> saveTaskStatusFilter(TaskStatusFilter filter) async {
    final value = switch (filter) {
      TaskStatusFilter.pending => 'pending',
      TaskStatusFilter.completed => 'completed',
      TaskStatusFilter.all => 'all',
    };
    await _preferences.setString(taskStatusKey, value);
  }
}
