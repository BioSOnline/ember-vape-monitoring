import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themePrefKey = 'theme_mode_dark';

  ThemeMode _themeMode = ThemeMode.dark;

  ThemeProvider({bool loadOnInit = true}) {
    if (loadOnInit) {
      unawaited(loadSavedTheme());
    }
  }

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_themePrefKey);
      if (isDark != null) {
        final savedMode = isDark ? ThemeMode.dark : ThemeMode.light;
        if (_themeMode != savedMode) {
          _themeMode = savedMode;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    unawaited(_saveTheme());
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
    unawaited(_saveTheme());
  }

  Future<void> _saveTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themePrefKey, _themeMode == ThemeMode.dark);
    } catch (_) {}
  }
}
