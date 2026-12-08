import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalPrefsService {
  LocalPrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const _kThemeMode = 'zapira_theme_mode';
  static const _kLocale = 'zapira_locale';
  static const _kGridView = 'zapira_attendance_grid_view';
  static const _kLastGroupId = 'zapira_last_group_id';

  ThemeMode getThemeMode() {
    final raw = _prefs.getString(_kThemeMode);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(_kThemeMode, raw);
  }

  Locale getLocale() {
    final code = _prefs.getString(_kLocale) ?? 'ar';
    return Locale(code == 'en' ? 'en' : 'ar');
  }

  Future<void> setLocale(Locale locale) async {
    await _prefs.setString(_kLocale, locale.languageCode);
  }

  bool getIsGridView() => _prefs.getBool(_kGridView) ?? false;

  Future<void> setIsGridView(bool value) async {
    await _prefs.setBool(_kGridView, value);
  }

  String? getLastGroupId() => _prefs.getString(_kLastGroupId);

  Future<void> setLastGroupId(String? groupId) async {
    if (groupId == null) {
      await _prefs.remove(_kLastGroupId);
    } else {
      await _prefs.setString(_kLastGroupId, groupId);
    }
  }
}
