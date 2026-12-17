import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/data/theme_preference_store.dart';
import 'package:zhaoxi_worklog/logic/app_theme_controller.dart';
import 'package:zhaoxi_worklog/theme/app_color_options.dart';

class _MemoryThemeStore implements ThemePreferenceStore {
  _MemoryThemeStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;
  bool failReads = false;
  bool failWrites = false;
  int writes = 0;

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('simulated read failure');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('simulated write failure');
    values[key] = value;
    writes++;
  }
}

void main() {
  test('默认跟随系统与系统颜色；切换明暗和颜色后分别持久化', () async {
    final store = _MemoryThemeStore();
    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);

    expect(controller.mode, ThemeMode.system);
    expect(controller.colorId, kSystemColorId);
    expect(store.writes, 0);

    await controller.toggle(Brightness.light);
    expect(controller.mode, ThemeMode.dark);
    expect(store.values[AppThemeController.themeModeKey], 'dark');
    expect(store.writes, 1);

    await controller.toggle(Brightness.dark);
    expect(controller.mode, ThemeMode.light);
    expect(store.values[AppThemeController.themeModeKey], 'light');

    await controller.setColorId('ocean');
    expect(controller.colorId, 'ocean');
    expect(store.values[AppThemeController.colorStyleKey], 'ocean');
    expect(store.writes, 3);
  });

  test('非法或重复的颜色 / 主题设置不会写入', () async {
    final store = _MemoryThemeStore();
    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);

    await controller.setMode(ThemeMode.system);
    await controller.setColorId(kSystemColorId);
    await controller.setColorId('not-a-color');
    expect(controller.colorId, kSystemColorId);
    expect(store.writes, 0);

    await controller.setMode(ThemeMode.dark);
    await controller.setMode(ThemeMode.dark);
    await controller.setColorId('rose');
    await controller.setColorId('rose');
    expect(controller.mode, ThemeMode.dark);
    expect(controller.colorId, 'rose');
    expect(store.writes, 2);
  });

  test('启动时恢复上次的明暗模式、强调色，非法值回退默认', () async {
    final store = _MemoryThemeStore({
      AppThemeController.themeModeKey: 'dark',
      AppThemeController.colorStyleKey: 'violet',
    });
    final controller = AppThemeController(store: store);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.mode, ThemeMode.dark);
    expect(controller.colorId, 'violet');

    final invalidStore = _MemoryThemeStore({
      AppThemeController.themeModeKey: 'neon',
      AppThemeController.colorStyleKey: 'infrared',
    });
    final invalidController = AppThemeController(store: invalidStore);
    addTearDown(invalidController.dispose);
    await invalidController.load();
    expect(invalidController.mode, ThemeMode.system);
    expect(invalidController.colorId, kSystemColorId);
  });

  test('外观偏好读写失败时不影响应用启动与本次切换', () async {
    final readFailureStore = _MemoryThemeStore({
      AppThemeController.themeModeKey: 'dark',
    })..failReads = true;
    final controller = AppThemeController(store: readFailureStore);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.mode, ThemeMode.system);

    await controller.setMode(ThemeMode.light);
    expect(controller.mode, ThemeMode.light);
    expect(readFailureStore.values[AppThemeController.themeModeKey], 'light');

    final writeFailureStore = _MemoryThemeStore()..failWrites = true;
    final writeFailureController = AppThemeController(store: writeFailureStore);
    addTearDown(writeFailureController.dispose);
    await writeFailureController.load();
    await writeFailureController.setMode(ThemeMode.dark);
    expect(writeFailureController.mode, ThemeMode.dark);
    expect(writeFailureController.colorId, kSystemColorId);
    expect(writeFailureStore.values, isEmpty);
  });

  test('没有持久化存储时也能在内存中切换外观', () async {
    final controller = AppThemeController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.mode, ThemeMode.system);
    await controller.setMode(ThemeMode.dark);
    await controller.setColorId('amber');
    expect(controller.mode, ThemeMode.dark);
    expect(controller.colorId, 'amber');
  });

  test('解析颜色种子：系统色可用时使用系统色，不可用时回退松绿', () {
    final controller = AppThemeController();
    addTearDown(controller.dispose);
    const systemAccent = Color(0xFF3F7BC4);

    expect(controller.resolveSeed(systemAccent), systemAccent);
    expect(controller.resolveSeed(null), kFallbackSeedColor);
    expect(controller.usesStaticPinePalette(null), isTrue);
    expect(controller.usesStaticPinePalette(systemAccent), isFalse);

    controller.setColorId(kPineColorId);
    expect(controller.resolveSeed(systemAccent), kFallbackSeedColor);
    expect(controller.usesStaticPinePalette(systemAccent), isTrue);

    controller.setColorId('ocean');
    expect(controller.resolveSeed(systemAccent), kOceanSeedColor);
    expect(controller.resolveSeed(null), kOceanSeedColor);
    expect(controller.usesStaticPinePalette(null), isFalse);
  });
}
