import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/system_accent_service.dart';
import 'data/theme_preference_store.dart';
import 'data/work_log_store.dart';
import 'logic/app_theme_controller.dart';
import 'logic/work_log_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final controller = WorkLogController(SharedPreferencesWorkLogStore());
  final themeController = AppThemeController(
    store: SharedPreferencesThemePreferenceStore(),
  );
  await Future.wait([controller.initialize(), themeController.load()]);
  final systemAccentColor = await const SystemAccentService()
      .readSystemAccentColor();
  runApp(
    WorkLogApp(
      controller: controller,
      themeController: themeController,
      systemAccentColor: systemAccentColor,
    ),
  );
}
