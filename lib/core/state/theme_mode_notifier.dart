import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _keyThemeMode = 'theme_mode';

/// Notificador global do tema (light/dark). Persistido em SharedPreferences.
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

/// Carrega o tema salvo. Chamar no main() antes de runApp.
Future<void> initThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_keyThemeMode);
    if (index != null && index >= 0 && index <= 2) {
      themeModeNotifier.value = ThemeMode.values[index];
    }
  } catch (_) {}
}

/// Alterna entre light e dark e persiste.
void toggleThemeMode() {
  themeModeNotifier.value = themeModeNotifier.value == ThemeMode.light
      ? ThemeMode.dark
      : ThemeMode.light;
  _save();
}

Future<void> _save() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeMode, themeModeNotifier.value.index);
  } catch (_) {}
}
