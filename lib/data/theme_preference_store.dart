import 'package:shared_preferences/shared_preferences.dart';

/// 轻量偏好（主题模式、强调色 id）的持久化边界。
abstract interface class ThemePreferenceStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);
}

class SharedPreferencesThemePreferenceStore implements ThemePreferenceStore {
  SharedPreferencesThemePreferenceStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}
