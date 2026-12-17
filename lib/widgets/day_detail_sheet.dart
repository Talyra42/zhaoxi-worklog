import 'package:flutter/material.dart';

import '../logic/work_log_controller.dart';
import '../logic/work_stats.dart';
import '../models/work_session.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'brand_mark.dart';
import 'session_editor_sheet.dart';

Future<void> showDayDetailSheet({
  required BuildContext context,
  required WorkLogController controller,
  required DateTime day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.of(context).barrier,
    builder: (context) {
      return _DayDetailSheet(controller: controller, day: day);
    },
  );
}

class _DayDetailSheet extends StatelessWidget {
  const _DayDetailSheet({required this.controller, required this.day});

  final WorkLogController controller;
  final DateTime day;

  Future<void> _addRecord(BuildContext context) {
    return showSessionEditorSheet(
      context: context,
      controller: controller,
      day: day,
    );
  }

  Future<void> _editRecord(BuildContext context, WorkSegment segment) {
    return showSessionEditorSheet(
      context: context,
      controller: controller,
      day: day,
      session: segment.session,
    );
  }

  Future<void> _deleteRecord(BuildContext context, WorkSession session) async {
    final messenger = ScaffoldMessenger.of(context);
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('删除这段记录？'),
          content: Text(
            '${formatDateWithYear(session.start)} ${formatClock(session.start)}'
            ' 至 ${formatDateWithYear(session.end)} ${formatClock(session.end)}\n\n'
            '删除后，月度统计和热力图会同步更新。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              key: const Key('confirm-delete-button'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.danger,
                foregroundColor: colors.onDanger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await controller.deleteSession(session.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('已删除这段工时记录')));
    } on WorkLogValidationException catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('删除失败，请重试')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colors = context.colors;
        final now = controller.now();
        final segments = visibleSegmentsForDay(
          sessions: controller.sessions,
          active: controller.active,
          now: now,
          day: day,
        );
        final total = segments.fold(
          Duration.zero,
          (sum, segment) => sum + segment.duration,
        );
        final futureDay = dayStartOf(day).isAfter(dayStartOf(now));
        final canAdd = !futureDay && !controller.isBusy;
        final locked = controller.isBusy;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: ColoredBox(
            key: const Key('day-detail-sheet'),
            color: colors.surface,
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.86,
                ),
                child: SingleChildScrollView(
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    formatDateWithWeekday(day),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: colors.ink,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  segments.isEmpty
                                      ? '还没有工时记录'
                                      : '当日合计 ${formatDurationHuman(total)}',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: colors.inkSoft,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: const Key('day-sheet-close-button'),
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
                      const SizedBox(height: 15),
                      if (segments.isEmpty)
                        _EmptyDayCard(futureDay: futureDay)
                      else
                        for (var i = 0; i < segments.length; i++) ...[
                          _DaySegmentCard(
                            segment: segments[i],
                            actionsEnabled: !locked,
                            onEdit: () => _editRecord(context, segments[i]),
                            onDelete: () =>
                                _deleteRecord(context, segments[i].session),
                          ),
                          if (i != segments.length - 1)
                            const SizedBox(height: 10),
                        ],
                      if (canAdd) ...[
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const Key('day-add-session-button'),
                          onPressed: () => _addRecord(context),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('补记一段'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  const _EmptyDayCard({required this.futureDay});

  final bool futureDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 23, 20, 23),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const BrandMark(size: 26),
          ),
          const SizedBox(height: 10),
          Text(
            futureDay ? '这一天还没到来' : '这一天没有工时记录',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            futureDay ? '等这一天到来后，再来记下工时吧。' : '可以补记一段，也可以直接关闭。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: colors.inkSoft,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _DaySegmentCard extends StatelessWidget {
  const _DaySegmentCard({
    required this.segment,
    required this.actionsEnabled,
    required this.onEdit,
    required this.onDelete,
  });

  final WorkSegment segment;
  final bool actionsEnabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ongoing = segment.isOngoing;
    final secondary = StringBuffer(formatDurationHuman(segment.duration));
    if (ongoing) {
      secondary.write(' · 计时中');
      if (segment.startsBeforeDay) {
        secondary.write(
          ' · 始于 ${formatDateFull(segment.session.start)} '
          '${formatClock(segment.session.start)}',
        );
      }
    } else {
      if (segment.startsBeforeDay) {
        secondary.write(
          ' · 始于 ${formatDateFull(segment.session.start)} '
          '${formatClock(segment.session.start)}',
        );
      }
      if (segment.endsAfterDay) {
        secondary.write(
          ' · 至 ${formatDateFull(segment.session.end)} '
          '${formatClock(segment.session.end)}',
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: ongoing ? colors.ongoingSurface : colors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ongoing ? colors.ongoingBorder : colors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 12),
          Container(
            width: 4,
            height: 42,
            decoration: BoxDecoration(
              color: ongoing ? colors.coral : colors.brandMid,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: ongoing || !actionsEnabled ? null : onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatClock(segment.start)} – ${formatClock(segment.end)}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        height: 1.25,
                        letterSpacing: 0.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      secondary.toString(),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        fontWeight: ongoing ? FontWeight.w600 : FontWeight.w400,
                        color: ongoing ? colors.accent : colors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ongoing)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: colors.coralSoft,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                '进行中',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.warmTagText,
                  height: 1.2,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const Key('day-edit-button'),
                    tooltip: '编辑记录',
                    onPressed: actionsEnabled ? onEdit : null,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    color: colors.inkSoft,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 40,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    key: const Key('day-delete-button'),
                    tooltip: '删除记录',
                    onPressed: actionsEnabled ? onDelete : null,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    color: colors.danger,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 40,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
