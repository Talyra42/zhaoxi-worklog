import '../models/work_session.dart';

/// 以本地自然日零点为键，返回某一天在原始记录中的一段。
class WorkSegment {
  const WorkSegment({
    required this.session,
    required this.start,
    required this.end,
    required this.isOngoing,
  });

  final WorkSession session;
  final DateTime start;
  final DateTime end;
  final bool isOngoing;

  Duration get duration => end.difference(start);

  /// 原始记录早于这一天开始。
  bool get startsBeforeDay => session.start.isBefore(start);

  /// 原始记录晚于这一天结束（包含仍在进行、已跨过午夜的计时）。
  bool get endsAfterDay => session.end.isAfter(end);

  bool get isClipped => startsBeforeDay || endsAfterDay;
}

class MonthStats {
  const MonthStats({
    required this.year,
    required this.month,
    required this.total,
    required this.officeDays,
    required this.averagePerOfficeDay,
    required this.dailyTotals,
  });

  final int year;
  final int month;
  final Duration total;
  final int officeDays;
  final Duration averagePerOfficeDay;

  /// 包含当月每一天；没有记录的日子为 `Duration.zero`。
  final Map<DateTime, Duration> dailyTotals;
}

DateTime dayStartOf(DateTime dateTime) {
  return DateTime(dateTime.year, dateTime.month, dateTime.day);
}

DateTime nextDayStart(DateTime dayStart) {
  return DateTime(dayStart.year, dayStart.month, dayStart.day + 1);
}

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

bool isSameLocalDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// 把仍在进行的计时视作一段「开始到此刻」的临时记录，用于实时统计。
List<WorkSession> includeActiveSession({
  required Iterable<WorkSession> sessions,
  ActiveSession? active,
  required DateTime now,
}) {
  final result = <WorkSession>[
    for (final session in sessions)
      if (session.end.isAfter(session.start)) session,
  ];
  if (active != null) {
    final end = now.isAfter(active.start) ? now : active.start;
    result.add(WorkSession(id: active.id, start: active.start, end: end));
  }
  result.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    if (byStart != 0) return byStart;
    final byEnd = a.end.compareTo(b.end);
    if (byEnd != 0) return byEnd;
    return a.id.compareTo(b.id);
  });
  return result;
}

/// 把已经包含进行中计时的记录按本地自然日拆分。
///
/// 跨午夜、跨月、跨年都分别计入各自所在的自然日；DST 时区的日长由本地
/// 零点构造，避免用固定的 24 小时错误切分。
Map<DateTime, Duration> splitDurationByDay(Iterable<WorkSession> sessions) {
  final totals = <DateTime, Duration>{};
  for (final session in sessions) {
    if (!session.end.isAfter(session.start)) continue;
    var cursor = dayStartOf(session.start);
    while (cursor.isBefore(session.end)) {
      final next = nextDayStart(cursor);
      final segmentStart = session.start.isAfter(cursor)
          ? session.start
          : cursor;
      final segmentEnd = session.end.isBefore(next) ? session.end : next;
      if (segmentEnd.isAfter(segmentStart)) {
        totals.update(
          cursor,
          (value) => value + segmentEnd.difference(segmentStart),
          ifAbsent: () => segmentEnd.difference(segmentStart),
        );
      }
      cursor = next;
    }
  }
  return totals;
}

MonthStats calculateMonthStats({
  required Iterable<WorkSession> sessions,
  ActiveSession? active,
  required DateTime now,
  required int year,
  required int month,
}) {
  final effective = includeActiveSession(
    sessions: sessions,
    active: active,
    now: now,
  );
  final byDay = splitDurationByDay(effective);
  final totals = <DateTime, Duration>{
    for (var day = 1; day <= daysInMonth(year, month); day++)
      DateTime(year, month, day): Duration.zero,
  };
  var total = Duration.zero;
  var officeDays = 0;
  for (final entry in totals.keys.toList()) {
    final duration = byDay[entry] ?? Duration.zero;
    totals[entry] = duration;
    if (duration > Duration.zero) {
      officeDays++;
      total += duration;
    }
  }
  final average = officeDays == 0
      ? Duration.zero
      : Duration(microseconds: total.inMicroseconds ~/ officeDays);
  return MonthStats(
    year: year,
    month: month,
    total: total,
    officeDays: officeDays,
    averagePerOfficeDay: average,
    dailyTotals: totals,
  );
}

/// 某一天对应的所有切片，按开始时间排序。
List<WorkSegment> segmentsForDay(
  Iterable<WorkSession> effectiveSessions,
  DateTime day,
) {
  final startOfDay = dayStartOf(day);
  final endOfDay = nextDayStart(startOfDay);
  final result = <WorkSegment>[];
  for (final session in effectiveSessions) {
    if (!session.end.isAfter(session.start)) continue;
    if (!session.end.isAfter(startOfDay) || !session.start.isBefore(endOfDay)) {
      continue;
    }
    final start = session.start.isAfter(startOfDay)
        ? session.start
        : startOfDay;
    final end = session.end.isBefore(endOfDay) ? session.end : endOfDay;
    if (end.isAfter(start)) {
      result.add(
        WorkSegment(session: session, start: start, end: end, isOngoing: false),
      );
    }
  }
  result.sort((a, b) => a.start.compareTo(b.start));
  return result;
}

/// 带「进行中」标记的日切片；仅用于界面展示。
List<WorkSegment> visibleSegmentsForDay({
  required Iterable<WorkSession> sessions,
  ActiveSession? active,
  required DateTime now,
  required DateTime day,
}) {
  final effective = includeActiveSession(
    sessions: sessions,
    active: active,
    now: now,
  );
  final segments = segmentsForDay(effective, day);
  final activeId = active?.id;
  if (activeId == null) return segments;
  return [
    for (final segment in segments)
      WorkSegment(
        session: segment.session,
        start: segment.start,
        end: segment.end,
        isOngoing: segment.session.id == activeId,
      ),
  ];
}

/// 为「补记一段」挑选不会与现有记录冲突的默认时间。
///
/// 空白的过去日期默认 09:00–18:00；今天默认最近一小时（避开正在进行的计时
/// 和已有记录）。如果首选时段被占用，就在当天空闲时段中找一个合理窗口，
/// 让用户打开表单后可以直接保存，而不是先处理一个必然出现的重叠错误。
({DateTime start, DateTime end}) suggestManualInterval({
  required DateTime day,
  required DateTime now,
  required Iterable<WorkSession> sessions,
  ActiveSession? active,
}) {
  final selectedDay = dayStartOf(day);
  final today = dayStartOf(now);
  final nineToSix = (
    start: DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 9),
    end: DateTime(selectedDay.year, selectedDay.month, selectedDay.day, 18),
  );
  if (selectedDay.isAfter(today)) return nineToSix;

  final isToday = selectedDay == today;
  final nextMidnight = nextDayStart(selectedDay);
  final nowAtMinute = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
  );
  final limit = isToday ? nowAtMinute : nextMidnight;
  if (!limit.isAfter(selectedDay)) return (start: limit, end: limit);

  // 把已完成记录与进行中的计时裁到所选日期内，再合并为有序的占用区间。
  final occupied = <({DateTime start, DateTime end})>[];
  for (final session in sessions) {
    final start = session.start.isAfter(selectedDay)
        ? session.start
        : selectedDay;
    final end = session.end.isBefore(limit) ? session.end : limit;
    if (end.isAfter(start)) occupied.add((start: start, end: end));
  }
  if (active != null) {
    final start = active.start.isAfter(selectedDay)
        ? active.start
        : selectedDay;
    if (limit.isAfter(start)) occupied.add((start: start, end: limit));
  }
  occupied.sort((a, b) => a.start.compareTo(b.start));
  final merged = <({DateTime start, DateTime end})>[];
  for (final interval in occupied) {
    if (merged.isEmpty || interval.start.isAfter(merged.last.end)) {
      merged.add(interval);
    } else if (interval.end.isAfter(merged.last.end)) {
      merged[merged.length - 1] = (start: merged.last.start, end: interval.end);
    }
  }

  final gaps = <({DateTime start, DateTime end})>[];
  var cursor = selectedDay;
  for (final interval in merged) {
    if (interval.start.isAfter(cursor)) {
      gaps.add((start: cursor, end: interval.start));
    }
    if (interval.end.isAfter(cursor)) cursor = interval.end;
  }
  if (limit.isAfter(cursor)) gaps.add((start: cursor, end: limit));

  bool liesInsideGap(DateTime start, DateTime end) {
    if (!end.isAfter(start) ||
        start.isBefore(selectedDay) ||
        end.isAfter(limit)) {
      return false;
    }
    return gaps.any(
      (gap) => !start.isBefore(gap.start) && !end.isAfter(gap.end),
    );
  }

  // 先尝试最符合直觉的时段：今天＝最近一小时；过去＝09:00–18:00。
  var preferredStart = isToday
      ? limit.subtract(const Duration(hours: 1))
      : nineToSix.start;
  final preferredEnd = isToday ? limit : nineToSix.end;
  if (preferredStart.isBefore(selectedDay)) preferredStart = selectedDay;
  if (liesInsideGap(preferredStart, preferredEnd)) {
    return (start: preferredStart, end: preferredEnd);
  }

  if (gaps.isEmpty) return (start: limit, end: limit);

  if (isToday) {
    final atLeastOneHour = gaps
        .where(
          (gap) => gap.end.difference(gap.start) >= const Duration(hours: 1),
        )
        .toList();
    if (atLeastOneHour.isNotEmpty) {
      final gap = atLeastOneHour.last;
      return (start: gap.end.subtract(const Duration(hours: 1)), end: gap.end);
    }
    var largest = gaps.first;
    for (final gap in gaps.skip(1)) {
      if (gap.end.difference(gap.start) >
          largest.end.difference(largest.start)) {
        largest = gap;
      }
    }
    final latestHour = largest.end.subtract(const Duration(hours: 1));
    return (
      start: latestHour.isBefore(largest.start) ? largest.start : latestHour,
      end: largest.end,
    );
  }

  // 过去日期：在 08:00–22:00 的合理作息范围内选择最宽裕的空档。
  final dayWindowStart = DateTime(
    selectedDay.year,
    selectedDay.month,
    selectedDay.day,
    8,
  );
  final dayWindowEnd = DateTime(
    selectedDay.year,
    selectedDay.month,
    selectedDay.day,
    22,
  );
  ({DateTime start, DateTime end})? bestOverlap;
  for (final gap in gaps) {
    final start = gap.start.isAfter(dayWindowStart)
        ? gap.start
        : dayWindowStart;
    final end = gap.end.isBefore(dayWindowEnd) ? gap.end : dayWindowEnd;
    if (!end.isAfter(start)) continue;
    if (bestOverlap == null ||
        end.difference(start) > bestOverlap.end.difference(bestOverlap.start)) {
      bestOverlap = (start: start, end: end);
    }
  }
  if (bestOverlap != null) {
    final oneHourLater = bestOverlap.start.add(const Duration(hours: 1));
    return (
      start: bestOverlap.start,
      end: oneHourLater.isAfter(bestOverlap.end)
          ? bestOverlap.end
          : oneHourLater,
    );
  }

  var largest = gaps.first;
  for (final gap in gaps.skip(1)) {
    if (gap.end.difference(gap.start) > largest.end.difference(largest.start)) {
      largest = gap;
    }
  }
  final oneHourLater = largest.start.add(const Duration(hours: 1));
  return (
    start: largest.start,
    end: oneHourLater.isAfter(largest.end) ? largest.end : oneHourLater,
  );
}

/// 热力等级：无记录为 0，其余按 <2.5h、<5h、<7.5h、<9h、≥9h 分为 1–5。
int heatLevelFor(Duration duration) {
  final minutes = duration.inSeconds / 60;
  if (minutes <= 0) return 0;
  if (minutes < 150) return 1;
  if (minutes < 300) return 2;
  if (minutes < 450) return 3;
  if (minutes < 540) return 4;
  return 5;
}

DateTime previousMonthOf(int year, int month) {
  return month == 1 ? DateTime(year - 1, 12) : DateTime(year, month - 1);
}

DateTime nextMonthOf(int year, int month) {
  return month == 12 ? DateTime(year + 1, 1) : DateTime(year, month + 1);
}
