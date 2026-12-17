import 'package:flutter/material.dart';

import '../data/theme_preference_store.dart';
import '../theme/app_color_options.dart';

/// 控制明暗模式与强调色的选择，并把偏好保存在本机。
class AppThemeController extends ChangeNotifier {
  AppThemeController({ThemePreferenceStore? store}) : this._internal(store);

  AppThemeController._internal(this._store);

  static const String themeModeKey = 'zhaoxi_theme_mode_v1';
  static const String colorStyleKey = 'zhaoxi_color_style_v1';

  final ThemePreferenceStore? _store;

  ThemeMode _mode = ThemeMode.system;
  String _colorId = kSystemColorId;
  bool _disposed = false;

  ThemeMode get mode => _mode;

  /// `system`、`pine`、`ocean`、`violet`、`rose`、`amber` 之一。
  String get colorId => _colorId;

  Future<void> load() async {
    if (_store == null) return;
    try {
      final rawMode = await _store.read(themeModeKey);
      final rawColor = await _store.read(colorStyleKey);
      var changed = false;

      final ThemeMode? savedMode = switch (rawMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => null,
      };
      if (savedMode != null && savedMode != _mode) {
        _mode = savedMode;
        changed = true;
      }

      if (rawColor != null &&
          isKnownColorOptionId(rawColor) &&
          rawColor != _colorId) {
        _colorId = rawColor;
        changed = true;
      }

      if (changed) _notify();
    } catch (_) {
      // 读取外观偏好失败不应阻塞应用启动，使用默认的跟随系统即可。
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    _notify();
    await _persist(themeModeKey, mode.name);
  }

  Future<void> setColorId(String colorId) async {
    if (!isKnownColorOptionId(colorId) || _colorId == colorId) return;
    _colorId = colorId;
    _notify();
    await _persist(colorStyleKey, colorId);
  }

  /// 根据当前实际亮度切到相反主题。
  Future<void> toggle(Brightness currentBrightness) {
    return setMode(
      currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  /// 当前应当用于生成调色板的种子色；系统配色不可用时回退松绿。
  Color resolveSeed(Color? systemAccentColor) {
    if (_colorId == kSystemColorId) {
      return systemAccentColor ?? kFallbackSeedColor;
    }
    return appColorOptionById(_colorId).seed;
  }

  /// 松绿与“系统配色不可用时的跟随系统”沿用原版手工调校的调色板。
  bool usesStaticPinePalette(Color? systemAccentColor) {
    return _colorId == kPineColorId ||
        (_colorId == kSystemColorId && systemAccentColor == null);
  }

  Future<void> _persist(String key, String value) async {
    try {
      await _store?.write(key, value);
    } catch (_) {
      // 写入失败仅影响下次启动的外观记忆，不打断本次切换。
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
