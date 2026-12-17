import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 朝夕工时的动态调色板，浅色 / 深色两套语义色随主题一起切换。
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brightness,
    required this.paper,
    required this.paperDeep,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.brand,
    required this.brandDeep,
    required this.brandMid,
    required this.onBrand,
    required this.accent,
    required this.accentSoft,
    required this.accentTint,
    required this.terracotta,
    required this.coral,
    required this.coralSoft,
    required this.warmTagText,
    required this.gold,
    required this.danger,
    required this.dangerSoft,
    required this.onDanger,
    required this.actionBg,
    required this.onAction,
    required this.navGlass,
    required this.navGlassBorder,
    required this.navUnselectedFg,
    required this.heatColors,
    required this.heatForegrounds,
    required this.heatFutureBackground,
    required this.heatFutureText,
    required this.heroStart,
    required this.heroEnd,
    required this.heroBorder,
    required this.heroOn,
    required this.heroSub,
    required this.heroPillBg,
    required this.heroPillFg,
    required this.heroPillDot,
    required this.heroButtonBg,
    required this.heroButtonFg,
    required this.ongoingSurface,
    required this.ongoingBorder,
    required this.warmGlow,
    required this.coolGlow,
    required this.summaryIconStart,
    required this.summaryIconEnd,
    required this.selectionBorder,
    required this.shadow,
    required this.barrier,
  });

  final Brightness brightness;

  // 基础表面与文字
  final Color paper;
  final Color paperDeep;
  final Color surface;
  final Color surfaceMuted;
  final Color ink;
  final Color inkSoft;
  final Color muted;
  final Color line;
  final Color lineStrong;

  // 品牌与绿色强调色
  final Color brand;
  final Color brandDeep;
  final Color brandMid;
  final Color onBrand;
  final Color accent;
  final Color accentSoft;
  final Color accentTint;

  // 暖色强调
  final Color terracotta;
  final Color coral;
  final Color coralSoft;
  final Color warmTagText;
  final Color gold;

  // 状态色与主操作
  final Color danger;
  final Color dangerSoft;
  final Color onDanger;
  final Color actionBg;
  final Color onAction;

  // 透明悬浮底部导航
  final Color navGlass;
  final Color navGlassBorder;
  final Color navUnselectedFg;

  // 热力日历
  final List<Color> heatColors;
  final List<Color> heatForegrounds;
  final Color heatFutureBackground;
  final Color heatFutureText;

  // 计时主卡片
  final Color heroStart;
  final Color heroEnd;
  final Color heroBorder;
  final Color heroOn;
  final Color heroSub;
  final Color heroPillBg;
  final Color heroPillFg;
  final Color heroPillDot;
  final Color heroButtonBg;
  final Color heroButtonFg;

  // 进行中记录、光晕等装饰
  final Color ongoingSurface;
  final Color ongoingBorder;
  final Color warmGlow;
  final Color coolGlow;
  final Color summaryIconStart;
  final Color summaryIconEnd;
  final Color selectionBorder;
  final Color shadow;
  final Color barrier;

  /// 珊瑚色底上始终使用深色文字，两套主题都保持足够对比度。
  static const Color onCoral = Color(0xFF1B2B25);

  static const AppColors light = AppColors(
    brightness: Brightness.light,
    paper: Color(0xFFF4F0E6),
    paperDeep: Color(0xFFEAE5D8),
    surface: Color(0xFFFFFCF5),
    surfaceMuted: Color(0xFFF7F3E9),
    ink: Color(0xFF1B2B25),
    inkSoft: Color(0xFF4F6057),
    muted: Color(0xFF647069),
    line: Color(0xFFE4DDCE),
    lineStrong: Color(0xFFD4CCBB),
    brand: Color(0xFF1D4B3D),
    brandDeep: Color(0xFF143A2F),
    brandMid: Color(0xFF28604F),
    onBrand: Color(0xFFFFF9EE),
    accent: Color(0xFF1D4B3D),
    accentSoft: Color(0xFFEAF1EA),
    accentTint: Color(0xFFDCEADF),
    terracotta: Color(0xFFC9593D),
    coral: Color(0xFFF0A47A),
    coralSoft: Color(0xFFFBE3D4),
    warmTagText: Color(0xFF8E3F25),
    gold: Color(0xFFE4B464),
    danger: Color(0xFFB94735),
    dangerSoft: Color(0xFFFBEAE5),
    onDanger: Colors.white,
    actionBg: Color(0xFF1D4B3D),
    onAction: Color(0xFFFFF9EE),
    navGlass: Color(0x99FFFCF5),
    navGlassBorder: Color(0xB3DAD3C4),
    navUnselectedFg: Color(0xFF4F6057),
    heatColors: [
      Color(0xFFEAE5D8),
      Color(0xFFDCEADF),
      Color(0xFFB4D5C3),
      Color(0xFF7FB29A),
      Color(0xFF3F7C66),
      Color(0xFF183F34),
    ],
    heatForegrounds: [
      Color(0xFF4F6057),
      Color(0xFF1B2B25),
      Color(0xFF1B2B25),
      Color(0xFF1B2B25),
      Color(0xFFFFFBF4),
      Color(0xFFFFFBF4),
    ],
    heatFutureBackground: Color(0xFFF2EEE4),
    heatFutureText: Color(0xFF647069),
    heroStart: Color(0xFF255849),
    heroEnd: Color(0xFF153A2F),
    heroBorder: Color(0x14FFFFFF),
    heroOn: Color(0xFFFFF9EE),
    heroSub: Color(0xFFC8D8CF),
    heroPillBg: Color(0x1CFFF9EE),
    heroPillFg: Color(0xFFFFF9EE),
    heroPillDot: Color(0xFFE4B464),
    heroButtonBg: Color(0xFFFFF9EE),
    heroButtonFg: Color(0xFF143A2F),
    ongoingSurface: Color(0xFFF1F7F0),
    ongoingBorder: Color(0xFFB9D4C3),
    warmGlow: Color(0xFFEBC88E),
    coolGlow: Color(0xFFBBD8C9),
    summaryIconStart: Color(0xFFE8F1E8),
    summaryIconEnd: Color(0xFFF6EEDA),
    selectionBorder: Color(0xFFC8DDD0),
    shadow: Color(0xFF0D1F19),
    barrier: Color(0x6B14221C),
  );

  static const AppColors dark = AppColors(
    brightness: Brightness.dark,
    paper: Color(0xFF0F1815),
    paperDeep: Color(0xFF203129),
    surface: Color(0xFF17231F),
    surfaceMuted: Color(0xFF121D19),
    ink: Color(0xFFF2EBDD),
    inkSoft: Color(0xFFA6B3AA),
    muted: Color(0xFF7F9187),
    line: Color(0xFF2A3B33),
    lineStrong: Color(0xFF3B5046),
    brand: Color(0xFF285E4C),
    brandDeep: Color(0xFF0D2A21),
    brandMid: Color(0xFF76B39A),
    onBrand: Color(0xFFFFF8EA),
    accent: Color(0xFF9ACDB4),
    accentSoft: Color(0xFF1A3128),
    accentTint: Color(0xFF26473A),
    terracotta: Color(0xFFF0A47A),
    coral: Color(0xFFF0A47A),
    coralSoft: Color(0xFF3C2A21),
    warmTagText: Color(0xFFFFD7BD),
    gold: Color(0xFFE4B464),
    danger: Color(0xFFFF9B8B),
    dangerSoft: Color(0xFF3A221E),
    onDanger: Color(0xFF3A0B06),
    actionBg: Color(0xFFDCE9DE),
    onAction: Color(0xFF11261E),
    navGlass: Color(0x9917231F),
    navGlassBorder: Color(0xB32A3B33),
    navUnselectedFg: Color(0xFFD8E2DA),
    heatColors: [
      Color(0xFF1A2823),
      Color(0xFF1F3A31),
      Color(0xFF295645),
      Color(0xFF3A7C65),
      Color(0xFF63AF92),
      Color(0xFF9AD2B7),
    ],
    heatForegrounds: [
      Color(0xFF929F97),
      Color(0xFFD7E3DB),
      Color(0xFFECF4EF),
      Color(0xFFFFF9EE),
      Color(0xFF0E231C),
      Color(0xFF0F281F),
    ],
    heatFutureBackground: Color(0xFF14201B),
    heatFutureText: Color(0xFF6F8177),
    heroStart: Color(0xFF1E4A3C),
    heroEnd: Color(0xFF0D2A21),
    heroBorder: Color(0x26FFF9EE),
    heroOn: Color(0xFFFFF9EE),
    heroSub: Color(0xFFBBD1C6),
    heroPillBg: Color(0x1CFFF9EE),
    heroPillFg: Color(0xFFFFF9EE),
    heroPillDot: Color(0xFFE4B464),
    heroButtonBg: Color(0xFFFFF9EE),
    heroButtonFg: Color(0xFF143A2F),
    ongoingSurface: Color(0xFF193128),
    ongoingBorder: Color(0xFF3C6353),
    warmGlow: Color(0xFF9C6A45),
    coolGlow: Color(0xFF3D806B),
    summaryIconStart: Color(0xFF1F3C31),
    summaryIconEnd: Color(0xFF302B1F),
    selectionBorder: Color(0xFF3D6353),
    shadow: Color(0xFF000000),
    barrier: Color(0xCC000000),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ?? light;
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => AppColors.of(this);
}

abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light);

  static ThemeData dark() => _build(AppColors.dark);

  static SystemUiOverlayStyle systemUiOverlayStyleFor(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = colors.brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: colors.paper,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData _build(AppColors colors) {
    final brightness = colors.brightness;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Outfit',
      fontFamilyFallback: const ['sans-serif'],
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.brand,
          brightness: brightness,
        ).copyWith(
          primary: colors.actionBg,
          onPrimary: colors.onAction,
          primaryContainer: colors.accentSoft,
          onPrimaryContainer: colors.ink,
          secondary: colors.coral,
          onSecondary: AppColors.onCoral,
          secondaryContainer: colors.coralSoft,
          onSecondaryContainer: colors.warmTagText,
          surface: colors.surface,
          onSurface: colors.ink,
          surfaceContainerLowest: colors.surface,
          surfaceContainerLow: colors.surfaceMuted,
          surfaceContainer: colors.paper,
          surfaceContainerHigh: colors.paperDeep,
          surfaceContainerHighest: colors.line,
          outline: colors.lineStrong,
          outlineVariant: colors.line,
          error: colors.danger,
          onError: colors.onDanger,
          errorContainer: colors.dangerSoft,
          onErrorContainer: colors.ink,
          shadow: colors.shadow,
          scrim: colors.barrier,
        );

    final textTheme = base.textTheme
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            height: 1.22,
            letterSpacing: -0.4,
          ),
          headlineMedium: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            height: 1.25,
            letterSpacing: -0.25,
          ),
          headlineSmall: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
          titleLarge: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          titleSmall: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          bodyLarge: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            height: 1.55,
          ),
          bodyMedium: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
          bodySmall: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
          labelLarge: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
          labelMedium: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
          labelSmall: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 1.35,
            letterSpacing: 0.15,
          ),
        )
        .apply(bodyColor: colors.ink, displayColor: colors.ink);

    final rounded16 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final isDark = brightness == Brightness.dark;
    final snackBackground = isDark ? colors.paperDeep : const Color(0xFF203A31);
    final snackForeground = isDark ? colors.ink : colors.onBrand;
    final snackAction = isDark ? colors.coral : colors.coral;

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.paper,
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(
        bodyColor: colors.onBrand,
        displayColor: colors.onBrand,
      ),
      extensions: [colors],
      dividerColor: colors.line,
      splashFactory: InkRipple.splashFactory,
      highlightColor: colors.accent.withValues(alpha: 0.05),
      splashColor: colors.accent.withValues(alpha: 0.08),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.accent,
        selectionColor: colors.accentTint,
        selectionHandleColor: colors.accent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.actionBg,
          foregroundColor: colors.onAction,
          disabledBackgroundColor: colors.line,
          disabledForegroundColor: colors.muted,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: rounded16,
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.accent,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: colors.lineStrong, width: 1),
          shape: rounded16,
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.ink,
          highlightColor: colors.accent.withValues(alpha: 0.07),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colors.danger),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        modalBackgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackBackground,
        contentTextStyle: TextStyle(
          fontFamily: 'Outfit',
          color: snackForeground,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
        actionTextColor: snackAction,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        showCloseIcon: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: colors.inkSoft),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        headerBackgroundColor: colors.brand,
        headerForegroundColor: colors.onBrand,
        headerHeadlineStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: colors.onBrand,
        ),
        headerHelpStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 13,
          color: colors.onBrand.withValues(alpha: 0.82),
        ),
        weekdayStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colors.inkSoft,
        ),
        dayStyle: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        todayBorder: BorderSide(color: colors.accent, width: 1.2),
        todayForegroundColor: WidgetStatePropertyAll(colors.accent),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.muted.withValues(alpha: 0.45);
          }
          if (states.contains(WidgetState.selected)) {
            return colors.onAction;
          }
          return colors.ink;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.actionBg;
          return null;
        }),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colors.onAction;
          }
          return colors.ink;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.actionBg;
          return null;
        }),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: colors.inkSoft,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: colors.accent,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.accent),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(color: colors.paper, fontSize: 12),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}
