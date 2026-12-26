import 'package:shared_preferences/shared_preferences.dart';

/// User-controlled appearance preference.
enum AppThemePreference {
  system,
  light,
  dark;

  String get label => switch (this) {
        AppThemePreference.system => 'System',
        AppThemePreference.light => 'Light',
        AppThemePreference.dark => 'Dark',
      };
}

/// Abstract preferences contract for clean unit testing.
abstract class PreferencesRepository {
  Future<bool> getMoveCompletedToSection();
  Future<void> setMoveCompletedToSection(bool value);

  Future<bool> getCompletedExpanded();
  Future<void> setCompletedExpanded(bool value);

  Future<AppThemePreference> getThemePreference();
  Future<void> setThemePreference(AppThemePreference value);
}

/// Lightweight local key-value store backed by `SharedPreferences`.
class PreferencesStore implements PreferencesRepository {
  static const String _keyMoveCompleted = 'move_completed_to_section';
  static const String _keyCompletedExpanded = 'completed_section_expanded';
  static const String _keyThemePref = 'app_theme_preference';

  @override
  Future<bool> getMoveCompletedToSection() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyMoveCompleted) ?? true;
  }

  @override
  Future<void> setMoveCompletedToSection(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyMoveCompleted, value);
  }

  @override
  Future<bool> getCompletedExpanded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyCompletedExpanded) ?? true;
  }

  @override
  Future<void> setCompletedExpanded(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyCompletedExpanded, value);
  }

  @override
  Future<AppThemePreference> getThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyThemePref);
    return AppThemePreference.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => AppThemePreference.system,
    );
  }

  @override
  Future<void> setThemePreference(AppThemePreference value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemePref, value.name);
  }
}
