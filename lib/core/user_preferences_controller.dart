import 'package:flutter/material.dart';

import 'user_preferences.dart';

class UserPreferencesController extends ChangeNotifier {
  UserPreferencesController(this._preferences);

  final UserPreferences _preferences;

  String _name = UserPreferences.defaultName;
  ThemeMode _themeMode = UserPreferences.defaultThemeMode;

  String get name => _name;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    _name = await _preferences.readName();
    _themeMode = await _preferences.readThemeMode();
    notifyListeners();
  }

  Future<bool> updateName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    await _preferences.saveName(trimmed);
    _name = trimmed;
    notifyListeners();
    return true;
  }

  Future<void> updateThemeMode(ThemeMode mode) async {
    await _preferences.saveThemeMode(mode);
    _themeMode = mode;
    notifyListeners();
  }
}
