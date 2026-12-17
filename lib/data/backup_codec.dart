import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/work_session.dart';
import '../utils/formatters.dart';

@immutable
class WorkLogBackup {
  const WorkLogBackup({required this.exportedAt, required this.sessions});

  final DateTime exportedAt;
  final List<WorkSession> sessions;
}

/// 工时备份文件的独立格式（v1）。
///
/// 与本地快照不同，备份不包含“正在进行的计时”：导出时会把当前计时冻结为
/// 一段已结束记录，保证换机恢复后不会从旧时间点继续狂奔。
class BackupCodec {
  const BackupCodec._();

  static const String format = 'zhaoxi-worklog-backup';
  static const int version = 1;
  static const int maxSessions = 50000;

  static String encode({
    required Iterable<WorkSession> sessions,
    required DateTime exportedAt,
  }) {
    return jsonEncode({
      'format': format,
      'version': version,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'sessions': [for (final session in sessions) session.toJson()],
    });
  }

  static WorkLogBackup decode(String raw) {
    if (raw.trim().isEmpty) {
      throw const FormatException('备份文件是空的');
    }
    final dynamic parsed;
    try {
      parsed = jsonDecode(raw);
    } on FormatException {
      throw const FormatException('文件不是有效的 JSON 备份');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式不正确');
    }
    if (parsed['format'] != format) {
      throw const FormatException('这不是朝夕工时的备份文件');
    }
    if (parsed['version'] != version) {
      throw const FormatException('备份文件版本不受支持');
    }

    final rawExportedAt = parsed['exportedAt'];
    final exportedAt = rawExportedAt is String
        ? DateTime.tryParse(rawExportedAt)
        : null;
    if (exportedAt == null) {
      throw const FormatException('备份导出时间格式不正确');
    }

    final rawSessions = parsed['sessions'];
    if (rawSessions is! List) {
      throw const FormatException('备份中的工时列表格式不正确');
    }
    if (rawSessions.length > maxSessions) {
      throw const FormatException('备份中的工时记录数量过多');
    }

    final sessions = <WorkSession>[];
    final ids = <String>{};
    for (final item in rawSessions) {
      if (item is! Map) {
        throw const FormatException('备份中的工时记录格式不正确');
      }
      final session = WorkSession.fromJson(Map<String, dynamic>.from(item));
      if (!ids.add(session.id)) {
        throw const FormatException('备份中存在重复的记录标识');
      }
      sessions.add(session);
    }
    sessions.sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      if (byStart != 0) return byStart;
      final byEnd = a.end.compareTo(b.end);
      if (byEnd != 0) return byEnd;
      return a.id.compareTo(b.id);
    });

    return WorkLogBackup(exportedAt: exportedAt.toLocal(), sessions: sessions);
  }

  /// 供系统“保存文件”界面使用的默认文件名。
  static String suggestedFileName(DateTime localTime) {
    return 'zhaoxi-worklog-${localTime.year}'
        '${twoDigits(localTime.month)}${twoDigits(localTime.day)}-'
        '${twoDigits(localTime.hour)}${twoDigits(localTime.minute)}.json';
  }
}
