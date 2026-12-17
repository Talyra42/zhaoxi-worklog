const List<String> _weekdays = [
  '星期一',
  '星期二',
  '星期三',
  '星期四',
  '星期五',
  '星期六',
  '星期日',
];

String twoDigits(int value) => value.toString().padLeft(2, '0');

String weekdayLabel(DateTime date) => _weekdays[date.weekday - 1];

String shortWeekdayLabel(DateTime date) =>
    _weekdays[date.weekday - 1].substring(2);

String formatMonthTitle(int year, int month) => '$year年$month月';

String formatDateFull(DateTime date) => '${date.month}月${date.day}日';

String formatDateWithWeekday(DateTime date) {
  return '${formatDateFull(date)} · ${weekdayLabel(date)}';
}

String formatDateWithYear(DateTime date) {
  return '${date.year}年${date.month}月${date.day}日';
}

String formatYearMonthDayWithWeekday(DateTime date) {
  return '${date.year}年${date.month}月${date.day}日 · ${weekdayLabel(date)}';
}

String formatClock(DateTime date) =>
    '${twoDigits(date.hour)}:${twoDigits(date.minute)}';

String formatClockWithSeconds(DateTime date) {
  return '${formatClock(date)}:${twoDigits(date.second)}';
}

String formatShortDateTime(DateTime date, {int? referenceYear}) {
  final year = referenceYear ?? DateTime.now().year;
  final datePart = date.year == year
      ? formatDateFull(date)
      : formatDateWithYear(date);
  return '$datePart ${formatClock(date)}';
}

/// 计时器主数字，小时不截断（超过 99 小时也完整显示）。
String formatStopwatch(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
}

/// 记录和详情里使用的易读时长，向下取整到分钟。
String formatDurationHuman(Duration duration) {
  if (duration.inSeconds <= 0) return '0 分钟';
  final totalMinutes = duration.inSeconds ~/ 60;
  if (totalMinutes == 0) return '不足 1 分钟';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes 分钟';
  if (minutes == 0) return '$hours 小时';
  return '$hours 小时 $minutes 分';
}

/// 统计数字使用十进制小时并保留 1 位小数。
String formatHoursDecimal(Duration duration, {bool compactPositive = false}) {
  final raw = duration.inSeconds <= 0 ? 0.0 : duration.inSeconds / 3600;
  final text = raw.toStringAsFixed(1);
  if (compactPositive && raw > 0 && text == '0.0') return '<0.1';
  return text;
}

/// 与上月比较所用的带符号小时数，例如 `+6.2` / `−1.5`。
String formatHoursDelta(Duration current, Duration previous) {
  final diffSeconds = (current.inSeconds - previous.inSeconds) / 3600;
  if (diffSeconds.abs() < 0.05) return '0.0';
  if (diffSeconds > 0) return '+${diffSeconds.toStringAsFixed(1)}';
  return '−${diffSeconds.abs().toStringAsFixed(1)}';
}
