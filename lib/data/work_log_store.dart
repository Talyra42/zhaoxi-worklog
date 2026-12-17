import 'package:shared_preferences/shared_preferences.dart';

/// 持久化边界，便于在测试中替换为内存或故障实现。
abstract interface class WorkLogStore {
  Future<String?> read();

  Future<void> write(String value);
}

/// 使用 Android 应用私有的 SharedPreferences（DataStore 后端）保存。
///
/// 应用未申请网络权限，且 Android 清单关闭了系统云备份。
class SharedPreferencesWorkLogStore implements WorkLogStore {
  SharedPreferencesWorkLogStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const String storageKey = 'zhaoxi_worklog_snapshot_v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(storageKey);

  @override
  Future<void> write(String value) => _preferences.setString(storageKey, value);
}
