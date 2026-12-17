import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// 自绘的 24 小时滚轮时间选择器，保持与朝夕工时其余面板一致的视觉。
Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  required String title,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.of(context).barrier,
    builder: (context) {
      return _AppTimePickerSheet(title: title, initialTime: initialTime);
    },
  );
}

class _AppTimePickerSheet extends StatefulWidget {
  const _AppTimePickerSheet({required this.title, required this.initialTime});

  final String title;
  final TimeOfDay initialTime;

  @override
  State<_AppTimePickerSheet> createState() => _AppTimePickerSheetState();
}

class _AppTimePickerSheetState extends State<_AppTimePickerSheet> {
  late int _hour;
  late int _minute;
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(TimeOfDay(hour: _hour, minute: _minute));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.lineStrong,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('time-picker-close'),
                      tooltip: '关闭',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surfaceMuted,
                        foregroundColor: colors.inkSoft,
                        minimumSize: const Size(38, 38),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '上下滑动，选择 24 小时制的时间。',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: colors.inkSoft,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  height: 238,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: colors.line),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 18,
                        child: Row(
                          children: [
                            Expanded(
                              child: Center(
                                child: Text(
                                  '小时',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: colors.inkSoft,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 24),
                            Expanded(
                              child: Center(
                                child: Text(
                                  '分钟',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: colors.inkSoft,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              top: 4,
                              bottom: 4,
                              child: IgnorePointer(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: colors.selectionBorder,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: colors.shadow.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: _WheelColumn(
                                    wheelKey: const Key('hour-wheel'),
                                    controller: _hourController,
                                    itemCount: 24,
                                    selectedIndex: _hour,
                                    onChanged: (value) {
                                      if (value == _hour) return;
                                      setState(() => _hour = value);
                                    },
                                    semanticsLabel: '小时',
                                  ),
                                ),
                                SizedBox(
                                  width: 24,
                                  child: Center(
                                    child: Text(
                                      ':',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 25,
                                        fontWeight: FontWeight.w600,
                                        color: colors.inkSoft,
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _WheelColumn(
                                    wheelKey: const Key('minute-wheel'),
                                    controller: _minuteController,
                                    itemCount: 60,
                                    selectedIndex: _minute,
                                    onChanged: (value) {
                                      if (value == _minute) return;
                                      setState(() => _minute = value);
                                    },
                                    semanticsLabel: '分钟',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('time-picker-cancel'),
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.inkSoft,
                          backgroundColor: colors.surface,
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: const Text('取消'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        key: const Key('time-picker-confirm'),
                        onPressed: _confirm,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_rounded, size: 19),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '确定 · ${twoDigits(_hour)}:${twoDigits(_minute)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    required this.wheelKey,
    required this.controller,
    required this.itemCount,
    required this.selectedIndex,
    required this.onChanged,
    required this.semanticsLabel,
  });

  final Key wheelKey;
  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticsLabel,
      value: twoDigits(selectedIndex),
      child: ClipRect(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            return const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00FFFFFF),
                Color(0xFFFFFFFF),
                Color(0xFFFFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: [0, 0.22, 0.78, 1],
            ).createShader(bounds);
          },
          child: ListWheelScrollView.useDelegate(
            key: wheelKey,
            controller: controller,
            itemExtent: 46,
            diameterRatio: 2.0,
            perspective: 0.0015,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: itemCount,
              builder: (context, index) {
                final selected = index == selectedIndex;
                return Center(
                  child: Text(
                    twoDigits(index),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: selected ? 28 : 22,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? colors.accent : colors.inkSoft,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
