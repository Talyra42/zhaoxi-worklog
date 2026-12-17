import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

Future<DateTime?> showMonthPickerSheet({
  required BuildContext context,
  required DateTime initialMonth,
  required DateTime latestMonth,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.of(context).barrier,
    builder: (context) {
      return _MonthPickerSheet(
        initialMonth: initialMonth,
        latestMonth: latestMonth,
      );
    },
  );
}

class _MonthPickerSheet extends StatefulWidget {
  const _MonthPickerSheet({
    required this.initialMonth,
    required this.latestMonth,
  });

  final DateTime initialMonth;
  final DateTime latestMonth;

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  static final DateTime _earliestMonth = DateTime(2000, 1);
  late final DateTime _initial;
  late int _year;

  @override
  void initState() {
    super.initState();
    var initial = DateTime(widget.initialMonth.year, widget.initialMonth.month);
    final latest = DateTime(widget.latestMonth.year, widget.latestMonth.month);
    if (initial.isAfter(latest)) initial = latest;
    if (initial.isBefore(_earliestMonth)) initial = _earliestMonth;
    _initial = initial;
    _year = initial.year;
  }

  bool _isDisabled(int month) {
    return DateTime(_year, month).isAfter(widget.latestMonth);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final currentMonth = DateTime(
      widget.latestMonth.year,
      widget.latestMonth.month,
    );
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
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
                      child: Text(
                        '选择月份',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                          height: 1.3,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('month-picker-close'),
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    _YearArrowButton(
                      key: const Key('month-picker-previous-year'),
                      icon: Icons.chevron_left_rounded,
                      tooltip: '上一年',
                      onPressed: _year > _earliestMonth.year
                          ? () => setState(() => _year--)
                          : null,
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '$_year年',
                          key: const Key('month-picker-year'),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                    _YearArrowButton(
                      key: const Key('month-picker-next-year'),
                      icon: Icons.chevron_right_rounded,
                      tooltip: '下一年',
                      onPressed: _year < widget.latestMonth.year
                          ? () => setState(() => _year++)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.45,
                  ),
                  itemBuilder: (context, index) {
                    final month = index + 1;
                    final monthDate = DateTime(_year, month);
                    final disabled = _isDisabled(month);
                    final selected =
                        _year == _initial.year && month == _initial.month;
                    final isCurrent =
                        _year == currentMonth.year &&
                        month == currentMonth.month;
                    return _MonthOption(
                      key: ValueKey('month-option-$_year-$month'),
                      month: month,
                      selected: selected,
                      disabled: disabled,
                      isCurrent: isCurrent,
                      onTap: disabled
                          ? null
                          : () => Navigator.of(context).pop(monthDate),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _YearArrowButton extends StatelessWidget {
  const _YearArrowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 24),
      style: IconButton.styleFrom(
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        disabledForegroundColor: colors.muted.withValues(alpha: 0.45),
        fixedSize: const Size(44, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.line),
        ),
      ),
    );
  }
}

class _MonthOption extends StatelessWidget {
  const _MonthOption({
    super.key,
    required this.month,
    required this.selected,
    required this.disabled,
    required this.isCurrent,
    required this.onTap,
  });

  final int month;
  final bool selected;
  final bool disabled;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(14);
    final Color background;
    final Color foreground;
    if (selected) {
      background = colors.actionBg;
      foreground = colors.onAction;
    } else if (disabled) {
      background = colors.surfaceMuted;
      foreground = colors.muted.withValues(alpha: 0.42);
    } else {
      background = colors.paper;
      foreground = colors.ink;
    }

    return Material(
      color: background,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: selected || disabled
                ? null
                : Border.all(color: colors.line),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$month月',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: foreground,
                  height: 1.2,
                ),
              ),
              if (isCurrent && !selected) ...[
                const SizedBox(width: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.terracotta,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
