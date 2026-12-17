import 'package:flutter/material.dart';

import '../data/theme_preference_store.dart';

/// 控制浅色 / 深色 / 跟随系统的选择，并把用户的选择保存在本机。
class AppThemeController extends ChangeNotifier {
  AppThemeController({ThemePreferenceStore? store}) : this._internal(store);

  AppThemeController._internal(this._store);

  final ThemePreferenceStore? _store;

  ThemeMode _mode = ThemeMode.system;
  bool _disposed = false;

  ThemeMode get mode => _mode;

  Future<void> load() async {
    if (_store == null) return;
    try {
      final raw = await _store.read();
      final ThemeMode? saved = switch (raw) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => null,
      };
      if (saved != null && saved != _mode) {
        _mode = saved;
        _notify();
      }
    } catch (_) {
      // 读取主题偏好失败不应阻塞应用启动，使用默认的跟随系统即可。
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    _notify();
    try {
      await _store?.write(mode.name);
    } catch (_) {
      // 写入失败仅影响下次启动的主题记忆，不打断本次切换。
    }
  }

  /// 根据当前实际亮度切到相反主题。
  Future<void> toggle(Brightness currentBrightness) {
    return setMode(
      currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    );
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
