import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/data/work_log_codec.dart';
import 'package:zhaoxi_worklog/logic/work_log_controller.dart';
import 'package:zhaoxi_worklog/models/work_session.dart';

import 'test_helpers.dart';

Matcher _throwsValidation(String fragment) {
  return throwsA(
    isA<WorkLogValidationException>().having(
      (error) => error.message,
      'message',
      contains(fragment),
    ),
  );
}

void main() {
  late MutableClock clock;
  late MemoryWorkLogStore store;
  late WorkLogController controller;

  setUp(() async {
    clock = MutableClock(DateTime(2026, 12, 17, 9));
    store = MemoryWorkLogStore();
    controller = WorkLogController(store, now: clock.call, enableTicker: false);
    await controller.initialize();
  });

  tearDown(() {
    controller.dispose();
  });

  group('开始与停止计时', () {
    test('初始状态为空，开始后立即持久化，停止后得到准确时长', () async {
      expect(controller.isLoaded, isTrue);
      expect(controller.isRunning, isFalse);
      expect(controller.sessions, isEmpty);

      final started = await controller.startSession();
      expect(started, isTrue);
      expect(controller.isRunning, isTrue);
      expect(controller.active!.start, DateTime(2026, 12, 17, 9));
      expect(controller.isBusy, isFalse);

      final persistedActive = WorkLogCodec.decode(store.value);
      expect(persistedActive.active, isNotNull);
      expect(persistedActive.active!.start, DateTime(2026, 12, 17, 9));
      expect(persistedActive.sessions, isEmpty);

      clock.advance(const Duration(hours: 2, minutes: 15, seconds: 30));
      final record = await controller.stopSession();

      expect(record, isNotNull);
      expect(
        record!.duration,
        const Duration(hours: 2, minutes: 15, seconds: 30),
      );
      expect(controller.isRunning, isFalse);
      expect(controller.sessions, hasLength(1));
      expect(controller.sessions.single.end, clock.value);

      final persistedStopped = WorkLogCodec.decode(store.value);
      expect(persistedStopped.active, isNull);
      expect(persistedStopped.sessions, hasLength(1));
      expect(persistedStopped.sessions.single.id, record.id);
      expect(persistedStopped.sessions.single.duration, record.duration);
      expect(controller.isBusy, isFalse);
    });

    test('已有计时时再次开始不会创建第二条计时', () async {
      await controller.startSession();
      final writesBefore = store.writes;
      clock.advance(const Duration(minutes: 5));

      final result = await controller.startSession();

      expect(result, isFalse);
      expect(store.writes, writesBefore);
      expect(controller.active!.start, DateTime(2026, 12, 17, 9));
    });

    test('没有进行中的计时时停止不会写入记录', () async {
      final writesBefore = store.writes;
      final record = await controller.stopSession();
      expect(record, isNull);
      expect(controller.sessions, isEmpty);
      expect(store.writes, writesBefore);
    });

    test('进程重启后可恢复正在进行的计时', () async {
      await controller.startSession();

      clock.value = DateTime(2026, 12, 17, 11, 30);
      final restored = WorkLogController(
        store,
        now: clock.call,
        enableTicker: false,
      );
      addTearDown(restored.dispose);
      await restored.initialize();

      expect(restored.isRunning, isTrue);
      expect(restored.active!.start, DateTime(2026, 12, 17, 9));

      final record = await restored.stopSession();
      expect(record!.duration, const Duration(hours: 2, minutes: 30));
      expect(restored.sessions, hasLength(1));
    });

    test('系统时间早于开始时间时安全归零，不产生负时长', () async {
      await controller.startSession();
      clock.value = DateTime(2026, 12, 17, 8, 30);

      final record = await controller.stopSession();

      expect(record, isNotNull);
      expect(record!.duration, Duration.zero);
      expect(controller.sessions.single.end, record.start);
    });

    test('开始计时写入失败时回滚状态', () async {
      store.failWrites = true;

      await expectLater(controller.startSession(), throwsA(isA<StateError>()));

      expect(controller.isRunning, isFalse);
      expect(controller.active, isNull);
      expect(controller.isBusy, isFalse);
      expect(store.value, isNull);
    });

    test('停止计时写入失败时保留进行中的计时，重试可以成功', () async {
      await controller.startSession();
      clock.advance(const Duration(hours: 1));
      store.failWrites = true;

      await expectLater(controller.stopSession(), throwsA(isA<StateError>()));

      expect(controller.isRunning, isTrue);
      expect(controller.active!.start, DateTime(2026, 12, 17, 9));
      expect(controller.sessions, isEmpty);
      expect(controller.isBusy, isFalse);
      expect(WorkLogCodec.decode(store.value).active, isNotNull);

      store.failWrites = false;
      clock.advance(const Duration(minutes: 5));
      final record = await controller.stopSession();

      expect(record, isNotNull);
      expect(record!.duration, const Duration(hours: 1, minutes: 5));
      expect(controller.sessions, hasLength(1));
    });
  });

  group('手动补记、编辑与删除', () {
    setUp(() {
      clock.value = DateTime(2026, 12, 17, 20);
    });

    test('补记一段记录并按开始时间排序持久化', () async {
      final second = await controller.addSession(
        start: DateTime(2026, 12, 17, 13),
        end: DateTime(2026, 12, 17, 17),
      );
      final first = await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12),
      );

      expect(controller.sessions.map((item) => item.id), [first.id, second.id]);
      expect(controller.sessions[0].duration, const Duration(hours: 3));
      expect(controller.sessions[1].duration, const Duration(hours: 4));

      final persisted = WorkLogCodec.decode(store.value);
      expect(persisted.sessions, hasLength(2));
      expect(persisted.sessions[0].start, DateTime(2026, 12, 17, 9));
    });

    test('拒绝零时长、倒序、未来时间与重叠时间', () async {
      final writesBefore = store.writes;

      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 9),
          end: DateTime(2026, 12, 17, 9),
        ),
        _throwsValidation('晚于开始时间'),
      );
      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 10),
          end: DateTime(2026, 12, 17, 9),
        ),
        _throwsValidation('晚于开始时间'),
      );
      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 19),
          end: DateTime(2026, 12, 17, 20, 1),
        ),
        _throwsValidation('不能晚于现在'),
      );

      await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12),
      );
      final writesAfterFirst = store.writes;
      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 11),
          end: DateTime(2026, 12, 17, 13),
        ),
        _throwsValidation('已有记录重叠'),
      );
      expect(controller.sessions, hasLength(1));
      expect(store.writes, writesAfterFirst);
      expect(writesAfterFirst, writesBefore + 1);
    });

    test('相邻时间不重叠，允许补记紧挨着的两段', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12),
      );
      await controller.addSession(
        start: DateTime(2026, 12, 17, 12),
        end: DateTime(2026, 12, 17, 17),
      );
      expect(controller.sessions, hasLength(2));
    });

    test('补记与正在进行的计时重叠会被拒绝', () async {
      await controller.addSession(
        start: DateTime(2026, 12, 17, 14),
        end: DateTime(2026, 12, 17, 16),
      );
      await controller.startSession();
      clock.advance(const Duration(hours: 1));

      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 20, 15),
          end: DateTime(2026, 12, 17, 20, 45),
        ),
        _throwsValidation('正在进行的计时重叠'),
      );

      final beforeActive = await controller.addSession(
        start: DateTime(2026, 12, 17, 16),
        end: DateTime(2026, 12, 17, 20),
      );
      expect(beforeActive.duration, const Duration(hours: 4));
    });

    test('编辑记录时保留自身区间合法性，拒绝其他记录重叠', () async {
      final first = await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12),
      );
      final second = await controller.addSession(
        start: DateTime(2026, 12, 17, 13),
        end: DateTime(2026, 12, 17, 17),
      );

      final updated = await controller.updateSession(
        id: first.id,
        start: DateTime(2026, 12, 17, 9, 30),
        end: DateTime(2026, 12, 17, 13),
      );
      expect(updated.duration, const Duration(hours: 3, minutes: 30));
      expect(controller.sessions.last.id, second.id);

      await expectLater(
        controller.updateSession(
          id: first.id,
          start: DateTime(2026, 12, 17, 9),
          end: DateTime(2026, 12, 17, 13, 1),
        ),
        _throwsValidation('已有记录重叠'),
      );
      expect(
        controller.sessions.firstWhere((item) => item.id == first.id).end,
        DateTime(2026, 12, 17, 13),
      );
      await expectLater(
        controller.updateSession(
          id: 'missing',
          start: DateTime(2026, 12, 17, 9),
          end: DateTime(2026, 12, 17, 10),
        ),
        _throwsValidation('已不存在'),
      );
    });

    test('编辑可以改成跨日记录，并仍受未来时间限制', () async {
      final record = await controller.addSession(
        start: DateTime(2026, 12, 16, 9),
        end: DateTime(2026, 12, 16, 18),
      );

      final updated = await controller.updateSession(
        id: record.id,
        start: DateTime(2026, 12, 16, 23),
        end: DateTime(2026, 12, 17, 1),
      );
      expect(updated.duration, const Duration(hours: 2));
      expect(updated.start.day, 16);
      expect(updated.end.day, 17);

      await expectLater(
        controller.updateSession(
          id: record.id,
          start: DateTime(2026, 12, 17, 19),
          end: DateTime(2026, 12, 17, 20, 30),
        ),
        _throwsValidation('不能晚于现在'),
      );
    });

    test('删除记录并持久化，删除失败时回滚', () async {
      final record = await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12),
      );
      store.failWrites = true;

      await expectLater(
        controller.deleteSession(record.id),
        throwsA(isA<StateError>()),
      );
      expect(controller.sessions, hasLength(1));
      expect(controller.isBusy, isFalse);
      expect(WorkLogCodec.decode(store.value).sessions, hasLength(1));

      store.failWrites = false;
      await controller.deleteSession(record.id);
      expect(controller.sessions, isEmpty);
      expect(WorkLogCodec.decode(store.value).sessions, isEmpty);
      await expectLater(
        controller.deleteSession(record.id),
        _throwsValidation('已不存在'),
      );
    });

    test('补记写入失败时回滚，不留下半条记录', () async {
      store.failWrites = true;
      await expectLater(
        controller.addSession(
          start: DateTime(2026, 12, 17, 9),
          end: DateTime(2026, 12, 17, 10),
        ),
        throwsA(isA<StateError>()),
      );
      expect(controller.sessions, isEmpty);
      expect(controller.isBusy, isFalse);
      expect(store.value, isNull);
    });
  });

  group('本地数据读取与恢复', () {
    test('损坏的 JSON 不会覆盖原数据，修正后可重试读取', () async {
      final badStore = MemoryWorkLogStore('{not valid json');
      final badController = WorkLogController(
        badStore,
        now: clock.call,
        enableTicker: false,
      );
      addTearDown(badController.dispose);

      await badController.initialize();

      expect(badController.isLoaded, isFalse);
      expect(badController.loadError, '本地数据不是有效的 JSON');
      expect(badController.sessions, isEmpty);
      expect(badStore.value, '{not valid json');
      expect(badStore.writes, 0);

      badStore.value = WorkLogCodec.encode(
        WorkLogData(
          sessions: [
            WorkSession(
              id: 'restored',
              start: DateTime(2026, 12, 17, 9),
              end: DateTime(2026, 12, 17, 10),
            ),
          ],
        ),
      );
      await badController.initialize();

      expect(badController.loadError, isNull);
      expect(badController.isLoaded, isTrue);
      expect(badController.sessions.single.id, 'restored');
    });

    test('读取异常给出可重试提示', () async {
      final badStore = MemoryWorkLogStore()..failReads = true;
      final badController = WorkLogController(
        badStore,
        now: clock.call,
        enableTicker: false,
      );
      addTearDown(badController.dispose);

      await badController.initialize();
      expect(badController.loadError, '读取本地记录失败，请重试');

      badStore.failReads = false;
      await badController.initialize();
      expect(badController.loadError, isNull);
      expect(badController.isLoaded, isTrue);
    });

    test('不支持的版本与重复标识被视为损坏数据', () {
      expect(
        () => WorkLogCodec.decode('{"schema":2,"sessions":[],"active":null}'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => WorkLogCodec.decode(
          '{"schema":1,"sessions":[{"id":"same","start":1,"end":2},'
          '{"id":"same","start":3,"end":4}],"active":null}',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => WorkLogCodec.decode(
          '{"schema":1,"sessions":[{"id":"a","start":20,"end":10}],"active":null}',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => WorkLogCodec.decode(
          '{"schema":1,"sessions":[],"active":{"id":"a","start":10}}',
        ),
        returnsNormally,
      );
    });

    test('重启后保留全部已完成记录', () async {
      clock.value = DateTime(2026, 12, 17, 20);
      await controller.addSession(
        start: DateTime(2026, 12, 16, 9),
        end: DateTime(2026, 12, 16, 18),
      );
      await controller.addSession(
        start: DateTime(2026, 12, 17, 9),
        end: DateTime(2026, 12, 17, 12, 30),
      );

      final restored = WorkLogController(
        store,
        now: clock.call,
        enableTicker: false,
      );
      addTearDown(restored.dispose);
      await restored.initialize();

      expect(restored.sessions, hasLength(2));
      expect(restored.sessions[0].duration, const Duration(hours: 9));
      expect(
        restored.sessions[1].duration,
        const Duration(hours: 3, minutes: 30),
      );
      expect(restored.isRunning, isFalse);
    });
  });

  test('运行中的计时器会周期性通知刷新，停止后不再刷新', () async {
    final tickerStore = MemoryWorkLogStore();
    final tickerController = WorkLogController(tickerStore);
    await tickerController.initialize();
    var notifications = 0;
    tickerController.addListener(() => notifications++);
    try {
      expect(await tickerController.startSession(), isTrue);
      final afterStart = notifications;
      await Future<void>.delayed(const Duration(milliseconds: 1250));
      expect(notifications, greaterThan(afterStart));

      await tickerController.stopSession();
      final afterStop = notifications;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(notifications, afterStop);
    } finally {
      tickerController.dispose();
    }
  });
}
