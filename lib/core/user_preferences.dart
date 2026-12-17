import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small, non-sensitive user preferences stored locally on the device.
abstract interface class UserPreferences {
  static const String defaultName = 'Estudiante';
  static const ThemeMode defaultThemeMode = ThemeMode.system;

  Future<String> readName();

  Future<void> saveName(String name);

  Future<ThemeMode> readThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}

class SharedPreferencesUserPreferences implements UserPreferences {
  SharedPreferencesUserPreferences(this._preferences);

  static const String nameKey = 'user_name';
  static const String themeKey = 'theme_mode';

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
}
