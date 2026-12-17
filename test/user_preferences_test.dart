import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/core/user_preferences_controller.dart';

SharedPreferencesUserPreferences createPreferences([
  Map<String, Object> values = const {},
]) {
  SharedPreferences.setMockInitialValues(values);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
  return SharedPreferencesUserPreferences(SharedPreferencesAsync());
}

void main() {
  test(
    'returns default name and system theme when nothing is stored',
    () async {
      final preferences = createPreferences();

      expect(await preferences.readName(), 'Estudiante');
      expect(await preferences.readThemeMode(), ThemeMode.system);
      expect(await preferences.readTaskQuery(), '');
      expect(await preferences.readTaskStatusFilter(), TaskStatusFilter.all);
    },
  );

  test('saves and reads the last task filter for a new instance', () async {
    final preferences = createPreferences();

    await preferences.saveTaskQuery('  estudiar  ');
    await preferences.saveTaskStatusFilter(TaskStatusFilter.completed);

    final reopened = SharedPreferencesUserPreferences(SharedPreferencesAsync());
    expect(await reopened.readTaskQuery(), '  estudiar  ');
    expect(await reopened.readTaskStatusFilter(), TaskStatusFilter.completed);
  });

  test('unknown stored task filter falls back to all', () async {
    final preferences = createPreferences({'task_filter_status': 'archived'});

    expect(await preferences.readTaskStatusFilter(), TaskStatusFilter.all);
  });

  test('reads stored name and theme values', () async {
    final preferences = createPreferences({
      'user_name': 'Ana',
      'theme_mode': 'dark',
    });

    expect(await preferences.readName(), 'Ana');
    expect(await preferences.readThemeMode(), ThemeMode.dark);
  });

  test(
    'saves trimmed name and keeps it for a new preferences instance',
    () async {
      final preferences = createPreferences();

      await preferences.saveName('  Lucía  ');

      expect(await preferences.readName(), 'Lucía');
      final reopened = SharedPreferencesUserPreferences(
        SharedPreferencesAsync(),
      );
      expect(await reopened.readName(), 'Lucía');
    },
  );

  test(
    'saves each theme mode and falls back to system on unknown values',
    () async {
      final preferences = createPreferences();

      await preferences.saveThemeMode(ThemeMode.light);
      expect(await preferences.readThemeMode(), ThemeMode.light);

      await preferences.saveThemeMode(ThemeMode.dark);
      expect(await preferences.readThemeMode(), ThemeMode.dark);

      await preferences.saveThemeMode(ThemeMode.system);
      expect(await preferences.readThemeMode(), ThemeMode.system);

      final unknown = createPreferences({'theme_mode': 'sepia'});
      expect(await unknown.readThemeMode(), ThemeMode.system);
    },
  );

  test('controller loads stored preferences on startup', () async {
    final controller = UserPreferencesController(
      createPreferences({'user_name': 'Ana', 'theme_mode': 'light'}),
    );

    await controller.load();

    expect(controller.name, 'Ana');
    expect(controller.themeMode, ThemeMode.light);
  });

  test(
    'controller updates name and theme, notifies and ignores blank names',
    () async {
      final preferences = createPreferences();
      final controller = UserPreferencesController(preferences);
      await controller.load();
      var notifications = 0;
      controller.addListener(() => notifications++);

      expect(await controller.updateName('  Lucía  '), isTrue);
      expect(controller.name, 'Lucía');
      expect(notifications, 1);
      await controller.updateThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);
      expect(notifications, 2);

      expect(await controller.updateName('   '), isFalse);
      expect(controller.name, 'Lucía');
      expect(notifications, 2);
      expect(await preferences.readName(), 'Lucía');
      expect(await preferences.readThemeMode(), ThemeMode.dark);
    },
  );
}
