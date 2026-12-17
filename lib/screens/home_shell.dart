import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/backup_file_gateway.dart';
import '../logic/app_theme_controller.dart';
import '../logic/work_log_controller.dart';
import '../theme/app_theme.dart';
import 'month_page.dart';
import 'settings_page.dart';
import 'timer_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.setAppActive(state == AppLifecycleState.resumed);
  }

  void _selectTab(int index) {
    if (index == _tabIndex) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = index);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 让页面内容从透明导航后方穿过，导航外层不铺任何底色。
      extendBody: true,
      body: IndexedStack(
        index: _tabIndex,
        children: [
          TimerPage(
            controller: widget.controller,
            onToggleTheme: widget.themeController.toggle,
          ),
          MonthPage(
            controller: widget.controller,
            onToggleTheme: widget.themeController.toggle,
          ),
          SettingsPage(
            controller: widget.controller,
            themeController: widget.themeController,
            backupGateway: widget.backupGateway,
            systemAccentColor: widget.systemAccentColor,
          ),
        ],
      ),
      bottomNavigationBar: _BottomNavigation(
        currentIndex: _tabIndex,
        onSelected: _selectTab,
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    key: const Key('nav-timer'),
                    label: '计时',
                    icon: currentIndex == 0
                        ? Icons.hourglass_bottom_rounded
                        : Icons.hourglass_empty_rounded,
                    selected: currentIndex == 0,
                    onTap: () => onSelected(0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _NavItem(
                    key: const Key('nav-month'),
                    label: '月览',
                    icon: currentIndex == 1
                        ? Icons.calendar_month_rounded
                        : Icons.calendar_month_outlined,
                    selected: currentIndex == 1,
                    onTap: () => onSelected(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _NavItem(
                    key: const Key('nav-settings'),
                    label: '设置',
                    icon: currentIndex == 2
                        ? Icons.tune_rounded
                        : Icons.tune_outlined,
                    selected: currentIndex == 2,
                    onTap: () => onSelected(2),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onAction : colors.navUnselectedFg;
    final background = selected ? colors.actionBg : colors.navGlass;
    final borderColor = selected ? colors.actionBg : colors.navGlassBorder;
    final radius = BorderRadius.circular(23);

    return Semantics(
      button: true,
      selected: selected,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 54,
            decoration: BoxDecoration(
              color: background,
              borderRadius: radius,
              border: Border.all(color: borderColor),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: colors.shadow.withValues(
                          alpha: colors.brightness == Brightness.dark
                              ? 0.30
                              : 0.14,
                        ),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                        spreadRadius: -6,
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 20, color: foreground),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: foreground,
                            height: 1.2,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
