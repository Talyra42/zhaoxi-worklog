import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/data/backup_codec.dart';
import 'package:zhaoxi_worklog/data/work_log_codec.dart';
import 'package:zhaoxi_worklog/logic/work_log_controller.dart';
import 'package:zhaoxi_worklog/models/work_session.dart';

import 'test_helpers.dart';

WorkSession _session(String id, DateTime start, DateTime end) {
  return WorkSession(id: id, start: start, end: end);
}

void main() {
  group('备份编解码', () {
    final exportedAt = DateTime(2026, 12, 17, 21, 30);
    final sessions = [
      _session(
        'second',
        DateTime(2026, 12, 17, 13),
        DateTime(2026, 12, 17, 18),
      ),
      _session('first', DateTime(2026, 12, 16, 9), DateTime(2026, 12, 16, 18)),
    ];

    test('编码后可在另一台设备解码，记录按开始时间排序', () {
      final raw = BackupCodec.encode(
        sessions: sessions,
        exportedAt: exportedAt,
      );
      final decoded = BackupCodec.decode(raw);

      expect(decoded.exportedAt.toUtc(), exportedAt.toUtc());
      expect(decoded.sessions.map((session) => session.id), [
        'first',
        'second',
      ]);
      expect(decoded.sessions.first.start, DateTime(2026, 12, 16, 9));
      expect(decoded.sessions.last.duration, const Duration(hours: 5));

      final json = jsonDecode(raw) as Map<String, dynamic>;
      expect(json['format'], 'zhaoxi-worklog-backup');
      expect(json['version'], 1);
      expect(json['exportedAt'], exportedAt.toUtc().toIso8601String());
    });

    test('空记录备份合法，可用于清空后的恢复 / 迁移', () {
      final raw = BackupCodec.encode(
        sessions: const [],
        exportedAt: exportedAt,
      );
      final decoded = BackupCodec.decode(raw);
      expect(decoded.sessions, isEmpty);
      expect(decoded.exportedAt.toUtc(), exportedAt.toUtc());
    });

    test('默认备份文件名带本地日期时间', () {
      expect(
        BackupCodec.suggestedFileName(DateTime(2026, 12, 7, 9, 5)),
        'zhaoxi-worklog-20261207-0905.json',
      );
      expect(
        BackupCodec.suggestedFileName(DateTime(2027, 1, 19, 23, 59)),
        'zhaoxi-worklog-20270119-2359.json',
      );
    });

    test('拒绝空文件、无效 JSON、非朝夕备份、未知版本与损坏时间', () {
      expect(
        () => BackupCodec.decode(''),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('空的'),
          ),
        ),
      );
      expect(
        () => BackupCodec.decode('{broken'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('JSON'),
          ),
        ),
      );
      expect(
        () => BackupCodec.decode(
          '{"format":"other-app","version":1,"exportedAt":"2026-12-17T10:00:00Z","sessions":[]}',
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('不是朝夕工时'),
          ),
        ),
      );
      expect(
        () => BackupCodec.decode(
          '{"format":"zhaoxi-worklog-backup","version":2,"exportedAt":"2026-12-17T10:00:00Z","sessions":[]}',
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('版本'),
          ),
        ),
      );
      expect(
        () => BackupCodec.decode(
          '{"format":"zhaoxi-worklog-backup","version":1,"exportedAt":"not-a-date","sessions":[]}',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => BackupCodec.decode(
          '{"format":"zhaoxi-worklog-backup","version":1,"exportedAt":"2026-12-17T10:00:00Z","sessions":{}}',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('拒绝重复标识、倒序记录、非对象记录与超量记录', () {
      Map<String, dynamic> backup(List<dynamic> rawSessions) => {
        'format': BackupCodec.format,
        'version': BackupCodec.version,
        'exportedAt': '2026-12-17T10:00:00.000Z',
        'sessions': rawSessions,
      };

      expect(
        () => BackupCodec.decode(
          jsonEncode(
            backup([
              {'id': 'same', 'start': 1, 'end': 2},
              {'id': 'same', 'start': 3, 'end': 4},
            ]),
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('重复'),
          ),
        ),
      );
      expect(
        () => BackupCodec.decode(
          jsonEncode(
            backup([
              {'id': 'bad', 'start': 20, 'end': 10},
            ]),
          ),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => BackupCodec.decode(jsonEncode(backup(['not-an-object']))),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => BackupCodec.decode(
          jsonEncode(
            backup(List<Object?>.filled(BackupCodec.maxSessions + 1, null)),
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('数量过多'),
          ),
        ),
      );
    });
  });

  group('备份与控制器', () {
    late MutableClock clock;
    late MemoryWorkLogStore store;
    late WorkLogController controller;

    setUp(() async {
      clock = MutableClock(DateTime(2026, 12, 17, 9));
      store = MemoryWorkLogStore();
      controller = WorkLogController(
        store,
        now: clock.call,
        enableTicker: false,
      );
      await controller.initialize();
    });

    tearDown(() {
      controller.dispose();
    });

    test('导出会把正在进行的计时期末冻结，但不影响本机继续计时', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 16, 9),
        end: DateTime(2026, 12, 16, 18),
      );
      clock.value = DateTime(2026, 12, 17, 9);
      await controller.startSession();
      clock.advance(const Duration(hours: 2, minutes: 15));

      final exported = controller.backupSessionsAt(clock.value);

      expect(exported, hasLength(2));
      expect(exported.last.id, controller.active!.id);
      expect(exported.last.start, DateTime(2026, 12, 17, 9));
      expect(exported.last.end, clock.value);
      expect(exported.last.duration, const Duration(hours: 2, minutes: 15));
      expect(controller.isRunning, isTrue);
      expect(controller.sessions, hasLength(1));

      final raw = BackupCodec.encode(
        sessions: exported,
        exportedAt: clock.value,
      );
      final decoded = BackupCodec.decode(raw);
      expect(decoded.sessions, hasLength(2));
      expect(decoded.sessions.last.end, clock.value);

      clock.advance(const Duration(minutes: 10));
      expect(
        controller.backupSessionsAt(clock.value).last.duration,
        const Duration(hours: 2, minutes: 25),
      );
    });

    test('没有已完成记录和历史时刻空档时导出内容为空', () {
      expect(controller.backupSessionsAt(clock.value), isEmpty);
      expect(
        controller.backupSessionsAt(
          clock.value.subtract(const Duration(hours: 1)),
        ),
        isEmpty,
      );
    });

    test('导入替换全部记录、停止当前计时并按时间排序落盘', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 1, 9),
        end: DateTime(2026, 12, 1, 10),
      );
      clock.value = DateTime(2026, 12, 17, 20);
      await controller.startSession();
      clock.advance(const Duration(minutes: 30));

      final imported = [
        _session(
          'import-b',
          DateTime(2026, 12, 10, 9),
          DateTime(2026, 12, 10, 18),
        ),
        _session(
          'import-a',
          DateTime(2026, 12, 2, 9),
          DateTime(2026, 12, 2, 12),
        ),
      ];
      await controller.importSessions(imported);

      expect(controller.isRunning, isFalse);
      expect(controller.sessions.map((session) => session.id), [
        'import-a',
        'import-b',
      ]);
      expect(controller.sessions.last.duration, const Duration(hours: 9));
      final persisted = WorkLogCodec.decode(store.value);
      expect(persisted.active, isNull);
      expect(persisted.sessions.map((session) => session.id), [
        'import-a',
        'import-b',
      ]);
      expect(controller.isBusy, isFalse);
    });

    test('导入写入失败时回滚到导入前的全部记录和正在进行的计时', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 1, 9),
        end: DateTime(2026, 12, 1, 10),
      );
      await controller.startSession();
      clock.advance(const Duration(minutes: 20));
      final activeBefore = controller.active!;
      final rawBefore = store.value;
      store.failWrites = true;

      await expectLater(
        controller.importSessions([
          _session(
            'new',
            DateTime(2026, 12, 10, 9),
            DateTime(2026, 12, 10, 18),
          ),
        ]),
        throwsA(isA<StateError>()),
      );

      expect(controller.isRunning, isTrue);
      expect(controller.active!.id, activeBefore.id);
      expect(controller.active!.start, activeBefore.start);
      expect(controller.sessions.single.id, isNot('new'));
      expect(controller.isBusy, isFalse);
      expect(store.value, rawBefore);
    });

    test('导入重复标识会被拒绝，已有记录保持不变', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 1, 9),
        end: DateTime(2026, 12, 1, 10),
      );
      final writesBefore = store.writes;

      await expectLater(
        controller.importSessions([
          _session(
            'duplicate',
            DateTime(2026, 12, 2, 9),
            DateTime(2026, 12, 2, 10),
          ),
          _session(
            'duplicate',
            DateTime(2026, 12, 3, 9),
            DateTime(2026, 12, 3, 10),
          ),
        ]),
        throwsA(isA<WorkLogValidationException>()),
      );

      expect(controller.sessions, hasLength(1));
      expect(controller.sessions.single.id, isNot('duplicate'));
      expect(store.writes, writesBefore);
      expect(controller.isBusy, isFalse);
    });

    test('导入空备份会替换为空记录', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 1, 9),
        end: DateTime(2026, 12, 1, 10),
      );
      await controller.importSessions(const []);
      expect(controller.sessions, isEmpty);
      expect(WorkLogCodec.decode(store.value).sessions, isEmpty);
    });
  });
}
