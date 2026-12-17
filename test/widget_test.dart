import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/app.dart';
import 'package:zhaoxi_worklog/logic/app_theme_controller.dart';
import 'package:zhaoxi_worklog/logic/work_log_controller.dart';
import 'package:zhaoxi_worklog/theme/app_theme.dart';

import 'test_helpers.dart';

void _useViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void _usePhoneViewport(WidgetTester tester) {
  _useViewport(tester, const Size(390, 844));
}

Future<void> _pumpApp(
  WidgetTester tester,
  WorkLogController controller, {
  AppThemeController? themeController,
}) async {
  await tester.pumpWidget(
    WorkLogApp(controller: controller, themeController: themeController),
  );
  await tester.pumpAndSettle();
}

String _textById(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(Key(key))).data!;
}

Future<void> _letSnackBarDismiss(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('开始、结束计时后，今日记录和月度概览随之更新', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await _pumpApp(tester, controller);

    expect(find.text('今天，记下每一刻'), findsOneWidget);
    expect(find.text('2026年12月17日 · 星期四'), findsOneWidget);
    expect(find.text('开始计时'), findsOneWidget);
    expect(find.text('今天还没有记录'), findsOneWidget);
    expect(find.text('仅本机保存'), findsNothing);
    expect(find.textContaining('所有记录只保存'), findsNothing);
    expect(find.text('今日累计 0 分钟'), findsOneWidget);

    await tester.tap(find.text('开始计时'));
    await tester.pumpAndSettle();

    expect(controller.isRunning, isTrue);
    expect(find.text('结束并保存'), findsOneWidget);
    expect(find.text('正在计时'), findsOneWidget);
    expect(find.text('开始计时'), findsNothing);

    clock.advance(const Duration(hours: 2, minutes: 30));
    await tester.tap(find.text('结束并保存'));
    await tester.pumpAndSettle();

    expect(controller.isRunning, isFalse);
    expect(
      controller.sessions.single.duration,
      const Duration(hours: 2, minutes: 30),
    );
    expect(find.text('开始计时'), findsOneWidget);
    expect(find.text('结束并保存'), findsNothing);
    expect(find.text('今日累计 2 小时 30 分'), findsOneWidget);
    expect(find.text('2 小时 30 分'), findsOneWidget);
    expect(find.text('09:00 – 11:30'), findsOneWidget);
    expect(find.text('今天还没有记录'), findsNothing);
    await _letSnackBarDismiss(tester);

    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();

    expect(find.text('2026年12月'), findsOneWidget);
    expect(_textById(tester, 'stat-total-hours'), '2.5');
    expect(_textById(tester, 'stat-office-days'), '1');
    expect(_textById(tester, 'stat-average-hours'), '2.5');
    expect(find.text('办公天数'), findsOneWidget);
    expect(find.text('日均工时'), findsOneWidget);
    expect(find.text('本月总工时'), findsOneWidget);
    expect(find.byKey(const ValueKey('heat-day-2026-12-17')), findsOneWidget);
    expect(find.textContaining('这个月'), findsNothing);
    expect(find.textContaining('日均工时按'), findsNothing);

    await tester.tap(find.byKey(const Key('nav-timer')));
    await tester.pumpAndSettle();
    expect(find.text('今天，记下每一刻'), findsOneWidget);
  });

  testWidgets('从今天补记一段，再进入编辑页删除', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 20));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await _pumpApp(tester, controller);

    await tester.tap(find.byKey(const Key('add-manual-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('session-editor-sheet')), findsOneWidget);
    expect(find.text('补记一段工时'), findsOneWidget);
    expect(find.text('19:00'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    expect(_textById(tester, 'editor-duration-preview'), '1 小时');

    await tester.tap(find.byKey(const Key('start-time-button')));
    await tester.pumpAndSettle();
    expect(find.text('选择开始时间'), findsOneWidget);
    expect(find.text('确定 · 19:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('time-picker-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-editor-sheet')), findsOneWidget);
    expect(_textById(tester, 'editor-duration-preview'), '1 小时');

    await tester.tap(find.byKey(const Key('save-session-button')));
    await tester.pumpAndSettle();

    expect(controller.sessions, hasLength(1));
    expect(controller.sessions.single.duration, const Duration(hours: 1));
    expect(find.byKey(const Key('session-editor-sheet')), findsNothing);
    expect(find.text('19:00 – 20:00'), findsOneWidget);
    expect(find.text('1 小时'), findsOneWidget);
    expect(find.text('今日累计 1 小时'), findsOneWidget);

    await tester.tap(find.text('19:00 – 20:00'));
    await tester.pumpAndSettle();

    expect(find.text('编辑记录'), findsOneWidget);
    expect(find.byKey(const Key('delete-session-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-session-button')));
    await tester.pumpAndSettle();

    expect(find.text('删除这段记录？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-delete-button')));
    await tester.pumpAndSettle();

    expect(controller.sessions, isEmpty);
    expect(find.byKey(const Key('session-editor-sheet')), findsNothing);
    expect(find.text('今天还没有记录'), findsOneWidget);
    expect(find.text('今日累计 0 分钟'), findsOneWidget);
    await _letSnackBarDismiss(tester);
  });

  testWidgets('编辑表单的时间滚轮实时校验，无效时间不能保存', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 20));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await _pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('add-manual-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-time-button')));
    await tester.pumpAndSettle();

    await tester.timedDrag(
      find.byKey(const Key('hour-wheel')),
      const Offset(0, -96),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.text('确定 · 21:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('time-picker-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editor-error')), findsOneWidget);
    expect(find.text('结束时间需要晚于开始时间'), findsOneWidget);
    final disabledSave = tester.widget<FilledButton>(
      find.byKey(const Key('save-session-button')),
    );
    expect(disabledSave.onPressed, isNull);
    expect(controller.sessions, isEmpty);

    await tester.tap(find.byKey(const Key('start-time-button')));
    await tester.pumpAndSettle();
    await tester.timedDrag(
      find.byKey(const Key('hour-wheel')),
      const Offset(0, 168),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('time-picker-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editor-error')), findsNothing);
    expect(find.byKey(const Key('editor-duration-preview')), findsOneWidget);
    final enabledSave = tester.widget<FilledButton>(
      find.byKey(const Key('save-session-button')),
    );
    expect(enabledSave.onPressed, isNotNull);
  });

  testWidgets('月览统计、月份切换、月份选择器和日期详情可以正常使用', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 20));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await controller.addSession(
      start: DateTime(2026, 10, 12, 9),
      end: DateTime(2026, 10, 12, 16),
    );
    await controller.addSession(
      start: DateTime(2026, 11, 10, 9),
      end: DateTime(2026, 11, 10, 17, 30),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 1, 9),
      end: DateTime(2026, 12, 1, 18),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 2, 9),
      end: DateTime(2026, 12, 2, 12),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 2, 13),
      end: DateTime(2026, 12, 2, 17),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 17, 9),
      end: DateTime(2026, 12, 17, 12),
    );

    await _pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();

    expect(find.text('2026年12月'), findsOneWidget);
    expect(_textById(tester, 'stat-total-hours'), '19.0');
    expect(_textById(tester, 'stat-office-days'), '3');
    expect(_textById(tester, 'stat-average-hours'), '6.3');
    // 当前月尚未结束，不拿进行中的月份去对比上个月整月。
    expect(find.textContaining('较上月'), findsNothing);

    await tester.tap(find.byKey(const Key('month-previous-button')));
    await tester.pumpAndSettle();

    expect(find.text('2026年11月'), findsOneWidget);
    expect(_textById(tester, 'stat-total-hours'), '8.5');
    expect(_textById(tester, 'stat-office-days'), '1');
    expect(_textById(tester, 'stat-average-hours'), '8.5');
    expect(find.byKey(const Key('back-to-current-month')), findsOneWidget);
    expect(find.text('较上月 +1.5 h'), findsOneWidget);

    await tester.tap(find.byKey(const Key('month-picker-button')));
    await tester.pumpAndSettle();
    expect(find.text('选择月份'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('month-option-2026-11')));
    await tester.pumpAndSettle();
    expect(find.text('2026年11月'), findsOneWidget);

    await tester.tap(find.byKey(const Key('back-to-current-month')));
    await tester.pumpAndSettle();
    expect(find.text('2026年12月'), findsOneWidget);
    expect(find.byKey(const Key('back-to-current-month')), findsNothing);

    final dayOne = find.byKey(const ValueKey('heat-day-2026-12-1'));
    await tester.ensureVisible(dayOne);
    await tester.pumpAndSettle();
    await tester.tap(dayOne);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('day-detail-sheet')), findsOneWidget);
    expect(find.text('12月1日 · 星期二'), findsOneWidget);
    expect(find.text('当日合计 9 小时'), findsOneWidget);
    expect(find.text('09:00 – 18:00'), findsOneWidget);
    expect(find.text('9 小时'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-edit-button')));
    await tester.pumpAndSettle();
    expect(find.text('编辑记录'), findsOneWidget);
    expect(find.text('2026年12月1日'), findsNWidgets(2));
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(_textById(tester, 'editor-duration-preview'), '9 小时');

    await tester.tap(find.byKey(const Key('editor-close-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-editor-sheet')), findsNothing);
    expect(find.byKey(const Key('day-detail-sheet')), findsOneWidget);

    // 给已有 09:00–18:00 记录的日期补记时，默认时段应自动避开已有记录。
    await tester.tap(find.byKey(const Key('day-add-session-button')));
    await tester.pumpAndSettle();
    expect(find.text('补记一段工时'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.text('19:00'), findsOneWidget);
    expect(_textById(tester, 'editor-duration-preview'), '1 小时');
    await tester.tap(find.byKey(const Key('save-session-button')));
    await tester.pumpAndSettle();

    expect(controller.sessions, hasLength(7));
    expect(find.byKey(const Key('session-editor-sheet')), findsNothing);
    expect(find.text('当日合计 10 小时'), findsOneWidget);
    expect(find.text('18:00 – 19:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('day-sheet-close-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('day-detail-sheet')), findsNothing);
    expect(_textById(tester, 'stat-total-hours'), '20.0');
    expect(_textById(tester, 'stat-office-days'), '3');
    expect(_textById(tester, 'stat-average-hours'), '6.7');
  });

  testWidgets('空月份只显示零值统计与热力图，不出现多余提示', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await _pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();

    expect(_textById(tester, 'stat-total-hours'), '0.0');
    expect(_textById(tester, 'stat-office-days'), '0');
    expect(_textById(tester, 'stat-average-hours'), '0.0');
    expect(find.textContaining('这个月'), findsNothing);
    expect(find.byKey(const Key('empty-go-timer-button')), findsNothing);
    expect(find.textContaining('日均工时按'), findsNothing);
    expect(find.textContaining('点按日期'), findsNothing);
    expect(find.text('每日热力'), findsOneWidget);
    expect(find.text('无记录'), findsOneWidget);
  });

  testWidgets('右上角按钮切换深色 / 浅色，页面主题与透明导航同步更新', (tester) async {
    _usePhoneViewport(tester);
    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    await controller.initialize();
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController: themeController);

    Brightness currentBrightness() =>
        Theme.of(tester.element(find.text('今天，记下每一刻'))).brightness;

    expect(themeController.mode, ThemeMode.system);
    expect(currentBrightness(), Brightness.light);
    expect(find.byIcon(Icons.dark_mode_outlined).hitTestable(), findsOneWidget);
    expect(find.text('仅本机保存'), findsNothing);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.extendBody, isTrue);
    expect(find.byType(BackdropFilter), findsWidgets);

    await tester.tap(
      find.byKey(const Key('theme-toggle-button')).hitTestable(),
    );
    await tester.pumpAndSettle();

    expect(themeController.mode, ThemeMode.dark);
    expect(currentBrightness(), Brightness.dark);
    expect(
      find.byIcon(Icons.light_mode_outlined).hitTestable(),
      findsOneWidget,
    );
    final darkColors = AppColors.of(tester.element(find.text('今天，记下每一刻')));
    expect(darkColors.paper, AppColors.dark.paper);
    expect(darkColors.surface, isNot(AppColors.light.surface));

    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();
    expect(find.text('2026年12月'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byKey(const Key('month-title')))).brightness,
      Brightness.dark,
    );
    expect(find.textContaining('日均工时按'), findsNothing);
    expect(find.textContaining('点按日期'), findsNothing);

    await tester.tap(
      find.byKey(const Key('theme-toggle-button')).hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(themeController.mode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.byKey(const Key('month-title')))).brightness,
      Brightness.light,
    );
  });

  testWidgets('首次启动且没有偏好时跟随系统深色，手动切换后以用户选择为准', (tester) async {
    _usePhoneViewport(tester);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final clock = MutableClock(DateTime(2026, 12, 17, 9));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    final themeController = AppThemeController();
    await controller.initialize();
    addTearDown(controller.dispose);
    addTearDown(themeController.dispose);

    await _pumpApp(tester, controller, themeController: themeController);

    expect(themeController.mode, ThemeMode.system);
    expect(
      Theme.of(tester.element(find.text('今天，记下每一刻'))).brightness,
      Brightness.dark,
    );

    await tester.tap(
      find.byKey(const Key('theme-toggle-button')).hitTestable(),
    );
    await tester.pumpAndSettle();

    expect(themeController.mode, ThemeMode.light);
    expect(
      Theme.of(tester.element(find.text('今天，记下每一刻'))).brightness,
      Brightness.light,
    );
  });

  testWidgets('320dp 窄屏下，计时、月览、详情与编辑表单不出现布局溢出', (tester) async {
    _useViewport(tester, const Size(320, 640));
    final clock = MutableClock(DateTime(2026, 12, 17, 10, 37));
    final store = MemoryWorkLogStore();
    final controller = WorkLogController(
      store,
      now: clock.call,
      enableTicker: false,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await controller.addSession(
      start: DateTime(2026, 12, 1, 9),
      end: DateTime(2026, 12, 1, 12),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 1, 13),
      end: DateTime(2026, 12, 1, 18),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 17, 8, 37),
      end: DateTime(2026, 12, 17, 9, 52),
    );
    await controller.addSession(
      start: DateTime(2026, 12, 17, 9, 57),
      end: DateTime(2026, 12, 17, 10, 32),
    );
    expect(await controller.startSession(), isTrue);
    clock.advance(const Duration(hours: 2, minutes: 13));

    await _pumpApp(tester, controller);
    expect(find.text('正在计时'), findsOneWidget);
    expect(find.text('结束并保存'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-month')));
    await tester.pumpAndSettle();
    expect(find.text('2026年12月'), findsOneWidget);
    expect(_textById(tester, 'stat-office-days'), '2');

    final dayOne = find.byKey(const ValueKey('heat-day-2026-12-1'));
    await tester.ensureVisible(dayOne);
    await tester.pumpAndSettle();
    await tester.tap(dayOne);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('day-detail-sheet')), findsOneWidget);

    final addButton = find.byKey(const Key('day-add-session-button'));
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-editor-sheet')), findsOneWidget);
    expect(find.text('补记一段工时'), findsOneWidget);
    expect(_textById(tester, 'editor-duration-preview'), '1 小时');

    await tester.tap(find.byKey(const Key('editor-close-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('day-detail-sheet')), findsOneWidget);

    final sheetClose = find.byKey(const Key('day-sheet-close-button'));
    await tester.ensureVisible(sheetClose);
    await tester.pumpAndSettle();
    await tester.tap(sheetClose);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('day-detail-sheet')), findsNothing);

    final pickerButton = find.byKey(const Key('month-picker-button'));
    await tester.ensureVisible(pickerButton);
    await tester.pumpAndSettle();
    await tester.tap(pickerButton);
    await tester.pumpAndSettle();
    expect(find.text('选择月份'), findsOneWidget);
    await tester.tap(find.byKey(const Key('month-picker-close')));
    await tester.pumpAndSettle();
  });
}
