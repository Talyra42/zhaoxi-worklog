import 'package:flutter/services.dart';

/// 系统文件选择器的抽象，方便在组件测试中替换为内存实现。
abstract interface class BackupFileGateway {
  /// 返回 `true` 表示已保存，`null` 表示用户取消。
  Future<bool?> exportJson({required String fileName, required String content});

  /// 返回文件文本；用户取消时返回 `null`。
  Future<String?> importJson();
}

/// 通过 Android Storage Access Framework 保存 / 读取用户选择的 JSON 文件。
///
/// 使用系统文件选择器，不需要存储权限，也不会访问网络。
class MethodChannelBackupFileGateway implements BackupFileGateway {
  const MethodChannelBackupFileGateway();

  static const MethodChannel _channel = MethodChannel(
    'com.zhaoxi.worklog/files',
  );

  @override
  Future<bool?> exportJson({
    required String fileName,
    required String content,
  }) {
    return _channel.invokeMethod<bool>('exportJson', {
      'filename': fileName,
      'content': content,
    });
  }

  @override
  Future<String?> importJson() {
    return _channel.invokeMethod<String>('importJson');
  }
}
