import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Bold forged-shield emblem for InShape AI brand surfaces (Splash, Login, Headers).
class InShapeCrestLogo extends StatelessWidget {
  const InShapeCrestLogo({
    super.key,
    this.size = 48,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CrestLogoPainter(),
      ),
    );
  }
}

class _CrestLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Hexagonal tactical shield path
    final shield = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final r = w * 0.46;
      final px = cx + r * math.cos(angle);
      final py = cy + r * math.sin(angle);
      if (i == 0) {
        shield.moveTo(px, py);
      } else {
        shield.lineTo(px, py);
      }
    }
    shield.close();

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.forestGreen, AppColors.obsidian],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final borderPaint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.055);

    canvas.drawPath(shield, bgPaint);
    canvas.drawPath(shield, borderPaint);

    // Forged gold chevron + power core bar inside shield
    final chevron = Path()
      ..moveTo(cx - w * 0.22, cy + h * 0.14)
      ..lineTo(cx, cy - h * 0.22)
      ..lineTo(cx + w * 0.22, cy + h * 0.14)
      ..lineTo(cx + w * 0.11, cy + h * 0.14)
      ..lineTo(cx, cy - h * 0.04)
      ..lineTo(cx - w * 0.11, cy + h * 0.14)
      ..close();

    canvas.drawPath(chevron, Paint()..color = AppColors.gold);

    // Emerald tactical base bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + h * 0.22),
          width: w * 0.34,
          height: h * 0.075,
        ),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = AppColors.emerald,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom animated geometric Neural-Core AI icon replacing generic sparkle icons.
class AnimatedAICoreIcon extends StatefulWidget {
  const AnimatedAICoreIcon({
    super.key,
    this.size = 36,
    this.isThinking = false,
    this.showOuterRing = true,
  });

  final double size;
  final bool isThinking;
  final bool showOuterRing;

  @override
  State<AnimatedAICoreIcon> createState() => _AnimatedAICoreIconState();
}

class _AnimatedAICoreIconState extends State<AnimatedAICoreIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.isThinking ? 1600 : 4200),
  )..repeat();

  @override
  void didUpdateWidget(covariant AnimatedAICoreIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isThinking != widget.isThinking) {
      _controller.duration =
          Duration(milliseconds: widget.isThinking ? 1600 : 4200);
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _AICorePainter(
              progress: _controller.value,
              showOuterRing: widget.showOuterRing,
            ),
          );
        },
      ),
    );
  }
}

class _AICorePainter extends CustomPainter {
  const _AICorePainter({
    required this.progress,
    required this.showOuterRing,
  });

  final double progress;
  final bool showOuterRing;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final pulse = 0.5 + 0.5 * math.sin(progress * 2 * math.pi);

    // Outer hexagonal armor frame
    final hex = Path();
    final hexR = w * 0.45;
    for (var i = 0; i < 6; i++) {
      final a = (math.pi / 3) * i - math.pi / 6;
      final pt = Offset(
        center.dx + hexR * math.cos(a),
        center.dy + hexR * math.sin(a),
      );
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();

    canvas.drawPath(
      hex,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.forestGreen, AppColors.obsidian],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(
      hex,
      Paint()
        ..color = AppColors.emerald.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.045),
    );

    if (showOuterRing) {
      // Rotating dual radar arcs (gold + emerald)
      final arcPaintGold = Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, w * 0.055)
        ..strokeCap = StrokeCap.round;

      final startA = progress * 2 * math.pi;
      final arcRect = Rect.fromCircle(center: center, radius: w * 0.34);
      canvas.drawArc(arcRect, startA, math.pi * 0.62, false, arcPaintGold);
      canvas.drawArc(
        arcRect,
        startA + math.pi,
        math.pi * 0.45,
        false,
        Paint()
          ..color = AppColors.emerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, w * 0.045)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Neural node connectors + central forged diamond prism
    final nodeR = w * 0.21;
    final linePaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.55)
      ..strokeWidth = math.max(1.0, w * 0.03);
    final nodePaint = Paint()..color = AppColors.emerald;

    for (var i = 0; i < 4; i++) {
      final a = (math.pi / 2) * i + math.pi / 4;
      final node = Offset(
        center.dx + nodeR * math.cos(a),
        center.dy + nodeR * math.sin(a),
      );
      canvas.drawLine(center, node, linePaint);
      canvas.drawCircle(node, math.max(1.6, w * 0.045), nodePaint);
    }

    // Central pulsing gold neural diamond
    final coreSize = w * (0.14 + pulse * 0.03);
    final diamond = Path()
      ..moveTo(center.dx, center.dy - coreSize)
      ..lineTo(center.dx + coreSize * 0.85, center.dy)
      ..lineTo(center.dx, center.dy + coreSize)
      ..lineTo(center.dx - coreSize * 0.85, center.dy)
      ..close();

    canvas.drawPath(
      diamond,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.35 + pulse * 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(diamond, Paint()..color = AppColors.goldBright);
  }

  @override
  bool shouldRepaint(covariant _AICorePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.showOuterRing != showOuterRing;
  }
}
