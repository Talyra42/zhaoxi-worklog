import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/work_log_controller.dart';
import '../logic/work_stats.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/brand_mark.dart';
import '../widgets/day_detail_sheet.dart';
import '../widgets/month_heatmap_card.dart';
import '../widgets/month_picker_sheet.dart';

class MonthPage extends StatefulWidget {
  const MonthPage({
    super.key,
    required this.controller,
    required this.onToggleTheme,
  });

  final WorkLogController controller;
  final ValueChanged<Brightness> onToggleTheme;

  @override
  State<MonthPage> createState() => _MonthPageState();
}

class _MonthPageState extends State<MonthPage> {
  static final DateTime _earliestMonth = DateTime(2000, 1);

  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = widget.controller.now();
    _year = now.year;
    _month = now.month;
  }

  bool _canGoPrevious() {
    return DateTime(_year, _month).isAfter(_earliestMonth);
  }

  bool _canGoNext(DateTime now) {
    return DateTime(_year, _month).isBefore(DateTime(now.year, now.month));
  }

  void _setMonth(int year, int month) {
    setState(() {
      _year = year;
      _month = month;
    });
  }

  void _stepMonth(int delta, DateTime now) {
    final candidate = DateTime(_year, _month + delta);
    if (candidate.isAfter(DateTime(now.year, now.month)) ||
        candidate.isBefore(_earliestMonth)) {
      return;
    }
    HapticFeedback.selectionClick();
    _setMonth(candidate.year, candidate.month);
  }

  void _goToCurrent(DateTime now) {
    HapticFeedback.selectionClick();
    _setMonth(now.year, now.month);
  }

  Future<void> _pickMonth(DateTime now) async {
    final picked = await showMonthPickerSheet(
      context: context,
      initialMonth: DateTime(_year, _month),
      latestMonth: DateTime(now.year, now.month),
    );
    if (picked == null || !mounted) return;
    _setMonth(picked.year, picked.month);
  }

  Future<void> _openDay(DateTime day) {
    return showDayDetailSheet(
      context: context,
      controller: widget.controller,
      day: day,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    final controller = widget.controller;
    final now = controller.now();
    final currentMonth = DateTime(now.year, now.month);
    final selectedMonth = DateTime(_year, _month);
    final isCurrentMonth = selectedMonth == currentMonth;
    final stats = calculateMonthStats(
      sessions: controller.sessions,
      active: controller.active,
      now: now,
      year: _year,
      month: _month,
    );

    // 只有已经结束的月份才与上个月做完整月份对比；本月尚在进行中，
    // 用半个月去对比上个月整月会给出误导性的结论。
    Duration? previousTotal;
    if (!isCurrentMonth) {
      final prevMonth = previousMonthOf(_year, _month);
      previousTotal = calculateMonthStats(
        sessions: controller.sessions,
        active: controller.active,
        now: now,
        year: prevMonth.year,
        month: prevMonth.month,
      ).total;
    }
    final canGoPrevious = _canGoPrevious();
    final canGoNext = _canGoNext(now);

    return Stack(
      children: [
        AmbientGlow(
          alignment: Alignment.topLeft,
          color: colors.coolGlow,
          opacity: isDark ? 0.22 : 0.36,
          size: 330,
        ),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              104 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BrandHeader(onToggleTheme: widget.onToggleTheme),
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '月度概览',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: colors.inkSoft,
                                  letterSpacing: 0.4,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Semantics(
                                button: true,
                                label:
                                    '选择月份，当前${formatMonthTitle(_year, _month)}',
                                child: InkWell(
                                  key: const Key('month-picker-button'),
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _pickMonth(now),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      0,
                                      2,
                                      4,
                                      2,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            formatMonthTitle(_year, _month),
                                            key: const Key('month-title'),
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 30,
                                              fontWeight: FontWeight.w700,
                                              color: colors.ink,
                                              height: 1.25,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 25,
                                            color: colors.inkSoft,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _MonthArrowButton(
                          key: const Key('month-previous-button'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: '上个月',
                          onPressed: canGoPrevious
                              ? () => _stepMonth(-1, now)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        _MonthArrowButton(
                          key: const Key('month-next-button'),
                          icon: Icons.chevron_right_rounded,
                          tooltip: '下个月',
                          onPressed: canGoNext
                              ? () => _stepMonth(1, now)
                              : null,
                        ),
                      ],
                    ),
                    if (!isCurrentMonth)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 2),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const Key('back-to-current-month'),
                            onPressed: () => _goToCurrent(now),
                            icon: const Icon(Icons.today_rounded, size: 15),
                            label: const Text('回到本月'),
                            style: TextButton.styleFrom(
                              backgroundColor: colors.accentSoft,
                              foregroundColor: colors.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 15),
                    _MonthSummaryCard(
                      stats: stats,
                      previousTotal: previousTotal,
                    ),
                    const SizedBox(height: 16),
                    MonthHeatmapCard(
                      year: _year,
                      month: _month,
                      dailyTotals: stats.dailyTotals,
                      now: now,
                      onDayTap: _openDay,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  const _MonthArrowButton({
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
        backgroundColor: colors.surface,
        foregroundColor: colors.ink,
        disabledForegroundColor: colors.muted.withValues(alpha: 0.38),
        fixedSize: const Size(43, 43),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.line),
        ),
      ),
    );
  }
}

class _MonthSummaryCard extends StatelessWidget {
  const _MonthSummaryCard({required this.stats, required this.previousTotal});

  final MonthStats stats;
  final Duration? previousTotal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.line),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.22 : 0.05),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '本月总工时',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colors.inkSoft,
                            letterSpacing: 0.2,
                            height: 1.3,
                          ),
                        ),
                        if (previousTotal != null &&
                            previousTotal!.inSeconds > 0)
                          _TrendChip(
                            current: stats.total,
                            previous: previousTotal!,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatHoursDecimal(
                              stats.total,
                              compactPositive: true,
                            ),
                            key: const Key('stat-total-hours'),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 56,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              height: 1.02,
                              letterSpacing: -1.4,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Text(
                              '小时',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: colors.inkSoft,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.summaryIconStart, colors.summaryIconEnd],
                  ),
                  border: Border.all(color: colors.line),
                ),
                alignment: Alignment.center,
                child: BrandMark(
                  size: 28,
                  color: colors.accent,
                  accent: colors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: colors.line),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.calendar_today_rounded,
                  label: '办公天数',
                  value: '${stats.officeDays}',
                  unit: '天',
                  valueKey: const Key('stat-office-days'),
                ),
              ),
              Container(width: 1, height: 42, color: colors.line),
              Expanded(
                child: _MetricTile(
                  icon: Icons.balance_rounded,
                  label: '日均工时',
                  value: formatHoursDecimal(
                    stats.averagePerOfficeDay,
                    compactPositive: true,
                  ),
                  unit: '小时',
                  valueKey: const Key('stat-average-hours'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendChip extends StatelessWidget {
  const _TrendChip({required this.current, required this.previous});

  final Duration current;
  final Duration previous;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final diffSeconds = current.inSeconds - previous.inSeconds;
    final isUp = diffSeconds > 0;
    final isDown = diffSeconds < 0;
    final background = isUp ? colors.accentSoft : colors.paper;
    final foreground = isUp ? colors.accent : colors.inkSoft;
    final delta = formatHoursDelta(current, previous);
    final spoken = diffSeconds == 0
        ? '与上月持平'
        : isUp
        ? '较上月增加 ${delta.replaceFirst('+', '')} 小时'
        : '较上月减少 ${delta.replaceFirst('−', '')} 小时';
    return Semantics(
      label: spoken,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isUp
                  ? Icons.trending_up_rounded
                  : isDown
                  ? Icons.trending_down_rounded
                  : Icons.trending_flat_rounded,
              size: 13,
              color: foreground,
            ),
            const SizedBox(width: 3),
            ExcludeSemantics(
              child: Text(
                '较上月 $delta h',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.valueKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: colors.accent),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colors.inkSoft,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      key: valueKey,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        unit,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: colors.inkSoft,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
