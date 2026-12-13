import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/exercise_catalog_item.dart';

/// 60 FPS interactive biomechanical motion fallback & preview widget
/// rendered in Carbon Black, Dark Forest Green, and Championship Gold.
class InteractiveExerciseAnimator extends StatefulWidget {
  const InteractiveExerciseAnimator({
    super.key,
    required this.exercise,
  });

  final ExerciseCatalogItem exercise;

  @override
  State<InteractiveExerciseAnimator> createState() =>
      _InteractiveExerciseAnimatorState();
}

class _InteractiveExerciseAnimatorState
    extends State<InteractiveExerciseAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  )..repeat();

  bool _paused = false;
  double _speed = 1.0;

  void _togglePlay() {
    AppHaptics.selection();
    setState(() {
      _paused = !_paused;
      if (_paused) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    });
  }

  void _cycleSpeed() {
    AppHaptics.selection();
    setState(() {
      _speed = _speed == 1.0 ? 0.5 : (_speed == 0.5 ? 1.5 : 1.0);
      _controller.duration =
          Duration(milliseconds: (3400 / _speed).round());
      if (!_paused) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.forestHeroGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.borderTranslucent),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ExerciseMotionPainter(
                    exerciseId: widget.exercise.id,
                    progress: _controller.value,
                  ),
                );
              },
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.forestGlow),
                ),
                child: Text(
                  widget.exercise.primaryMuscles.join(' · '),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gold,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Row(
                children: [
                  _MiniControlPill(
                    label: '${_speed}x',
                    onTap: _cycleSpeed,
                  ),
                  const SizedBox(width: 6),
                  _MiniControlPill(
                    icon: _paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    onTap: _togglePlay,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniControlPill extends StatelessWidget {
  const _MiniControlPill({
    this.label,
    this.icon,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.65)),
        ),
        child: icon != null
            ? Icon(icon, size: 16, color: AppColors.gold)
            : Text(
                label ?? '',
                style: AppTypography.monoMetric(
                  fontSize: 11,
                  color: AppColors.gold,
                ),
              ),
      ),
    );
  }
}

class _ExerciseMotionPainter extends CustomPainter {
  const _ExerciseMotionPainter({
    required this.exerciseId,
    required this.progress,
  });

  final String exerciseId;
  final double progress;

  double _wave(double p) {
    if (p < 0.42) {
      final t = p / 0.42;
      return t * t * (3 - 2 * t);
    }
    if (p < 0.56) return 1.0;
    if (p < 0.88) {
      final t = (p - 0.56) / 0.32;
      return 1.0 - (t * t * (3 - 2 * t));
    }
    return 0.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final d = _wave(progress);

    // Floor grid
    final floorY = h * 0.78;
    final gridPaint = Paint()
      ..color = AppColors.forestGreen.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, floorY), Offset(w, floorY), gridPaint);
    for (var i = -4; i <= 4; i++) {
      canvas.drawLine(
        Offset(w / 2 + i * 24, floorY),
        Offset(w / 2 + i * 68, h),
        gridPaint,
      );
    }

    // Coordinates normalized to size
    Offset pt(double nx, double ny) => Offset(w * nx, h * ny);
    Offset lerpPt(Offset a, Offset b, double t) =>
        Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);

    void drawLimb(Offset a, Offset b, double width, {bool active = false}) {
      if (active) {
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = AppColors.gold.withValues(alpha: 0.32)
            ..strokeWidth = width + 8
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = active ? AppColors.gold : const Color(0xFF33473E)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void drawHead(Offset c) {
      canvas.drawCircle(c, 11, Paint()..color = const Color(0xFF33473E));
      canvas.drawCircle(
        c,
        11,
        Paint()
          ..color = AppColors.emerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    switch (exerciseId) {
      case 'pushup':
      case 'plank':
        final ank = pt(0.28, 0.75);
        final hand = pt(0.72, 0.75);
        final dip = exerciseId == 'plank' ? 0.0 : d * 0.14;
        final hip = pt(0.46, 0.56 + dip * 0.65);
        final sh = pt(0.67, 0.44 + dip);
        final elb = exerciseId == 'plank'
            ? pt(0.67, 0.74)
            : lerpPt(pt(0.70, 0.60), pt(0.75, 0.64), d);
        drawLimb(ank, hip, 11);
        drawLimb(hip, sh, 14, active: true);
        drawLimb(sh, elb, 9, active: exerciseId == 'pushup');
        drawLimb(elb, hand, 8);
        drawHead(sh + const Offset(16, -8));
        break;
      case 'bicep_curl':
        final ank = pt(0.48, 0.78);
        final hip = pt(0.48, 0.52);
        final sh = pt(0.48, 0.30);
        final elb = pt(0.49, 0.44);
        final ang = math.pi * 0.45 - d * math.pi * 0.78;
        final hand = elb + Offset(math.cos(ang) * 44, math.sin(ang) * 44);
        drawLimb(ank, hip, 12);
        drawLimb(hip, sh, 15);
        drawLimb(sh, elb, 10, active: true);
        drawLimb(elb, hand, 8, active: true);
        drawHead(sh + const Offset(2, -18));
        break;
      case 'shoulder_press':
        final ank = pt(0.50, 0.78);
        final hip = pt(0.50, 0.52);
        final sh = pt(0.50, 0.32);
        final hand = lerpPt(pt(0.62, 0.30), pt(0.58, 0.16), d);
        final elb = lerpPt(pt(0.66, 0.39), pt(0.60, 0.24), d);
        drawLimb(ank, hip, 12);
        drawLimb(hip, sh, 16);
        drawLimb(sh, elb, 10, active: true);
        drawLimb(elb, hand, 8, active: true);
        drawHead(sh + const Offset(0, -19));
        break;
      default: // squat, lunge, deadlift, etc.
        final ank = pt(0.50, 0.78);
        final knee = lerpPt(pt(0.51, 0.62), pt(0.57, 0.63), d);
        final hip = lerpPt(pt(0.49, 0.48), pt(0.41, 0.62), d);
        final sh = lerpPt(pt(0.50, 0.29), pt(0.51, 0.45), d);
        drawLimb(knee, ank, 11);
        drawLimb(hip, knee, 14, active: true);
        drawLimb(sh, hip, 15, active: exerciseId == 'deadlift');
        drawLimb(sh, sh + Offset(20, 26 + d * 10), 8);
        drawHead(sh + const Offset(4, -18));
        break;
    }

    // Bottom progress bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.91, w * 0.84, 4),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.charcoalElevated,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.91, w * 0.84 * progress.clamp(0.03, 1.0), 4),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _ExerciseMotionPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.exerciseId != exerciseId;
  }
}
