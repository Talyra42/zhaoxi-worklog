import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/backup_file_gateway.dart';
import 'logic/app_theme_controller.dart';
import 'logic/work_log_controller.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

class WorkLogApp extends StatefulWidget {
  const WorkLogApp({
    super.key,
    required this.controller,
    this.themeController,
    this.systemAccentColor,
    this.backupGateway,
  });

  final WorkLogController controller;
  final AppThemeController? themeController;

  /// Android 12+ 的系统壁纸强调色；`null` 表示不可用，回退到松绿。
  final Color? systemAccentColor;
  final BackupFileGateway? backupGateway;

  @override
  State<WorkLogApp> createState() => _WorkLogAppState();
}

class _WorkLogAppState extends State<WorkLogApp> {
  late final AppThemeController _themeController =
      widget.themeController ?? AppThemeController();
  late final BackupFileGateway _backupGateway =
      widget.backupGateway ?? const MethodChannelBackupFileGateway();
  ThemeData? _lightTheme;
  ThemeData? _darkTheme;
  String? _themeCacheKey;

  @override
  void dispose() {
    if (widget.themeController == null) _themeController.dispose();
    super.dispose();
  }

  void _updateThemeCache() {
    final colorId = _themeController.colorId;
    final seed = _themeController.resolveSeed(widget.systemAccentColor);
    final staticPine = _themeController.usesStaticPinePalette(
      widget.systemAccentColor,
    );
    final cacheKey = '$colorId:${seed.toARGB32()}:$staticPine';
    if (_themeCacheKey == cacheKey) return;
    _themeCacheKey = cacheKey;
    if (staticPine) {
      _lightTheme = AppTheme.light();
      _darkTheme = AppTheme.dark();
    } else {
      _lightTheme = AppTheme.fromColors(
        AppColors.fromSeed(seed, Brightness.light),
      );
      _darkTheme = AppTheme.fromColors(
        AppColors.fromSeed(seed, Brightness.dark),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _themeController]),
      builder: (context, _) {
        _updateThemeCache();
        return MaterialApp(
          title: '朝夕工时',
          debugShowCheckedModeBanner: false,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeMode: _themeController.mode,
          themeAnimationDuration: Duration.zero,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) {
              final Widget page;
              if (widget.controller.loadError != null) {
                page = _LoadErrorPage(
                  message: widget.controller.loadError!,
                  onRetry: widget.controller.initialize,
                );
              } else if (!widget.controller.isLoaded) {
                page = const _LoadingPage();
              } else {
                page = HomeShell(
                  controller: widget.controller,
                  themeController: _themeController,
                  backupGateway: _backupGateway,
                  systemAccentColor: widget.systemAccentColor,
                );
              }
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.systemUiOverlayStyleFor(context),
                child: page,
              );
            },
          ),
        );
      },
    );
  }
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(height: 14),
            Text(
              '正在读取本机记录…',
              style: TextStyle(color: colors.inkSoft, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorPage extends StatelessWidget {
  const _LoadErrorPage({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: colors.line),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colors.dangerSoft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.error_outline_rounded,
                        color: colors.danger,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '读取记录时遇到问题',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        color: colors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '本地数据不会被自动清空，请重试读取。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        color: colors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('retry-load-button'),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: const Text('重新读取'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
