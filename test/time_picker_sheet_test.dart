import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/theme/app_theme.dart';
import 'package:zhaoxi_worklog/widgets/time_picker_sheet.dart';

void main() {
  testWidgets('24 小时滚轮可调整小时和分钟并返回所选时间', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    TimeOfDay? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    result = await showAppTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 19, minute: 0),
                      title: '选择开始时间',
                    );
                  },
                  child: const Text('打开时间选择'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('打开时间选择'));
    await tester.pumpAndSettle();

    expect(find.text('选择开始时间'), findsOneWidget);
    expect(find.text('确定 · 19:00'), findsOneWidget);
    expect(find.byKey(const Key('hour-wheel')), findsOneWidget);
    expect(find.byKey(const Key('minute-wheel')), findsOneWidget);

    await tester.timedDrag(
      find.byKey(const Key('hour-wheel')),
      const Offset(0, -96),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.text('确定 · 21:00'), findsOneWidget);

    await tester.timedDrag(
      find.byKey(const Key('minute-wheel')),
      const Offset(0, -68),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.text('确定 · 21:00'), findsNothing);
    final confirmText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('time-picker-confirm')),
        matching: find.byType(Text),
      ),
    );
    expect(confirmText.data, isNot('确定 · 21:00'));
    expect(confirmText.data!.startsWith('确定 · 21:'), isTrue);

    await tester.tap(find.byKey(const Key('time-picker-confirm')));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.hour, 21);
    expect(result!.minute, isNot(0));
  });

  testWidgets('取消时间选择不会返回结果', (tester) async {
    TimeOfDay? result;
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    result = await showAppTimePicker(
                      context: context,
                      initialTime: const TimeOfDay(hour: 8, minute: 30),
                      title: '选择结束时间',
                    );
                    completed = true;
                  },
                  child: const Text('打开'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('确定 · 08:30'), findsOneWidget);
    await tester.tap(find.byKey(const Key('time-picker-cancel')));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
  });
}
