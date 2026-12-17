import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/app.dart';
import 'package:zhaoxi_worklog/data/backup_codec.dart';
import 'package:zhaoxi_worklog/data/backup_file_gateway.dart';
import 'package:zhaoxi_worklog/data/work_log_codec.dart';
import 'package:zhaoxi_worklog/logic/app_theme_controller.dart';
import 'package:zhaoxi_worklog/logic/work_log_controller.dart';
import 'package:zhaoxi_worklog/models/work_session.dart';
import 'package:zhaoxi_worklog/theme/app_color_options.dart';
import 'package:zhaoxi_worklog/theme/app_theme.dart';

import 'test_helpers.dart';

class _FakeBackupFileGateway implements BackupFileGateway {
  bool? exportResult = true;
  String? importContent;
  bool failExport = false;
  bool failImport = false;
  int exportCalls = 0;
  int importCalls = 0;
  String? lastName;
  String? lastContent;

  @override
  Future<bool?> exportJson({
    required String fileName,
    required String content,
  }) async {
    exportCalls++;
    if (failExport) throw StateError('simulated export failure');
    lastName = fileName;
    lastContent = content;
    return exportResult;
  }

  @override
  Future<String?> importJson() async {
    importCalls++;
    if (failImport) throw StateError('simulated import failure');
    return importContent;
  }
}

void _useViewport(WidgetTester tester, [Size size = const Size(390, 844)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpApp(
  WidgetTester tester,
  WorkLogController controller,
  AppThemeController themeController,
  BackupFileGateway gateway, {
  Color? systemAccentColor,
}) async {
  await tester.pumpWidget(
    WorkLogApp(
      controller: controller,
      themeController: themeController,
      backupGateway: gateway,
      systemAccentColor: systemAccentColor,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-settings')));
  await tester.pumpAndSettle();
  expect(find.text('外观'), findsOneWidget);
  expect(find.text('数据'), findsOneWidget);
}

Future<void> _tapScrolled(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

WorkSession _session(String id, DateTime start, DateTime end) {
  return WorkSession(id: id, start: start, end: end);
}

void main() {
  testWidgets('设置页可选择跟随系统 / 浅色 / 深色以及系统色或预设强调色', (tester) async {
    _useViewport(tester);
    const systemAccent = Color(0xFF4285F4);
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(
      tester,
      controller,
      themeController,
      gateway,
      systemAccentColor: systemAccent,
    );
    await _openSettings(tester);

    expect(find.text('设置'), findsNWidgets(2));
    expect(find.text('主题'), findsOneWidget);
    expect(find.text('主题颜色'), findsOneWidget);
    expect(find.text('跟随系统'), findsNWidgets(2));
    expect(find.text('使用 Android 系统壁纸配色'), findsOneWidget);
    for (final option in kPresetColorOptions) {
      expect(find.byKey(Key('color-option-${option.id}')), findsOneWidget);
      expect(find.text(option.label), findsOneWidget);
    }
    expect(find.byKey(const Key('theme-option-system')), findsOneWidget);
    expect(find.byKey(const Key('theme-option-light')), findsOneWidget);
    expect(find.byKey(const Key('theme-option-dark')), findsOneWidget);

    AppColors currentColors() => AppColors.of(tester.element(find.text('外观')));
    expect(themeController.mode, ThemeMode.system);
    expect(themeController.colorId, kSystemColorId);
    expect(
      currentColors().accent,
      AppColors.fromSeed(systemAccent, Brightness.light).accent,
    );

    await _tapScrolled(tester, find.byKey(const Key('color-option-ocean')));
    expect(themeController.colorId, 'ocean');
    expect(
      currentColors().accent,
      AppColors.fromSeed(kOceanSeedColor, Brightness.light).accent,
    );
    expect(
      currentColors().heatColors,
      AppColors.fromSeed(kOceanSeedColor, Brightness.light).heatColors,
    );

    await _tapScrolled(tester, find.byKey(const Key('color-option-pine')));
    expect(themeController.colorId, kPineColorId);
    expect(currentColors().accent, AppColors.light.accent);

    await _tapScrolled(tester, find.byKey(const Key('theme-option-dark')));
    expect(themeController.mode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('外观'))).brightness,
      Brightness.dark,
    );
    expect(currentColors().accent, AppColors.dark.accent);

    await _tapScrolled(tester, find.byKey(const Key('color-option-rose')));
    expect(themeController.colorId, 'rose');
    expect(
      currentColors().accent,
      AppColors.fromSeed(kRoseSeedColor, Brightness.dark).accent,
    );

    await _tapScrolled(tester, find.byKey(const Key('theme-option-light')));
    expect(themeController.mode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('外观'))).brightness,
      Brightness.light,
    );

    await _tapScrolled(tester, find.byKey(const Key('color-option-system')));
    expect(themeController.colorId, kSystemColorId);
    expect(
      currentColors().accent,
      AppColors.fromSeed(systemAccent, Brightness.light).accent,
    );
  });

  testWidgets('设置页在 320dp 窄屏和深色模式下不溢出', (tester) async {
    _useViewport(tester, const Size(320, 640));
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    await themeController.setMode(ThemeMode.dark);
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);

    await _tapScrolled(tester, find.byKey(const Key('color-option-violet')));
    expect(themeController.colorId, 'violet');
    expect(find.byKey(const Key('export-data-button')), findsOneWidget);
    expect(find.byKey(const Key('import-data-button')), findsOneWidget);
    await _tapScrolled(tester, find.byKey(const Key('theme-option-dark')));
    expect(themeController.mode, ThemeMode.dark);
  });

  testWidgets('导出数据：包含已完成记录并冻结正在进行的计时，不打断本机计时', (tester) async {
    _useViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 10));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    await controller.addSession(
      start: DateTime(2026, 12, 1, 9),
      end: DateTime(2026, 12, 1, 12),
    );
    expect(await controller.startSession(), isTrue);
    clock.advance(const Duration(hours: 2));
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);
    await _tapScrolled(tester, find.byKey(const Key('export-data-button')));

    expect(gateway.exportCalls, 1);
    expect(gateway.lastName, 'zhaoxi-worklog-20261217-1200.json');
    final backup = BackupCodec.decode(gateway.lastContent!);
    expect(backup.sessions, hasLength(2));
    expect(backup.exportedAt.toUtc(), DateTime(2026, 12, 17, 12).toUtc());
    expect(backup.sessions.last.id, controller.active!.id);
    expect(backup.sessions.last.end, DateTime(2026, 12, 17, 12));
    expect(controller.isRunning, isTrue);
    expect(controller.sessions, hasLength(1));
    expect(find.textContaining('已导出 2 段工时记录'), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets('导出取消不提示成功，没有记录时不打开文件选择器', (tester) async {
    _useViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 12));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);
    await _tapScrolled(tester, find.byKey(const Key('export-data-button')));

    expect(gateway.exportCalls, 0);
    expect(find.text('还没有可导出的工时记录'), findsOneWidget);
    await _dismissSnackBar(tester);

    await controller.addSession(
      start: DateTime(2026, 12, 17, 9),
      end: DateTime(2026, 12, 17, 11),
    );
    await tester.pumpAndSettle();
    gateway.exportResult = null;
    await _tapScrolled(tester, find.byKey(const Key('export-data-button')));
    expect(gateway.exportCalls, 1);
    expect(find.textContaining('已导出'), findsNothing);

    gateway.failExport = true;
    await _tapScrolled(tester, find.byKey(const Key('export-data-button')));
    expect(find.text('导出失败，请重试'), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets('导入备份前要求确认，确认后替换记录、停止旧计时并刷新月览', (tester) async {
    _useViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    await controller.addSession(
      start: DateTime(2026, 11, 2, 9),
      end: DateTime(2026, 11, 2, 17),
    );
    expect(await controller.startSession(), isTrue);
    clock.advance(const Duration(hours: 1));
    gateway.importContent = BackupCodec.encode(
      sessions: [
        _session(
          'imported-a',
          DateTime(2026, 12, 5, 9),
          DateTime(2026, 12, 5, 12),
        ),
        _session(
          'imported-b',
          DateTime(2026, 12, 6, 9),
          DateTime(2026, 12, 6, 18),
        ),
      ],
      exportedAt: DateTime(2026, 12, 16, 20, 30),
    );
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);
    await _tapScrolled(tester, find.byKey(const Key('import-data-button')));

    expect(find.text('导入备份？'), findsOneWidget);
    expect(find.textContaining('包含 2 段工时，共 12 小时'), findsOneWidget);
    expect(find.textContaining('替换这台设备上的全部现有记录'), findsOneWidget);
    expect(controller.isRunning, isTrue);
    expect(controller.sessions.single.id, isNot('imported-a'));

    await tester.tap(find.byKey(const Key('confirm-import-button')));
    await tester.pumpAndSettle();

    expect(controller.sessions.map((session) => session.id), [
      'imported-a',
      'imported-b',
    ]);
    expect(controller.isRunning, isFalse);
    final persisted = WorkLogCodec.decode(store.value);
    expect(persisted.active, isNull);
    expect(persisted.sessions.map((session) => session.id), [
      'imported-a',
      'imported-b',
    ]);
    expect(find.text('已导入 2 段工时记录'), findsOneWidget);
    expect(find.text('导入备份？'), findsNothing);
    await _dismissSnackBar(tester);

    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();
    expect(_readText(tester, 'stat-total-hours'), '12.0');
    expect(_readText(tester, 'stat-office-days'), '2');
    expect(_readText(tester, 'stat-average-hours'), '6.0');
  });

  testWidgets('取消导入确认或取消文件选择不会改动现有记录', (tester) async {
    _useViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 12));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    await controller.addSession(
      start: DateTime(2026, 12, 17, 9),
      end: DateTime(2026, 12, 17, 11),
    );
    gateway.importContent = BackupCodec.encode(
      sessions: [
        _session('other', DateTime(2026, 12, 1, 9), DateTime(2026, 12, 1, 10)),
      ],
      exportedAt: DateTime(2026, 12, 16),
    );
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);
    await _tapScrolled(tester, find.byKey(const Key('import-data-button')));
    expect(find.text('导入备份？'), findsOneWidget);
    await tester.tap(find.text('取消').last);
    await tester.pumpAndSettle();
    expect(controller.sessions.single.id, isNot('other'));

    gateway.importContent = null;
    await _tapScrolled(tester, find.byKey(const Key('import-data-button')));
    expect(find.text('导入备份？'), findsNothing);
    expect(controller.sessions.single.id, isNot('other'));
    expect(gateway.importCalls, 2);
  });

  testWidgets('损坏或非朝夕备份的文件会提示原因并保持原记录', (tester) async {
    _useViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 12));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    final gateway = _FakeBackupFileGateway();
    await controller.initialize();
    await controller.addSession(
      start: DateTime(2026, 12, 17, 9),
      end: DateTime(2026, 12, 17, 11),
    );
    gateway.importContent = '{"format":"another-app","version":1,"exportedAt":"2026-12-16T10:00:00Z","sessions":[]}';
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController, gateway);
    await _openSettings(tester);
    await _tapScrolled(tester, find.byKey(const Key('import-data-button')));

    expect(find.textContaining('无法导入：这不是朝夕工时的备份文件'), findsOneWidget);
    expect(find.text('导入备份？'), findsNothing);
    expect(controller.sessions, hasLength(1));
    expect(controller.sessions.single.id, isNot('other'));
    await _dismissSnackBar(tester);

    gateway.failImport = true;
    await _tapScrolled(tester, find.byKey(const Key('import-data-button')));
    expect(find.text('读取备份失败，请重试'), findsOneWidget);
    expect(controller.sessions, hasLength(1));
    await _dismissSnackBar(tester);
  });
}

String _readText(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(Key(key))).data!;
}
