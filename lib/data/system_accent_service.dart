import 'package:flutter/services.dart';

/// 读取 Android 12+ 的系统壁纸强调色（Material You 动态取色）。
///
/// 旧系统或读取失败时返回 `null`，由调用方回退到松绿调色板。
class SystemAccentService {
  const SystemAccentService();

  static const MethodChannel _channel = MethodChannel(
    'com.zhaoxi.worklog/system_color',
  );

  Future<Color?> readSystemAccentColor() async {
    try {
      final value = await _channel.invokeMethod<num>('getSystemAccentColor');
      if (value == null) return null;
      return Color(value.toInt() & 0xFFFFFFFF);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
