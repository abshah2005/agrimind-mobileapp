import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Initialised in `main()` and injected with an override.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('sharedPreferencesProvider must be overridden in main().'),
);

/// Device-local, non-sensitive values only. Farm data lives on the backend; the session
/// token lives in secure storage (core/session/token_store.dart), never here.
class LocalPrefs {
  const LocalPrefs(this._prefs);
  final SharedPreferences _prefs;

  static const String _themeMode = 'theme_mode';
  static const String _selectedFieldId = 'selected_field_id';
  static const String _skipPrefix = 'irrigation_skipped_';
  static const String _pushAsked = 'push_permission_asked';

  ThemeMode get themeMode => switch (_prefs.getString(_themeMode)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  Future<void> setThemeMode(ThemeMode mode) => _prefs.setString(_themeMode, mode.name);

  /// The field the farmer last looked at, so the app reopens on it.
  int? get selectedFieldId => _prefs.getInt(_selectedFieldId);
  Future<void> setSelectedFieldId(int? id) =>
      id == null ? _prefs.remove(_selectedFieldId) : _prefs.setInt(_selectedFieldId, id);

  /// The `yyyy-MM-dd` day the farmer chose "Skip today" for a field's irrigation, if any.
  /// Device-only, like the web dashboard: the backend has no skip concept.
  String? irrigationSkippedOn(int fieldId) => _prefs.getString('$_skipPrefix$fieldId');
  Future<void> setIrrigationSkippedOn(int fieldId, String? day) =>
      day == null ? _prefs.remove('$_skipPrefix$fieldId') : _prefs.setString('$_skipPrefix$fieldId', day);

  /// The "Know when your field needs you" screen was shown (either answer): never ask again here.
  bool get pushPermissionAsked => _prefs.getBool(_pushAsked) ?? false;
  Future<void> setPushPermissionAsked() => _prefs.setBool(_pushAsked, true);
}

final localPrefsProvider = Provider<LocalPrefs>((ref) => LocalPrefs(ref.watch(sharedPreferencesProvider)));

/// Light / dark / follow the phone (the default, per the design).
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(localPrefsProvider).themeMode;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(localPrefsProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
