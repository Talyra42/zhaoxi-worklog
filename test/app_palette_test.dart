import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhaoxi_worklog/theme/app_color_options.dart';
import 'package:zhaoxi_worklog/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final aLum = a.computeLuminance();
  final bLum = b.computeLuminance();
  final lighter = aLum > bLum ? aLum : bLum;
  final darker = aLum > bLum ? bLum : aLum;
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectReadable(AppColors colors, String label) {
  expect(
    _contrast(colors.ink, colors.paper),
    greaterThanOrEqualTo(7),
    reason: '$label: ink on paper',
  );
  expect(
    _contrast(colors.ink, colors.surface),
    greaterThanOrEqualTo(7),
    reason: '$label: ink on surface',
  );
  expect(
    _contrast(colors.inkSoft, colors.surface),
    greaterThanOrEqualTo(4.5),
    reason: '$label: inkSoft on surface',
  );
  expect(
    _contrast(colors.accent, colors.paper),
    greaterThanOrEqualTo(4.5),
    reason: '$label: accent on paper',
  );
  expect(
    _contrast(colors.accent, colors.surface),
    greaterThanOrEqualTo(4.5),
    reason: '$label: accent on surface',
  );
  expect(
    _contrast(colors.accent, colors.accentSoft),
    greaterThanOrEqualTo(4.5),
    reason: '$label: accent on accentSoft',
  );
  expect(
    _contrast(colors.onAction, colors.actionBg),
    greaterThanOrEqualTo(4.5),
    reason: '$label: onAction on actionBg',
  );
  expect(
    _contrast(colors.onBrand, colors.brand),
    greaterThanOrEqualTo(4.5),
    reason: '$label: onBrand on brand',
  );
  expect(
    _contrast(colors.heroSub, colors.heroStart),
    greaterThanOrEqualTo(4.5),
    reason: '$label: heroSub on heroStart',
  );
  expect(
    _contrast(colors.heroOn, colors.heroStart),
    greaterThanOrEqualTo(7),
    reason: '$label: heroOn on heroStart',
  );
  expect(
    _contrast(colors.warmTagText, colors.coralSoft),
    greaterThanOrEqualTo(4.5),
    reason: '$label: warmTagText on coralSoft',
  );
  expect(
    _contrast(colors.heatForegrounds[0], colors.heatColors[0]),
    greaterThanOrEqualTo(4.5),
    reason: '$label: heat level 0 text',
  );
  for (var level = 1; level <= 5; level++) {
    expect(
      _contrast(colors.heatForegrounds[level], colors.heatColors[level]),
      greaterThanOrEqualTo(4.5),
      reason: '$label: heat level $level text',
    );
  }
}

void main() {
  test('松绿预设保持原有手工调色板，其他预设生成不同且完整的调色板', () {
    expect(kPineColorOption.seed, kFallbackSeedColor);
    expect(AppColors.light.accent, const Color(0xFF1D4B3D));
    expect(AppColors.dark.accent, const Color(0xFF9ACDB4));

    final oceanLight = AppColors.fromSeed(kOceanSeedColor, Brightness.light);
    final oceanDark = AppColors.fromSeed(kOceanSeedColor, Brightness.dark);
    expect(oceanLight.accent, isNot(AppColors.light.accent));
    expect(oceanDark.accent, isNot(AppColors.dark.accent));
    expect(oceanLight.brightness, Brightness.light);
    expect(oceanDark.brightness, Brightness.dark);
    expect(oceanLight.paper, isNot(AppColors.light.paper));
    expect(oceanDark.surface, isNot(AppColors.dark.surface));
    expect(oceanLight.heatColors, isNot(AppColors.light.heatColors));
    expect(oceanDark.heatColors, isNot(AppColors.dark.heatColors));
  });

  test('所有预设色在浅色与深色模式下都有可读的文字、按钮与热力格', () {
    for (final option in kPresetColorOptions) {
      _expectReadable(
        AppColors.fromSeed(option.seed, Brightness.light),
        '${option.id}/light',
      );
      _expectReadable(
        AppColors.fromSeed(option.seed, Brightness.dark),
        '${option.id}/dark',
      );
    }
  });

  test('常见系统壁纸强调色（蓝、金、粉、灰）的自动配色同样通过对比度校验', () {
    const systemSamples = [
      Color(0xFF4285F4),
      Color(0xFFF9AB00),
      Color(0xFFE871A8),
      Color(0xFF777777),
    ];
    for (final seed in systemSamples) {
      _expectReadable(
        AppColors.fromSeed(seed, Brightness.light),
        'system $seed/light',
      );
      _expectReadable(
        AppColors.fromSeed(seed, Brightness.dark),
        'system $seed/dark',
      );
    }
  });

  test('随机色相在两种模式下都能生成可读配色', () {
    for (var hue = 0; hue < 360; hue += 37) {
      final seed = HSLColor.fromAHSL(1, hue.toDouble(), 0.65, 0.48).toColor();
      _expectReadable(
        AppColors.fromSeed(seed, Brightness.light),
        'hue $hue/light',
      );
      _expectReadable(
        AppColors.fromSeed(seed, Brightness.dark),
        'hue $hue/dark',
      );
    }
  });

  test('AppTheme.fromColors 会安装对应调色板', () {
    final colors = AppColors.fromSeed(kRoseSeedColor, Brightness.dark);
    final theme = AppTheme.fromColors(colors);
    expect(theme.extension<AppColors>(), same(colors));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, colors.paper);
    expect(theme.colorScheme.primary, colors.actionBg);
    expect(theme.colorScheme.surface, colors.surface);
  });
}
