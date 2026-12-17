import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/work_log_codec.dart';
import '../data/work_log_store.dart';
import '../models/work_session.dart';
import 'work_stats.dart';

/// 工时状态与本地持久化的唯一入口。
///
/// 每次写操作先更新内存并通知界面；落盘失败时回滚，避免界面与磁盘不一致。
class WorkLogController extends ChangeNotifier {
  WorkLogController(
    this._store, {
    DateTime Function()? now,
    bool enableTicker = true,
  }) : _now = now ?? DateTime.now,
       _tickerEnabled = enableTicker;

  final WorkLogStore _store;
  final DateTime Function() _now;
  final bool _tickerEnabled;

  List<WorkSession> _sessions = const [];
  ActiveSession? _active;
  bool _loaded = false;
  bool _busy = false;
  bool _disposed = false;
  bool _appIsActive = true;
  String? _loadError;
  Timer? _ticker;

  List<WorkSession> get sessions => List.unmodifiable(_sessions);
  ActiveSession? get active => _active;
  bool get isLoaded => _loaded;
  bool get isBusy => _busy;
  bool get isRunning => _active != null;
  String? get loadError => _loadError;

  DateTime now() => _now();

  List<WorkSession> effectiveSessions(DateTime at) {
    return includeActiveSession(sessions: _sessions, active: _active, now: at);
  }

  Future<void> initialize() async {
    if (_busy) return;
    _loadError = null;
    try {
      final raw = await _store.read();
      final data = WorkLogCodec.decode(raw);
      _sessions = [...data.sessions]..sort(_compareSessions);
      _active = data.active;
      _loaded = true;
    } catch (error) {
      _sessions = const [];
      _active = null;
      _loaded = false;
      _loadError = error is FormatException ? error.message : '读取本地记录失败，请重试';
      _armTicker();
      _notifySafely();
      return;
    }
    _armTicker();
    _notifySafely();
  }

  /// 开始一段新的计时。已有计时或正在保存时返回 `false`。
  Future<bool> startSession() async {
    if (!_loaded || _busy || _active != null) return false;
    final startedAt = now();
    final nextActive = ActiveSession(
      id: generateWorkLogId(startedAt),
      start: startedAt,
    );
    _busy = true;
    _active = nextActive;
    _armTicker();
    _notifySafely();
    try {
      await _persist();
    } catch (_) {
      _active = null;
      _busy = false;
      _armTicker();
      _notifySafely();
      rethrow;
    }
    _busy = false;
    _notifySafely();
    return true;
  }

  /// 结束当前计时并写入一条记录。没有进行中的计时或正在保存时返回 `null`。
  Future<WorkSession?> stopSession() async {
    final activeSnapshot = _active;
    if (!_loaded || _busy || activeSnapshot == null) return null;

    final current = now();
    final endedAt = current.isBefore(activeSnapshot.start)
        ? activeSnapshot.start
        : current;
    final record = WorkSession(
      id: activeSnapshot.id,
      start: activeSnapshot.start,
      end: endedAt,
    );
    final previousSessions = _sessions;

    _busy = true;
    _active = null;
    _sessions = [..._sessions, record]..sort(_compareSessions);
    _armTicker();
    _notifySafely();
    try {
      await _persist();
    } catch (_) {
      _sessions = previousSessions;
      _active = activeSnapshot;
      _busy = false;
      _armTicker();
      _notifySafely();
      rethrow;
    }
    _busy = false;
    _notifySafely();
    return record;
  }

  /// 手动补记一段已经结束的工时。
  Future<WorkSession> addSession({
    required DateTime start,
    required DateTime end,
  }) async {
    _ensureWritable();
    _validateInterval(start: start, end: end);
    final session = WorkSession(
      id: generateWorkLogId(end),
      start: start,
      end: end,
    );
    await _replaceSessions([..._sessions, session]);
    return session;
  }

  /// 修改一段已经结束的工时；支持跨日。与正在进行的计时重叠也会被拒绝。
  Future<WorkSession> updateSession({
    required String id,
    required DateTime start,
    required DateTime end,
  }) async {
    _ensureWritable();
    final index = _sessions.indexWhere((session) => session.id == id);
    if (index < 0) {
      throw const WorkLogValidationException('这条记录已不存在');
    }
    _validateInterval(start: start, end: end, ignoreSessionId: id);
    final updated = WorkSession(id: id, start: start, end: end);
    final next = [..._sessions];
    next[index] = updated;
    await _replaceSessions(next);
    return updated;
  }

  Future<void> deleteSession(String id) async {
    _ensureWritable();
    if (!_sessions.any((session) => session.id == id)) {
      throw const WorkLogValidationException('这条记录已不存在');
    }
    await _replaceSessions([
      for (final session in _sessions)
        if (session.id != id) session,
    ]);
  }

  /// 生成导出用的完整记录：已完成记录，加上截至 [at] 被冻结的进行中计时。
  ///
  /// 只读取状态，不修改本机正在运行的计时。
  List<WorkSession> backupSessionsAt(DateTime at) {
    final result = <WorkSession>[..._sessions];
    final activeSnapshot = _active;
    if (activeSnapshot != null) {
      final end = at.isAfter(activeSnapshot.start) ? at : activeSnapshot.start;
      if (end.isAfter(activeSnapshot.start)) {
        result.add(
          WorkSession(
            id: activeSnapshot.id,
            start: activeSnapshot.start,
            end: end,
          ),
        );
      }
    }
    result.sort(_compareSessions);
    return result;
  }

  /// 用导入的备份替换当前全部记录（包括正在进行的计时）。
  Future<void> importSessions(Iterable<WorkSession> sessions) async {
    _ensureWritable();
    final next = <WorkSession>[];
    final ids = <String>{};
    for (final session in sessions) {
      if (!ids.add(session.id)) {
        throw const WorkLogValidationException('备份中有重复或无效的记录标识');
      }
      if (session.end.isBefore(session.start)) {
        throw const WorkLogValidationException('备份中有结束时间早于开始时间的记录');
      }
      next.add(session);
    }
    next.sort(_compareSessions);

    final previousSessions = _sessions;
    final previousActive = _active;
    _busy = true;
    _sessions = next;
    _active = null;
    _armTicker();
    _notifySafely();
    try {
      await _persist();
    } catch (_) {
      _sessions = previousSessions;
      _active = previousActive;
      _busy = false;
      _armTicker();
      _notifySafely();
      rethrow;
    }
    _busy = false;
    _notifySafely();
  }

  /// 应用进入后台时暂停秒级重绘，回到前台后立刻按真实时间恢复。
  void setAppActive(bool isActive) {
    if (_appIsActive == isActive) return;
    _appIsActive = isActive;
    _armTicker();
    if (isActive) _notifySafely();
  }

  void _ensureWritable() {
    if (!_loaded) {
      throw const WorkLogValidationException('工时记录还没有加载完成');
    }
    if (_busy) {
      throw const WorkLogValidationException('正在保存，请稍候');
    }
  }

  void _validateInterval({
    required DateTime start,
    required DateTime end,
    String? ignoreSessionId,
  }) {
    final current = now();
    if (!end.isAfter(start)) {
      throw const WorkLogValidationException('结束时间需要晚于开始时间');
    }
    if (end.isAfter(current)) {
      throw const WorkLogValidationException('结束时间不能晚于现在');
    }
    for (final session in _sessions) {
      if (session.id == ignoreSessionId) continue;
      if (_overlaps(start, end, session.start, session.end)) {
        throw const WorkLogValidationException('这段时间与已有记录重叠，请调整时间');
      }
    }
    final activeSnapshot = _active;
    if (activeSnapshot != null) {
      final activeEnd = current.isAfter(activeSnapshot.start)
          ? current
          : activeSnapshot.start;
      if (_overlaps(start, end, activeSnapshot.start, activeEnd)) {
        throw const WorkLogValidationException('这段时间与正在进行的计时重叠，请先结束计时');
      }
    }
  }

  static bool _overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    return aStart.isBefore(bEnd) && aEnd.isAfter(bStart);
  }

  Future<void> _replaceSessions(List<WorkSession> next) async {
    final previous = _sessions;
    _busy = true;
    _sessions = next..sort(_compareSessions);
    _notifySafely();
    try {
      await _persist();
    } catch (_) {
      _sessions = previous;
      _busy = false;
      _notifySafely();
      rethrow;
    }
    _busy = false;
    _notifySafely();
  }

  Future<void> _persist() {
    return _store.write(
      WorkLogCodec.encode(WorkLogData(sessions: _sessions, active: _active)),
    );
  }

  static int _compareSessions(WorkSession a, WorkSession b) {
    final byStart = a.start.compareTo(b.start);
    if (byStart != 0) return byStart;
    final byEnd = a.end.compareTo(b.end);
    if (byEnd != 0) return byEnd;
    return a.id.compareTo(b.id);
  }

  void _armTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (!_tickerEnabled || !_appIsActive || !_loaded || _disposed) return;

    if (_active != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_disposed) notifyListeners();
      });
      return;
    }

    // 空闲时只在跨入新的一天时刷新一次，让「今天」和月历不会停留在昨天。
    final current = now();
    final nextMidnight = DateTime(current.year, current.month, current.day + 1);
    var delay = nextMidnight.difference(current);
    if (delay <= Duration.zero) delay = const Duration(seconds: 1);
    _ticker = Timer(delay + const Duration(milliseconds: 20), () {
      if (_disposed) return;
      _ticker = null;
      notifyListeners();
      _armTicker();
    });
  }

  void _notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    super.dispose();
  }
}
