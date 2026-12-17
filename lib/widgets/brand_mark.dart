import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 朝夕的品牌符号：地平线上的半轮太阳与三道晨光。
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28, this.color, this.accent});

  final double size;
  final Color? color;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final resolvedColor = color ?? colors.accent;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          color: resolvedColor,
          accent: accent ?? resolvedColor,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 28;
    canvas.save();
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;

    final sunCenter = const Offset(14, 19.3);
    final dome = Path()
      ..moveTo(sunCenter.dx - 6.2, sunCenter.dy)
      ..arcTo(
        Rect.fromCircle(center: sunCenter, radius: 6.2),
        math.pi,
        math.pi,
        false,
      )
      ..close();
    canvas.drawPath(dome, Paint()..color = accent);

    for (final degrees in [-146, -90, -34]) {
      final angle = degrees * math.pi / 180;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        sunCenter + direction * 9.0,
        sunCenter + direction * 11.7,
        stroke,
      );
    }

    canvas.drawLine(const Offset(3.2, 21.7), const Offset(24.8, 21.7), stroke);
    canvas.drawLine(
      const Offset(8.0, 25.2),
      const Offset(20.0, 25.2),
      stroke..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.accent != accent;
  }
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, required this.onToggleTheme});

  final ValueChanged<Brightness> onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colors.brand,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: BrandMark(size: 24, color: colors.onBrand),
        ),
        const SizedBox(width: 10),
        Text(
          '朝夕工时',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: colors.ink,
            letterSpacing: 0.4,
            height: 1.2,
          ),
        ),
        const Spacer(),
        IconButton(
          key: const Key('theme-toggle-button'),
          tooltip: isDark ? '切换到浅色模式' : '切换到深色模式',
          onPressed: () => onToggleTheme(brightness),
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 19,
          ),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface.withValues(alpha: 0.78),
            foregroundColor: colors.inkSoft,
            fixedSize: const Size(38, 38),
            minimumSize: const Size(38, 38),
            padding: EdgeInsets.zero,
            shape: CircleBorder(side: BorderSide(color: colors.line)),
          ),
        ),
      ],
    );
  }
}

/// 页面顶部柔和的晨光晕染，只做气氛点缀。
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({
    super.key,
    this.alignment = Alignment.topRight,
    this.color = const Color(0xFFEBC88E),
    this.opacity = 0.34,
    this.size = 320,
  });

  final Alignment alignment;
  final Color color;
  final double opacity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isRight = alignment == Alignment.topRight;
    final isLeft = alignment == Alignment.topLeft;
    return Positioned(
      top: -size * 0.36,
      right: isRight ? -size * 0.34 : null,
      left: isLeft ? -size * 0.34 : null,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 1],
            ),
          ),
        ),
      ),
    );
  }
}
