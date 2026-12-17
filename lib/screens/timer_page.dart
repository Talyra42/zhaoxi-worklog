import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/work_log_controller.dart';
import '../logic/work_stats.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/brand_mark.dart';
import '../widgets/session_editor_sheet.dart';

class TimerPage extends StatelessWidget {
  const TimerPage({
    super.key,
    required this.controller,
    required this.onToggleTheme,
  });

  final WorkLogController controller;
  final ValueChanged<Brightness> onToggleTheme;

  Future<void> _startTimer(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.mediumImpact();
    try {
      await controller.startSession();
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('开始计时失败，请重试。你的记录没有被改动。')));
    }
  }

  Future<void> _stopTimer(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.mediumImpact();
    try {
      final record = await controller.stopSession();
      if (record == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('已记录本次工时 · ${formatDurationHuman(record.duration)}'),
          ),
        );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('结束计时失败，计时仍在继续，请重试。')));
    }
  }

  Future<void> _openManualEntry(BuildContext context, DateTime day) {
    return showSessionEditorSheet(
      context: context,
      controller: controller,
      day: day,
    );
  }

  Future<void> _editRecord(
    BuildContext context,
    DateTime day,
    WorkSegment segment,
  ) {
    return showSessionEditorSheet(
      context: context,
      controller: controller,
      day: day,
      session: segment.session,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    final now = controller.now();
    final active = controller.active;
    final segments = visibleSegmentsForDay(
      sessions: controller.sessions,
      active: active,
      now: now,
      day: now,
    );
    final todayTotal = segments.fold(
      Duration.zero,
      (sum, segment) => sum + segment.duration,
    );
    final elapsed = active == null || !now.isAfter(active.start)
        ? Duration.zero
        : now.difference(active.start);
    final startedEarlierDay =
        active != null && !isSameLocalDay(active.start, now);

    return Stack(
      children: [
        AmbientGlow(color: colors.warmGlow, opacity: isDark ? 0.24 : 0.34),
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
                    BrandHeader(onToggleTheme: onToggleTheme),
                    const SizedBox(height: 24),
                    Text(
                      formatYearMonthDayWithWeekday(now),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.inkSoft,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Semantics(
                      header: true,
                      child: Text(
                        '今天，记下每一刻',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                          height: 1.25,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _TimerCard(
                      running: active != null,
                      busy: controller.isBusy,
                      elapsed: elapsed,
                      activeStartedAt: active?.start,
                      startedEarlierDay: startedEarlierDay,
                      todayTotal: todayTotal,
                      onPressed: controller.isBusy
                          ? null
                          : () {
                              if (active != null) {
                                _stopTimer(context);
                              } else {
                                _startTimer(context);
                              }
                            },
                    ),
                    const SizedBox(height: 26),
                    _RecordsHeader(
                      count: segments.length,
                      enabled: !controller.isBusy,
                      onAdd: () => _openManualEntry(context, now),
                    ),
                    const SizedBox(height: 10),
                    if (segments.isEmpty)
                      const _EmptyTodayCard()
                    else
                      Column(
                        children: [
                          for (var i = 0; i < segments.length; i++) ...[
                            _TodayRecordCard(
                              segment: segments[i],
                              onEdit: segments[i].isOngoing || controller.isBusy
                                  ? null
                                  : () =>
                                        _editRecord(context, now, segments[i]),
                            ),
                            if (i != segments.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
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

class _TimerCard extends StatelessWidget {
  const _TimerCard({
    required this.running,
    required this.busy,
    required this.elapsed,
    required this.activeStartedAt,
    required this.startedEarlierDay,
    required this.todayTotal,
    required this.onPressed,
  });

  final bool running;
  final bool busy;
  final Duration elapsed;
  final DateTime? activeStartedAt;
  final bool startedEarlierDay;
  final Duration todayTotal;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    final startedAt = activeStartedAt;
    final String helper;
    if (startedAt == null) {
      helper = '';
    } else if (startedEarlierDay) {
      helper =
          '始于 ${formatDateFull(startedAt)} ${formatClock(startedAt)} · 跨日计时中';
    } else {
      helper = '开始于 ${formatClock(startedAt)}';
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroStart, colors.heroEnd],
        ),
        border: Border.all(color: colors.heroBorder),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.34 : 0.24),
            blurRadius: 28,
            offset: const Offset(0, 14),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _TimerCardPainter(colors: colors)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _StatusPill(running: running),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '今日累计 ${formatDurationHuman(todayTotal)}',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: colors.heroSub,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Text(
                    running ? '本次已记录' : '本次计时',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: colors.heroOn.withValues(alpha: 0.68),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: running
                        ? '本次已记录 ${formatDurationHuman(elapsed)}'
                        : '计时器，尚未开始',
                    child: ExcludeSemantics(
                      child: SizedBox(
                        width: double.infinity,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: Text(
                            formatStopwatch(elapsed),
                            key: const Key('timer-display'),
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 62,
                              fontWeight: FontWeight.w500,
                              color: colors.heroOn,
                              height: 1.05,
                              letterSpacing: 1.0,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 18,
                    child: Text(
                      helper,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: colors.heroSub,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _TimerToggleButton(
                    running: running,
                    busy: busy,
                    onPressed: onPressed,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.running});

  final bool running;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: running ? colors.coral : colors.heroPillBg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: running ? AppColors.onCoral : colors.heroPillDot,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            running ? '正在计时' : '准备开始',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: running ? AppColors.onCoral : colors.heroPillFg,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerToggleButton extends StatelessWidget {
  const _TimerToggleButton({
    required this.running,
    required this.busy,
    required this.onPressed,
  });

  final bool running;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = running ? colors.coral : colors.heroButtonBg;
    final foreground = running ? AppColors.onCoral : colors.heroButtonFg;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('timer-toggle-button'),
        onTap: busy ? null : onPressed,
        child: SizedBox(
          height: 56,
          child: Center(
            child: busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: foreground,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        size: 24,
                        color: foreground,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        running ? '结束并保存' : '开始计时',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: foreground,
                          letterSpacing: 0.2,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _TimerCardPainter extends CustomPainter {
  const _TimerCardPainter({required this.colors});

  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    // 右上角一抹暖色，像清晨透过窗的光。
    final warmPaint = Paint()
      ..color = colors.coral.withValues(alpha: 0.20)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
    canvas.drawCircle(Offset(size.width - 30, 24), 62, warmPaint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = colors.heroOn.withValues(alpha: 0.075);
    for (final radius in [92.0, 132.0, 172.0]) {
      canvas.drawCircle(Offset(size.width + 18, -14), radius, ringPaint);
    }

    final dotPaint = Paint()..color = colors.gold.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(size.width - 36, 36), 3.1, dotPaint);
    canvas.drawCircle(Offset(24, size.height - 60), 2.2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _TimerCardPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}

class _RecordsHeader extends StatelessWidget {
  const _RecordsHeader({
    required this.count,
    required this.enabled,
    required this.onAdd,
  });

  final int count;
  final bool enabled;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Text(
          '今天的记录',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: colors.ink,
            height: 1.3,
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              '$count 段',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.accent,
                height: 1.2,
              ),
            ),
          ),
        ],
        const Spacer(),
        TextButton.icon(
          key: const Key('add-manual-button'),
          onPressed: enabled ? onAdd : null,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('补记'),
          style: TextButton.styleFrom(
            foregroundColor: colors.accent,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }
}

class _EmptyTodayCard extends StatelessWidget {
  const _EmptyTodayCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const BrandMark(size: 27),
          ),
          const SizedBox(height: 11),
          Text(
            '今天还没有记录',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayRecordCard extends StatelessWidget {
  const _TodayRecordCard({required this.segment, required this.onEdit});

  final WorkSegment segment;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ongoing = segment.isOngoing;
    final secondary = StringBuffer(formatDurationHuman(segment.duration));
    if (ongoing) {
      secondary.write(' · 计时中');
    }
    if (segment.startsBeforeDay) {
      secondary.write(
        ' · 始于 ${formatDateFull(segment.session.start)} '
        '${formatClock(segment.session.start)}',
      );
    } else if (segment.endsAfterDay) {
      secondary.write(' · 跨日至 ${formatDateFull(segment.session.end)}');
    }

    final radius = BorderRadius.circular(18);
    return Container(
      decoration: BoxDecoration(
        color: ongoing ? colors.ongoingSurface : colors.surface,
        borderRadius: radius,
        border: Border.all(color: ongoing ? colors.ongoingBorder : colors.line),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: ongoing ? null : onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: ongoing ? colors.brand : colors.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    ongoing
                        ? Icons.hourglass_bottom_rounded
                        : Icons.schedule_rounded,
                    size: 21,
                    color: ongoing ? colors.onBrand : colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatClock(segment.start)} – ${formatClock(segment.end)}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          height: 1.25,
                          letterSpacing: 0.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        secondary.toString(),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5,
                          fontWeight: ongoing
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: ongoing ? colors.accent : colors.inkSoft,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!ongoing) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: '编辑这段记录',
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: colors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
