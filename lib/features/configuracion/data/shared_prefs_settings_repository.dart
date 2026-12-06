import 'package:shared_preferences/shared_preferences.dart';

import '../domain/settings_repository.dart';

/// Implementación de [SettingsRepository] respaldada por `shared_preferences`.
///
/// Persiste exclusivamente la configuración visual (tema oscuro y tamaño de
/// fuente) sin almacenar credenciales ni información del taller.
class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String darkModeKey = 'settings_dark_mode';
  static const String fontSizeKey = 'settings_font_size_label';
  static const String defaultFontSizeLabel = 'Mediano';

  final Future<SharedPreferences> Function() _prefsProvider;

  @override
  Future<bool> getDarkMode() async {
    final prefs = await _prefsProvider();
    return prefs.getBool(darkModeKey) ?? false;
  }

  @override
  Future<void> setDarkMode(bool value) async {
    final prefs = await _prefsProvider();
    await prefs.setBool(darkModeKey, value);
  }

  @override
  Future<String> getFontSizeLabel() async {
    final prefs = await _prefsProvider();
    return prefs.getString(fontSizeKey) ?? defaultFontSizeLabel;
  }

  @override
  Future<void> setFontSizeLabel(String label) async {
    final prefs = await _prefsProvider();
    await prefs.setString(fontSizeKey, label);
  }
}
