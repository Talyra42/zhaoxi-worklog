import 'package:flutter/material.dart';

import '../data/backup_codec.dart';
import '../data/backup_file_gateway.dart';
import '../logic/app_theme_controller.dart';
import '../logic/work_log_controller.dart';
import '../models/work_session.dart';
import '../theme/app_color_options.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/brand_mark.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.themeController,
    required this.backupGateway,
    this.systemAccentColor,
  });

  final WorkLogController controller;
  final AppThemeController themeController;
  final BackupFileGateway backupGateway;
  final Color? systemAccentColor;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _exporting = false;
  bool _importing = false;

  Future<void> _exportData() async {
    if (_exporting || _importing) return;
    final messenger = ScaffoldMessenger.of(context);
    final controller = widget.controller;
    if (controller.isBusy) return;

    final now = controller.now();
    final sessions = controller.backupSessionsAt(now);
    if (sessions.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('还没有可导出的工时记录')));
      return;
    }
    final includedActive = controller.isRunning;

    setState(() => _exporting = true);
    try {
      final content = BackupCodec.encode(sessions: sessions, exportedAt: now);
      final saved = await widget.backupGateway.exportJson(
        fileName: BackupCodec.suggestedFileName(now),
        content: content,
      );
      if (!mounted) return;
      if (saved == true) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                includedActive
                    ? '已导出 ${sessions.length} 段工时记录（含正在进行的计时）'
                    : '已导出 ${sessions.length} 段工时记录',
              ),
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('导出失败，请重试')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _importData() async {
    if (_exporting || _importing) return;
    final messenger = ScaffoldMessenger.of(context);
    final controller = widget.controller;
    if (controller.isBusy) return;

    setState(() => _importing = true);
    try {
      final raw = await widget.backupGateway.importJson();
      if (!mounted) return;
      if (raw == null) return;

      final backup = BackupCodec.decode(raw);
      if (!mounted) return;
      // 确认框展示期间不再转动加载指示器，避免无意义的后台重绘。
      setState(() => _importing = false);

      final total = backup.sessions.fold(
        Duration.zero,
        (sum, session) => sum + session.end.difference(session.start),
      );
      final exportedAt = backup.exportedAt.toLocal();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('导入备份？'),
            content: Text(
              '备份时间：${formatShortDateTime(exportedAt, referenceYear: controller.now().year)}\n'
              '包含 ${backup.sessions.length} 段工时，共 ${formatDurationHuman(total)}。\n\n'
              '导入后将替换这台设备上的全部现有记录和正在进行的计时。',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                key: const Key('confirm-import-button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('导入并替换'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;

      setState(() => _importing = true);
      await controller.importSessions(backup.sessions);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('已导入 ${backup.sessions.length} 段工时记录')),
        );
    } on FormatException catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('无法导入：${error.message}')));
    } on WorkLogValidationException catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('读取备份失败，请重试')));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    final themeController = widget.themeController;

    return Stack(
      children: [
        AmbientGlow(
          color: colors.warmGlow,
          opacity: isDark ? 0.20 : 0.28,
          size: 300,
        ),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              104 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BrandHeader(onToggleTheme: themeController.toggle),
                    const SizedBox(height: 24),
                    Text(
                      '设置',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        height: 1.25,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _SettingsCard(
                      icon: Icons.palette_outlined,
                      title: '外观',
                      children: [
                        Text(
                          '主题',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _ThemeModeSelector(
                          mode: themeController.mode,
                          onChanged: themeController.setMode,
                        ),
                        const SizedBox(height: 18),
                        Container(height: 1, color: colors.line),
                        const SizedBox(height: 18),
                        Text(
                          '主题颜色',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _SystemColorTile(
                          selected: themeController.colorId == kSystemColorId,
                          systemAccentColor: widget.systemAccentColor,
                          onTap: () =>
                              themeController.setColorId(kSystemColorId),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            for (final option in kPresetColorOptions)
                              Expanded(
                                child: _ColorSwatchButton(
                                  option: option,
                                  selected:
                                      themeController.colorId == option.id,
                                  onTap: () =>
                                      themeController.setColorId(option.id),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SettingsCard(
                      icon: Icons.inventory_2_outlined,
                      title: '数据',
                      children: [
                        _SettingsActionRow(
                          actionKey: const Key('export-data-button'),
                          icon: Icons.arrow_upward_rounded,
                          title: '导出数据',
                          subtitle: '保存为 JSON 备份文件',
                          busy: _exporting,
                          onTap: _exporting || _importing ? null : _exportData,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Container(height: 1, color: colors.line),
                        ),
                        _SettingsActionRow(
                          actionKey: const Key('import-data-button'),
                          icon: Icons.arrow_downward_rounded,
                          title: '导入数据',
                          subtitle: '从备份文件恢复工时记录',
                          busy: _importing,
                          onTap: _exporting || _importing ? null : _importData,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.line),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.22 : 0.05),
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: colors.accent),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  height: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  static const List<(ThemeMode, String)> _options = [
    (ThemeMode.system, '跟随系统'),
    (ThemeMode.light, '浅色'),
    (ThemeMode.dark, '深色'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        children: [
          for (final option in _options)
            Expanded(
              child: _ThemeModeButton(
                mode: option.$1,
                label: option.$2,
                selected: mode == option.$1,
                onTap: () => onChanged(option.$1),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onAction : colors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('theme-option-${mode.name}'),
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.actionBg : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: foreground,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SystemColorTile extends StatelessWidget {
  const _SystemColorTile({
    required this.selected,
    required this.systemAccentColor,
    required this.onTap,
  });

  final bool selected;
  final Color? systemAccentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = systemAccentColor ?? colors.accent;
    final secondary = Color.lerp(
      systemAccentColor ?? colors.brand,
      colors.gold,
      0.55,
    )!;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('color-option-system'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : colors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? colors.accent.withValues(alpha: 0.55)
                  : colors.line,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, secondary],
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '跟随系统',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      systemAccentColor != null
                          ? '使用 Android 系统壁纸配色'
                          : '系统配色不可用时使用松绿',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: colors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: selected
                    ? colors.accent
                    : colors.muted.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AppColorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final checkColor = option.seed.computeLuminance() > 0.45
        ? const Color(0xFF1B2B25)
        : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('color-option-${option.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? colors.ink : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: option.seed,
                    ),
                    alignment: Alignment.center,
                    child: selected
                        ? Icon(Icons.check_rounded, size: 18, color: checkColor)
                        : null,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  option.label,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? colors.ink : colors.inkSoft,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsActionRow extends StatelessWidget {
  const _SettingsActionRow({
    required this.actionKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onTap,
  });

  final Key actionKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: actionKey,
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: colors.accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: colors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (busy)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.accent,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: colors.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
