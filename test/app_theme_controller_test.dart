import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/data/theme_preference_store.dart';
import 'package:zhaoxi_worklog/logic/app_theme_controller.dart';

class _MemoryThemeStore implements ThemePreferenceStore {
  _MemoryThemeStore([this.value]);

  String? value;
  bool failReads = false;
  bool failWrites = false;
  int writes = 0;

  @override
  Future<String?> read() async {
    if (failReads) throw StateError('simulated read failure');
    return value;
  }

  @override
  Future<void> write(String value) async {
    if (failWrites) throw StateError('simulated write failure');
    this.value = value;
    writes++;
  }
}

void main() {
  test('默认跟随系统，切换按钮按当前亮度切到相反主题并记住选择', () async {
    final store = _MemoryThemeStore();
    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);

    expect(controller.mode, ThemeMode.system);

    await controller.toggle(Brightness.light);
    expect(controller.mode, ThemeMode.dark);
    expect(store.value, 'dark');
    expect(store.writes, 1);

    await controller.toggle(Brightness.dark);
    expect(controller.mode, ThemeMode.light);
    expect(store.value, 'light');
    expect(store.writes, 2);

    await controller.toggle(Brightness.light);
    expect(controller.mode, ThemeMode.dark);
    expect(store.value, 'dark');
  });

  test('重复设置相同主题不会重复写入', () async {
    final store = _MemoryThemeStore();
    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);

    await controller.setMode(ThemeMode.system);
    expect(store.writes, 0);

    await controller.setMode(ThemeMode.dark);
    await controller.setMode(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);
    expect(store.writes, 1);
  });

  test('启动时恢复上次选择，非法值回退为跟随系统', () async {
    final darkStore = _MemoryThemeStore('dark');
    final darkController = AppThemeController(store: darkStore);
    addTearDown(darkController.dispose);
    await darkController.load();
    expect(darkController.mode, ThemeMode.dark);

    final lightStore = _MemoryThemeStore('light');
    final lightController = AppThemeController(store: lightStore);
    addTearDown(lightController.dispose);
    await lightController.load();
    expect(lightController.mode, ThemeMode.light);

    final invalidStore = _MemoryThemeStore('neon');
    final invalidController = AppThemeController(store: invalidStore);
    addTearDown(invalidController.dispose);
    await invalidController.load();
    expect(invalidController.mode, ThemeMode.system);
  });

  test('主题偏好读写失败时不影响应用启动与本次切换', () async {
    final readFailureStore = _MemoryThemeStore('dark')..failReads = true;
    final controller = AppThemeController(store: readFailureStore);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.mode, ThemeMode.system);

    await controller.setMode(ThemeMode.light);
    expect(controller.mode, ThemeMode.light);
    expect(readFailureStore.value, 'light');

    final writeFailureStore = _MemoryThemeStore()..failWrites = true;
    final writeFailureController = AppThemeController(store: writeFailureStore);
    addTearDown(writeFailureController.dispose);
    await writeFailureController.load();
    await writeFailureController.setMode(ThemeMode.dark);
    expect(writeFailureController.mode, ThemeMode.dark);
    expect(writeFailureStore.value, isNull);
  });

  test('没有持久化存储时也能在内存中切换主题', () async {
    final controller = AppThemeController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.mode, ThemeMode.system);
    await controller.setMode(ThemeMode.dark);
    expect(controller.mode, ThemeMode.dark);
  });
}
