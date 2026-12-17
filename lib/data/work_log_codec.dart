import 'dart:convert';

import '../models/work_session.dart';

/// 本地快照的版本化 JSON 编解码器。后续字段变更时可在此做迁移。
class WorkLogCodec {
  const WorkLogCodec._();

  static const int schemaVersion = 1;

  static String encode(WorkLogData data) {
    return jsonEncode({
      'schema': schemaVersion,
      'sessions': [for (final session in data.sessions) session.toJson()],
      'active': data.active?.toJson(),
    });
  }

  static WorkLogData decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const WorkLogData();
    }

    final dynamic parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      throw const FormatException('本地数据不是有效的 JSON');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('本地数据格式不正确');
    }
    if (parsed['schema'] != schemaVersion) {
      throw const FormatException('本地数据版本不受支持');
    }

    final rawSessions = parsed['sessions'];
    if (rawSessions is! List) {
      throw const FormatException('工时记录列表格式不正确');
    }

    final sessions = <WorkSession>[];
    final ids = <String>{};
    for (final item in rawSessions) {
      if (item is! Map) {
        throw const FormatException('工时记录格式不正确');
      }
      final session = WorkSession.fromJson(Map<String, dynamic>.from(item));
      if (!ids.add(session.id)) {
        throw const FormatException('本地数据中存在重复的记录标识');
      }
      sessions.add(session);
    }

    ActiveSession? active;
    final rawActive = parsed['active'];
    if (rawActive != null) {
      if (rawActive is! Map) {
        throw const FormatException('进行中的计时格式不正确');
      }
      active = ActiveSession.fromJson(Map<String, dynamic>.from(rawActive));
      if (ids.contains(active.id)) {
        throw const FormatException('本地数据中存在重复的记录标识');
      }
    }

    return WorkLogData(sessions: sessions, active: active);
  }
}
