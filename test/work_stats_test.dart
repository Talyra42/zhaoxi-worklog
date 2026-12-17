import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/logic/work_stats.dart';
import 'package:zhaoxi_worklog/models/work_session.dart';
import 'package:zhaoxi_worklog/utils/formatters.dart';

WorkSession _session(String id, DateTime start, DateTime end) {
  return WorkSession(id: id, start: start, end: end);
}

void main() {
  group('按自然日拆分', () {
    test('单日多段记录合并到同一天', () {
      final sessions = [
        _session('a', DateTime(2026, 12, 17, 9), DateTime(2026, 12, 17, 12)),
        _session(
          'b',
          DateTime(2026, 12, 17, 13),
          DateTime(2026, 12, 17, 17, 30),
        ),
        _session('c', DateTime(2026, 12, 16, 9), DateTime(2026, 12, 16, 18)),
      ];

      final totals = splitDurationByDay(sessions);

      expect(
        totals[DateTime(2026, 12, 17)],
        const Duration(hours: 7, minutes: 30),
      );
      expect(totals[DateTime(2026, 12, 16)], const Duration(hours: 9));
      expect(totals.length, 2);
    });

    test('跨午夜记录分别归入两天，分钟数不丢失', () {
      final totals = splitDurationByDay([
        _session(
          'night',
          DateTime(2026, 12, 16, 22),
          DateTime(2026, 12, 17, 6, 30),
        ),
      ]);

      expect(totals[DateTime(2026, 12, 16)], const Duration(hours: 2));
      expect(
        totals[DateTime(2026, 12, 17)],
        const Duration(hours: 6, minutes: 30),
      );
      expect(
        totals.values.fold(Duration.zero, (sum, value) => sum + value),
        const Duration(hours: 8, minutes: 30),
      );
    });

    test('跨月记录分别归入两个月', () {
      final totals = splitDurationByDay([
        _session(
          'month-crossing',
          DateTime(2026, 11, 30, 21),
          DateTime(2026, 12, 1, 5),
        ),
      ]);

      expect(totals[DateTime(2026, 11, 30)], const Duration(hours: 3));
      expect(totals[DateTime(2026, 12, 1)], const Duration(hours: 5));
    });

    test('跨年记录分别归入两个年份', () {
      final totals = splitDurationByDay([
        _session(
          'year-crossing',
          DateTime(2026, 12, 31, 23),
          DateTime(2027, 1, 1, 1, 15),
        ),
      ]);

      expect(totals[DateTime(2026, 12, 31)], const Duration(hours: 1));
      expect(
        totals[DateTime(2027, 1, 1)],
        const Duration(hours: 1, minutes: 15),
      );
      expect(totals.length, 2);
    });

    test('恰好结束在午夜不产生下一天的记录', () {
      final totals = splitDurationByDay([
        _session(
          'midnight',
          DateTime(2026, 12, 16, 22),
          DateTime(2026, 12, 17),
        ),
      ]);

      expect(totals.keys, [DateTime(2026, 12, 16)]);
      expect(totals[DateTime(2026, 12, 16)], const Duration(hours: 2));
    });

    test('连续多日的长记录每天都有份额', () {
      final totals = splitDurationByDay([
        _session('long', DateTime(2026, 12, 1, 20), DateTime(2026, 12, 4, 4)),
      ]);

      expect(totals[DateTime(2026, 12, 1)], const Duration(hours: 4));
      expect(totals[DateTime(2026, 12, 2)], const Duration(hours: 24));
      expect(totals[DateTime(2026, 12, 3)], const Duration(hours: 24));
      expect(totals[DateTime(2026, 12, 4)], const Duration(hours: 4));
    });

    test('零时长记录不会产生办公日', () {
      final totals = splitDurationByDay([
        _session('zero', DateTime(2026, 12, 17, 9), DateTime(2026, 12, 17, 9)),
      ]);

      expect(totals, isEmpty);
    });
  });

  group('月度统计', () {
    final now = DateTime(2026, 12, 31, 23, 59);

    test('总工时、办公天数、日均与当月日期完整', () {
      final sessions = [
        _session(
          'dec1-full',
          DateTime(2026, 12, 1, 9),
          DateTime(2026, 12, 1, 18),
        ),
        _session(
          'dec2-am',
          DateTime(2026, 12, 2, 9),
          DateTime(2026, 12, 2, 12),
        ),
        _session(
          'dec2-pm',
          DateTime(2026, 12, 2, 13),
          DateTime(2026, 12, 2, 18, 30),
        ),
        _session(
          'dec17-short',
          DateTime(2026, 12, 17, 8),
          DateTime(2026, 12, 17, 9),
        ),
        _session(
          'nov-cross',
          DateTime(2026, 11, 30, 23),
          DateTime(2026, 12, 1, 1),
        ),
        _session(
          'dec-cross',
          DateTime(2026, 12, 31, 23),
          DateTime(2027, 1, 1, 1),
        ),
      ];

      final stats = calculateMonthStats(
        sessions: sessions,
        now: now,
        year: 2026,
        month: 12,
      );

      expect(stats.dailyTotals.length, 31);
      expect(stats.total, const Duration(hours: 20, minutes: 30));
      expect(
        stats.dailyTotals[DateTime(2026, 12, 1)],
        const Duration(hours: 10),
      );
      expect(
        stats.dailyTotals[DateTime(2026, 12, 2)],
        const Duration(hours: 8, minutes: 30),
      );
      expect(
        stats.dailyTotals[DateTime(2026, 12, 17)],
        const Duration(hours: 1),
      );
      expect(
        stats.dailyTotals[DateTime(2026, 12, 31)],
        const Duration(hours: 1),
      );
      expect(stats.dailyTotals[DateTime(2026, 12, 3)], Duration.zero);
      expect(stats.officeDays, 4);
      expect(
        stats.averagePerOfficeDay,
        const Duration(hours: 5, minutes: 7, seconds: 30),
      );
      expect(formatHoursDecimal(stats.averagePerOfficeDay), '5.1');
    });

    test('跨月工时分别只计入所属月份', () {
      final sessions = [
        _session('cross', DateTime(2026, 11, 30, 21), DateTime(2026, 12, 1, 5)),
      ];
      final november = calculateMonthStats(
        sessions: sessions,
        now: DateTime(2026, 12, 1, 8),
        year: 2026,
        month: 11,
      );
      final december = calculateMonthStats(
        sessions: sessions,
        now: DateTime(2026, 12, 1, 8),
        year: 2026,
        month: 12,
      );

      expect(november.total, const Duration(hours: 3));
      expect(november.officeDays, 1);
      expect(
        november.dailyTotals[DateTime(2026, 11, 30)],
        const Duration(hours: 3),
      );
      expect(december.total, const Duration(hours: 5));
      expect(december.officeDays, 1);
      expect(
        december.dailyTotals[DateTime(2026, 12, 1)],
        const Duration(hours: 5),
      );
    });

    test('空月份为零值且包含当月全部日期', () {
      final february = calculateMonthStats(
        sessions: const [],
        now: DateTime(2026, 2, 10),
        year: 2026,
        month: 2,
      );

      expect(february.total, Duration.zero);
      expect(february.officeDays, 0);
      expect(february.averagePerOfficeDay, Duration.zero);
      expect(february.dailyTotals.length, 28);
      expect(
        february.dailyTotals.values.every((value) => value == Duration.zero),
        isTrue,
      );
    });

    test('闰年二月有 29 天', () {
      final stats = calculateMonthStats(
        sessions: const [],
        now: DateTime(2024, 2, 10),
        year: 2024,
        month: 2,
      );
      expect(stats.dailyTotals.length, 29);
      expect(stats.dailyTotals.keys.last, DateTime(2024, 2, 29));
    });

    test('进行中的计时实时计入统计，并按当前时间截断', () {
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 12, 17, 9),
      );
      final stats = calculateMonthStats(
        sessions: [
          _session(
            'early',
            DateTime(2026, 12, 17, 8),
            DateTime(2026, 12, 17, 8, 45),
          ),
        ],
        active: active,
        now: DateTime(2026, 12, 17, 11, 30),
        year: 2026,
        month: 12,
      );

      expect(stats.total, const Duration(hours: 3, minutes: 15));
      expect(
        stats.dailyTotals[DateTime(2026, 12, 17)],
        const Duration(hours: 3, minutes: 15),
      );
      expect(stats.officeDays, 1);
      expect(stats.averagePerOfficeDay, const Duration(hours: 3, minutes: 15));
    });

    test('跨月的进行中计时分别计入两个月', () {
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 11, 30, 22),
      );
      final now = DateTime(2026, 12, 1, 1);

      final november = calculateMonthStats(
        sessions: const [],
        active: active,
        now: now,
        year: 2026,
        month: 11,
      );
      final december = calculateMonthStats(
        sessions: const [],
        active: active,
        now: now,
        year: 2026,
        month: 12,
      );

      expect(november.total, const Duration(hours: 2));
      expect(
        november.dailyTotals[DateTime(2026, 11, 30)],
        const Duration(hours: 2),
      );
      expect(december.total, const Duration(hours: 1));
      expect(
        december.dailyTotals[DateTime(2026, 12, 1)],
        const Duration(hours: 1),
      );
    });

    test('尚未产生时长或时钟回拨的进行中计时不产生负工时', () {
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 12, 17, 9),
      );
      final stats = calculateMonthStats(
        sessions: const [],
        active: active,
        now: DateTime(2026, 12, 17, 8, 59),
        year: 2026,
        month: 12,
      );
      expect(stats.total, Duration.zero);
      expect(stats.officeDays, 0);
      expect(
        stats.dailyTotals.values.every((value) => value >= Duration.zero),
        isTrue,
      );
    });
  });

  group('日期切片', () {
    test('跨午夜与进行中记录提供当天切片、时长和状态', () {
      final sessions = [
        _session(
          'night',
          DateTime(2026, 12, 16, 22),
          DateTime(2026, 12, 17, 6, 30),
        ),
        _session(
          'morning',
          DateTime(2026, 12, 17, 9),
          DateTime(2026, 12, 17, 12),
        ),
      ];
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 12, 17, 13),
      );
      final now = DateTime(2026, 12, 17, 14, 15);

      final sixteenth = visibleSegmentsForDay(
        sessions: sessions,
        active: active,
        now: now,
        day: DateTime(2026, 12, 16),
      );
      final seventeenth = visibleSegmentsForDay(
        sessions: sessions,
        active: active,
        now: now,
        day: DateTime(2026, 12, 17),
      );

      expect(sixteenth, hasLength(1));
      expect(sixteenth.single.start, DateTime(2026, 12, 16, 22));
      expect(sixteenth.single.end, DateTime(2026, 12, 17));
      expect(sixteenth.single.duration, const Duration(hours: 2));
      expect(sixteenth.single.endsAfterDay, isTrue);
      expect(sixteenth.single.startsBeforeDay, isFalse);
      expect(sixteenth.single.isOngoing, isFalse);

      expect(seventeenth, hasLength(3));
      expect(seventeenth[0].start, DateTime(2026, 12, 17));
      expect(seventeenth[0].end, DateTime(2026, 12, 17, 6, 30));
      expect(seventeenth[0].startsBeforeDay, isTrue);
      expect(seventeenth[0].duration, const Duration(hours: 6, minutes: 30));
      expect(seventeenth[1].duration, const Duration(hours: 3));
      expect(seventeenth[2].isOngoing, isTrue);
      expect(seventeenth[2].duration, const Duration(hours: 1, minutes: 15));
      expect(
        seventeenth.fold(Duration.zero, (sum, item) => sum + item.duration),
        const Duration(hours: 10, minutes: 45),
      );
    });

    test('进行中的记录跨过午夜后，两天都能看到进行中状态', () {
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 12, 16, 23),
      );
      final now = DateTime(2026, 12, 17, 1);

      final yesterday = visibleSegmentsForDay(
        sessions: const [],
        active: active,
        now: now,
        day: DateTime(2026, 12, 16),
      );
      final today = visibleSegmentsForDay(
        sessions: const [],
        active: active,
        now: now,
        day: DateTime(2026, 12, 17),
      );

      expect(yesterday.single.isOngoing, isTrue);
      expect(yesterday.single.duration, const Duration(hours: 1));
      expect(yesterday.single.endsAfterDay, isTrue);
      expect(today.single.isOngoing, isTrue);
      expect(today.single.startsBeforeDay, isTrue);
      expect(today.single.duration, const Duration(hours: 1));
    });

    test('没有记录或尚未到来的日期返回空列表', () {
      final segments = visibleSegmentsForDay(
        sessions: [
          _session(
            'today',
            DateTime(2026, 12, 17, 9),
            DateTime(2026, 12, 17, 10),
          ),
        ],
        now: DateTime(2026, 12, 17, 12),
        day: DateTime(2026, 12, 18),
      );
      expect(segments, isEmpty);
    });
  });

  group('补记默认时间建议', () {
    test('空白的过去日期默认 09:00–18:00，空白今天默认最近一小时', () {
      final day = DateTime(2026, 12, 10);
      final past = suggestManualInterval(
        day: day,
        now: DateTime(2026, 12, 17, 20, 15),
        sessions: const [],
      );
      expect(past.start, DateTime(2026, 12, 10, 9));
      expect(past.end, DateTime(2026, 12, 10, 18));

      final today = suggestManualInterval(
        day: DateTime(2026, 12, 17),
        now: DateTime(2026, 12, 17, 20, 15),
        sessions: const [],
      );
      expect(today.start, DateTime(2026, 12, 17, 19, 15));
      expect(today.end, DateTime(2026, 12, 17, 20, 15));
    });

    test('过去日期已有整段 09–18 时，默认顺延到 18–19 而不重叠', () {
      final day = DateTime(2026, 12, 10);
      final suggestion = suggestManualInterval(
        day: day,
        now: DateTime(2026, 12, 17, 20),
        sessions: [
          _session(
            'booked',
            DateTime(2026, 12, 10, 9),
            DateTime(2026, 12, 10, 18),
          ),
        ],
      );
      expect(suggestion.start, DateTime(2026, 12, 10, 18));
      expect(suggestion.end, DateTime(2026, 12, 10, 19));
    });

    test('过去日期已有上午记录时，默认补在下午空档', () {
      final suggestion = suggestManualInterval(
        day: DateTime(2026, 12, 10),
        now: DateTime(2026, 12, 17, 20),
        sessions: [
          _session('am', DateTime(2026, 12, 10, 9), DateTime(2026, 12, 10, 12)),
          _session(
            'pm',
            DateTime(2026, 12, 10, 13),
            DateTime(2026, 12, 10, 18, 15),
          ),
        ],
      );
      expect(suggestion.start, DateTime(2026, 12, 10, 18, 15));
      expect(suggestion.end, DateTime(2026, 12, 10, 19, 15));
    });

    test('今天已有记录和进行中的计时，默认时间避开所有占用区间', () {
      final now = DateTime(2026, 12, 17, 12, 50);
      final active = ActiveSession(
        id: 'running',
        start: DateTime(2026, 12, 17, 10, 37),
      );
      final sessions = [
        _session(
          'early',
          DateTime(2026, 12, 17, 8, 37),
          DateTime(2026, 12, 17, 9, 52),
        ),
        _session(
          'late',
          DateTime(2026, 12, 17, 9, 57),
          DateTime(2026, 12, 17, 10, 32),
        ),
      ];
      final suggestion = suggestManualInterval(
        day: DateTime(2026, 12, 17),
        now: now,
        sessions: sessions,
        active: active,
      );

      expect(suggestion.end.isAfter(suggestion.start), isTrue);
      expect(suggestion.end.isAfter(now), isFalse);
      for (final session in sessions) {
        expect(
          suggestion.start.isBefore(session.end) &&
              suggestion.end.isAfter(session.start),
          isFalse,
        );
      }
      expect(
        suggestion.start.isBefore(now) && suggestion.end.isAfter(active.start),
        isFalse,
      );
      expect(suggestion.start, DateTime(2026, 12, 17, 7, 37));
      expect(suggestion.end, DateTime(2026, 12, 17, 8, 37));
    });

    test('今天正在进行计时且之前没有记录时，默认选在开始计时前的一小时', () {
      final now = DateTime(2026, 12, 17, 12);
      final suggestion = suggestManualInterval(
        day: DateTime(2026, 12, 17),
        now: now,
        sessions: const [],
        active: ActiveSession(id: 'running', start: DateTime(2026, 12, 17, 9)),
      );
      expect(suggestion.start, DateTime(2026, 12, 17, 8));
      expect(suggestion.end, DateTime(2026, 12, 17, 9));
    });

    test('凌晨刚开始计时时，默认给当天可用的短暂空档而不是负时长', () {
      final suggestion = suggestManualInterval(
        day: DateTime(2026, 12, 17),
        now: DateTime(2026, 12, 17, 0, 30),
        sessions: const [],
        active: ActiveSession(
          id: 'running',
          start: DateTime(2026, 12, 17, 0, 10),
        ),
      );
      expect(suggestion.start, DateTime(2026, 12, 17));
      expect(suggestion.end, DateTime(2026, 12, 17, 0, 10));
    });
  });

  group('热力等级与格式化', () {
    test('热力等级采用 2.5 / 5 / 7.5 / 9 小时阈值', () {
      expect(heatLevelFor(Duration.zero), 0);
      expect(heatLevelFor(const Duration(seconds: 1)), 1);
      expect(
        heatLevelFor(const Duration(hours: 2, minutes: 29, seconds: 59)),
        1,
      );
      expect(heatLevelFor(const Duration(hours: 2, minutes: 30)), 2);
      expect(heatLevelFor(const Duration(hours: 4, minutes: 59)), 2);
      expect(heatLevelFor(const Duration(hours: 5)), 3);
      expect(heatLevelFor(const Duration(hours: 7, minutes: 29)), 3);
      expect(heatLevelFor(const Duration(hours: 7, minutes: 30)), 4);
      expect(heatLevelFor(const Duration(hours: 8, minutes: 59)), 4);
      expect(heatLevelFor(const Duration(hours: 9)), 5);
      expect(heatLevelFor(const Duration(hours: 12)), 5);
    });

    test('秒表格式与超过 99 小时仍完整显示', () {
      expect(formatStopwatch(Duration.zero), '00:00:00');
      expect(
        formatStopwatch(const Duration(hours: 2, minutes: 15, seconds: 36)),
        '02:15:36',
      );
      expect(
        formatStopwatch(const Duration(hours: 100, minutes: 1, seconds: 2)),
        '100:01:02',
      );
      expect(formatStopwatch(const Duration(seconds: -5)), '00:00:00');
    });

    test('时长文案向下取整到分钟', () {
      expect(formatDurationHuman(Duration.zero), '0 分钟');
      expect(formatDurationHuman(const Duration(seconds: 59)), '不足 1 分钟');
      expect(
        formatDurationHuman(const Duration(minutes: 59, seconds: 59)),
        '59 分钟',
      );
      expect(formatDurationHuman(const Duration(hours: 1)), '1 小时');
      expect(
        formatDurationHuman(const Duration(hours: 1, minutes: 2, seconds: 59)),
        '1 小时 2 分',
      );
      expect(
        formatDurationHuman(const Duration(hours: 8, minutes: 30)),
        '8 小时 30 分',
      );
    });

    test('小时小数的精度与极短记录显示', () {
      expect(formatHoursDecimal(Duration.zero), '0.0');
      expect(formatHoursDecimal(const Duration(hours: 2, minutes: 18)), '2.3');
      expect(formatHoursDecimal(const Duration(seconds: 20)), '0.0');
      expect(
        formatHoursDecimal(const Duration(seconds: 20), compactPositive: true),
        '<0.1',
      );
      expect(formatHoursDecimal(const Duration(seconds: 20)), '0.0');
    });

    test('较上月增减格式', () {
      expect(
        formatHoursDelta(const Duration(hours: 8), const Duration(hours: 2)),
        '+6.0',
      );
      expect(
        formatHoursDelta(const Duration(hours: 2), const Duration(hours: 8)),
        '−6.0',
      );
      expect(
        formatHoursDelta(const Duration(hours: 1), const Duration(minutes: 58)),
        '0.0',
      );
    });

    test('月份前后导航跨年', () {
      expect(previousMonthOf(2026, 1), DateTime(2025, 12));
      expect(previousMonthOf(2026, 12), DateTime(2026, 11));
      expect(nextMonthOf(2026, 12), DateTime(2027, 1));
      expect(nextMonthOf(2026, 1), DateTime(2026, 2));
    });
  });
}
