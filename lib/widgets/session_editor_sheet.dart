import 'package:flutter/material.dart';

import '../logic/work_log_controller.dart';
import '../logic/work_stats.dart';
import '../models/work_session.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'time_picker_sheet.dart';

/// 打开「补记 / 编辑记录」底部面板。
///
/// 编辑时 [session] 为原始完整记录（可能跨日）；新增时使用 [day] 作为默认日期。
Future<void> showSessionEditorSheet({
  required BuildContext context,
  required WorkLogController controller,
  required DateTime day,
  WorkSession? session,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.of(context).barrier,
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: _SessionEditorSheet(
          controller: controller,
          day: day,
          session: session,
        ),
      );
    },
  );
}

class _SessionEditorSheet extends StatefulWidget {
  const _SessionEditorSheet({
    required this.controller,
    required this.day,
    required this.session,
  });

  final WorkLogController controller;
  final DateTime day;
  final WorkSession? session;

  @override
  State<_SessionEditorSheet> createState() => _SessionEditorSheetState();
}

class _SessionEditorSheetState extends State<_SessionEditorSheet> {
  static final DateTime _firstSelectableDate = DateTime(2000, 1, 1);

  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String? _formError;

  bool get _isEditing => widget.session != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.session;
    if (existing != null) {
      _start = existing.start;
      _end = existing.end;
    } else {
      final defaults = suggestManualInterval(
        day: widget.day,
        now: widget.controller.now(),
        sessions: widget.controller.sessions,
        active: widget.controller.active,
      );
      _start = defaults.start;
      _end = defaults.end;
    }
  }

  String? _clientValidation(DateTime now) {
    if (!_end.isAfter(_start)) return '结束时间需要晚于开始时间';
    if (_end.isAfter(now)) return '结束时间不能晚于现在';
    return null;
  }

  Future<void> _pickDate({required bool isStart}) async {
    if (_saving) return;
    final now = widget.controller.now();
    final current = isStart ? _start : _end;
    final lastDate = dayStartOf(now);
    var initialDate = dayStartOf(current);
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    if (initialDate.isBefore(_firstSelectableDate)) {
      initialDate = _firstSelectableDate;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: _firstSelectableDate,
      lastDate: lastDate,
      helpText: isStart ? '选择开始日期' : '选择结束日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _formError = null;
      if (isStart) {
        _start = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _start.hour,
          _start.minute,
        );
      } else {
        _end = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _end.hour,
          _end.minute,
        );
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    if (_saving) return;
    final current = isStart ? _start : _end;
    final picked = await showAppTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      title: isStart ? '选择开始时间' : '选择结束时间',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _formError = null;
      if (isStart) {
        _start = DateTime(
          _start.year,
          _start.month,
          _start.day,
          picked.hour,
          picked.minute,
        );
      } else {
        _end = DateTime(
          _end.year,
          _end.month,
          _end.day,
          picked.hour,
          picked.minute,
        );
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final now = widget.controller.now();
    final clientError = _clientValidation(now);
    if (clientError != null) {
      setState(() => _formError = clientError);
      return;
    }
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final existing = widget.session;
      if (existing == null) {
        await widget.controller.addSession(start: _start, end: _end);
      } else {
        await widget.controller.updateSession(
          id: existing.id,
          start: _start,
          end: _end,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on WorkLogValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = '保存失败，请重试';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.session;
    if (existing == null || _saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final colors = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('删除这段记录？'),
          content: Text(
            '${formatDateWithYear(existing.start)} ${formatClock(existing.start)}'
            ' 至 ${formatDateWithYear(existing.end)} ${formatClock(existing.end)}\n\n'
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
    if (confirmed != true || !mounted) return;
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await widget.controller.deleteSession(existing.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('已删除这段工时记录')));
    } on WorkLogValidationException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = '删除失败，请重试';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: ColoredBox(
        key: const Key('session-editor-sheet'),
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.9,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final now = widget.controller.now();
                  final clientError = _clientValidation(now);
                  final errorText = _formError ?? clientError;
                  final locked = _saving || widget.controller.isBusy;
                  final duration = _end.isAfter(_start)
                      ? _end.difference(_start)
                      : Duration.zero;
                  final crossesDay =
                      !isSameLocalDay(_start, _end) && _end.isAfter(_start);

                  return Column(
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
                                _isEditing ? '编辑记录' : '补记一段工时',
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
                            key: const Key('editor-close-button'),
                            tooltip: '关闭',
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded, size: 22),
                            style: IconButton.styleFrom(
                              backgroundColor: colors.surfaceMuted,
                              foregroundColor: colors.inkSoft,
                              minimumSize: const Size(38, 38),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isEditing
                            ? '调整开始和结束时间，修改会自动计入月度统计。'
                            : '按实际开始和结束时间补记，可以跨日。',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: colors.inkSoft,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _TimeInputCard(
                        label: '开始',
                        icon: Icons.play_arrow_rounded,
                        dateText: formatDateWithYear(_start),
                        timeText: formatClock(_start),
                        enabled: !locked,
                        onDateTap: () => _pickDate(isStart: true),
                        onTimeTap: () => _pickTime(isStart: true),
                        dateKey: const Key('start-date-button'),
                        timeKey: const Key('start-time-button'),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.paper,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.arrow_downward_rounded,
                              size: 16,
                              color: colors.inkSoft,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _TimeInputCard(
                        label: '结束',
                        icon: Icons.stop_rounded,
                        dateText: formatDateWithYear(_end),
                        timeText: formatClock(_end),
                        enabled: !locked,
                        onDateTap: () => _pickDate(isStart: false),
                        onTimeTap: () => _pickTime(isStart: false),
                        dateKey: const Key('end-date-button'),
                        timeKey: const Key('end-time-button'),
                      ),
                      const SizedBox(height: 14),
                      if (errorText != null)
                        _ErrorNotice(
                          key: const Key('editor-error'),
                          message: errorText,
                        )
                      else ...[
                        _DurationPreview(duration: duration),
                        if (crossesDay) ...[
                          const SizedBox(height: 9),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.info_outline_rounded,
                                  size: 14,
                                  color: colors.inkSoft,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '跨日记录会按自然日拆分，分别计入对应月份的统计。',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                    color: colors.inkSoft,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                      const SizedBox(height: 18),
                      if (_isEditing)
                        Row(
                          children: [
                            TextButton.icon(
                              key: const Key('delete-session-button'),
                              onPressed: locked ? null : _delete,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                              ),
                              label: const Text('删除'),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.danger,
                                minimumSize: const Size(0, 52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SaveButton(
                                saving: _saving,
                                onPressed: locked || clientError != null
                                    ? null
                                    : _save,
                              ),
                            ),
                          ],
                        )
                      else
                        _SaveButton(
                          saving: _saving,
                          onPressed: locked || clientError != null
                              ? null
                              : _save,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeInputCard extends StatelessWidget {
  const _TimeInputCard({
    required this.label,
    required this.icon,
    required this.dateText,
    required this.timeText,
    required this.enabled,
    required this.onDateTap,
    required this.onTimeTap,
    required this.dateKey,
    required this.timeKey,
  });

  final String label;
  final IconData icon;
  final String dateText;
  final String timeText;
  final bool enabled;
  final VoidCallback onDateTap;
  final VoidCallback onTimeTap;
  final Key dateKey;
  final Key timeKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: colors.accent),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  height: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PickerButton(
                  buttonKey: dateKey,
                  icon: Icons.calendar_today_outlined,
                  text: dateText,
                  onTap: enabled ? onDateTap : null,
                  textStyle: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: colors.ink,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 102,
                child: _PickerButton(
                  buttonKey: timeKey,
                  icon: Icons.schedule_rounded,
                  text: timeText,
                  onTap: enabled ? onTimeTap : null,
                  textStyle: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    height: 1.2,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.buttonKey,
    required this.icon,
    required this.text,
    required this.onTap,
    required this.textStyle,
  });

  final Key buttonKey;
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.line),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: colors.inkSoft),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DurationPreview extends StatelessWidget {
  const _DurationPreview({required this.duration});

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_bottom_rounded, size: 18, color: colors.accent),
          const SizedBox(width: 8),
          Text(
            '本次时长',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colors.inkSoft,
              height: 1.3,
            ),
          ),
          const Spacer(),
          Text(
            formatDurationHuman(duration),
            key: const Key('editor-duration-preview'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: colors.accent,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: colors.dangerSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 17,
              color: colors.danger,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: colors.danger,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saving, required this.onPressed});

  final bool saving;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      key: const Key('save-session-button'),
      onPressed: onPressed,
      child: saving
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: colors.onAction,
              ),
            )
          : const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 19),
                SizedBox(width: 6),
                Text('保存记录'),
              ],
            ),
    );
  }
}
