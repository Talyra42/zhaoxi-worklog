import 'dart:math';

import 'package:flutter/foundation.dart';

/// 一段已经结束的工时记录。时间以本机本地时间参与展示，以 UTC 毫秒落盘。
@immutable
class WorkSession {
  WorkSession({required this.id, required this.start, required this.end})
    : assert(id != ''),
      assert(!end.isBefore(start));

  final String id;
  final DateTime start;
  final DateTime end;

  Duration get duration => end.difference(start);

  Map<String, Object> toJson() => {
    'id': id,
    'start': start.millisecondsSinceEpoch,
    'end': end.millisecondsSinceEpoch,
  };

  factory WorkSession.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final startMs = json['start'];
    final endMs = json['end'];
    if (id is! String || id.isEmpty || startMs is! int || endMs is! int) {
      throw const FormatException('工时记录格式不正确');
    }
    try {
      final start = DateTime.fromMillisecondsSinceEpoch(startMs);
      final end = DateTime.fromMillisecondsSinceEpoch(endMs);
      if (end.isBefore(start)) {
        throw const FormatException('工时记录的结束时间早于开始时间');
      }
      return WorkSession(id: id, start: start, end: end);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('工时记录的时间超出有效范围');
    }
  }
}

/// 当前正在进行中的计时。它不属于 [WorkSession]，直到用户点击结束。
@immutable
class ActiveSession {
  const ActiveSession({required this.id, required this.start});

  final String id;
  final DateTime start;

  Map<String, Object> toJson() => {
    'id': id,
    'start': start.millisecondsSinceEpoch,
  };

  factory ActiveSession.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final startMs = json['start'];
    if (id is! String || id.isEmpty || startMs is! int) {
      throw const FormatException('进行中的计时格式不正确');
    }
    try {
      return ActiveSession(
        id: id,
        start: DateTime.fromMillisecondsSinceEpoch(startMs),
      );
    } catch (_) {
      throw const FormatException('进行中的计时时间超出有效范围');
    }
  }
}

@immutable
class WorkLogData {
  const WorkLogData({this.sessions = const [], this.active});

  final List<WorkSession> sessions;
  final ActiveSession? active;
}

class WorkLogValidationException implements Exception {
  const WorkLogValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 使用时间戳加随机数生成不依赖网络的唯一标识。
String generateWorkLogId(DateTime timestamp) {
  final random = Random.secure().nextInt(0xFFFFFFFF);
  return '${timestamp.microsecondsSinceEpoch.toRadixString(36)}-'
      '${random.toRadixString(36).padLeft(7, '0')}';
}
