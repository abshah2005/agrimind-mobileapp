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
