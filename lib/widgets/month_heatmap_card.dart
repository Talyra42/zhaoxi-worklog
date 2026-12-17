import 'package:flutter/material.dart';

import '../logic/work_stats.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// 以「周一到周日」为列的自然月热力图日历。
class MonthHeatmapCard extends StatelessWidget {
  const MonthHeatmapCard({
    super.key,
    required this.year,
    required this.month,
    required this.dailyTotals,
    required this.now,
    required this.onDayTap,
  });

  final int year;
  final int month;
  final Map<DateTime, Duration> dailyTotals;
  final DateTime now;
  final ValueChanged<DateTime> onDayTap;

  static const List<String> _weekdayLabels = [
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final firstDay = DateTime(year, month, 1);
    final leadingEmpty = firstDay.weekday - 1;
    final totalDays = daysInMonth(year, month);
    final cellCount = ((leadingEmpty + totalDays + 6) ~/ 7) * 7;
    final today = dayStartOf(now);
    final isDark = colors.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.line),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.22 : 0.045),
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '每日热力',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  height: 1.3,
                ),
              ),
              const Spacer(),
              Text(
                '单位：小时',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: colors.inkSoft,
                  height: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final label in _weekdayLabels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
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
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingEmpty + 1;
              if (dayNumber < 1 || dayNumber > totalDays) {
                return const SizedBox.shrink();
              }
              final day = DateTime(year, month, dayNumber);
              final duration = dailyTotals[day] ?? Duration.zero;
              final future = day.isAfter(today);
              final isToday = day == today;
              return _HeatCell(
                key: ValueKey('heat-day-$year-$month-$dayNumber'),
                date: day,
                duration: duration,
                isToday: isToday,
                isFuture: future,
                onTap: future ? null : () => onDayTap(day),
              );
            },
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: colors.heatColors[0],
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: colors.line),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '无记录',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: colors.inkSoft,
                  height: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                '少',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: colors.inkSoft,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 6),
              for (var level = 1; level <= 5; level++) ...[
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: colors.heatColors[level],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                if (level != 5) const SizedBox(width: 4),
              ],
              const SizedBox(width: 6),
              Text(
                '多',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: colors.inkSoft,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({
    super.key,
    required this.date,
    required this.duration,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime date;
  final Duration duration;
  final bool isToday;
  final bool isFuture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    final level = heatLevelFor(duration);
    final foreground = colors.heatForegrounds[level];
    final background = isFuture && level == 0
        ? colors.heatFutureBackground
        : colors.heatColors[level];
    final dateColor = isFuture && level == 0
        ? colors.heatFutureText
        : level == 0
        ? colors.inkSoft
        : foreground;
    final todayBorderColor = level >= 4
        ? (isDark ? colors.ink : colors.gold)
        : colors.accent;
    final hours = formatHoursDecimal(duration, compactPositive: true);
    final durationLabel = duration.inSeconds > 0
        ? formatDurationHuman(duration)
        : '无工时记录';
    final semanticLabel =
        '${formatDateWithWeekday(date)}，$durationLabel${isToday ? '，今天' : ''}';

    return Semantics(
      button: !isFuture,
      enabled: !isFuture,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(11),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: isToday
                  ? Border.all(color: todayBorderColor, width: 1.6)
                  : null,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                    color: dateColor,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 1.5),
                if (level > 0)
                  Text(
                    hours,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.3,
                      fontWeight: FontWeight.w600,
                      color: foreground.withValues(alpha: 0.92),
                      height: 1.1,
                      letterSpacing: -0.05,
                    ),
                  )
                else
                  const SizedBox(height: 10.2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
