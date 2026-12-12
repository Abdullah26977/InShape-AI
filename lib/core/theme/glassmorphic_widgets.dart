import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'app_theme.dart';

/// Elevated Charcoal container with a subtle 1px translucent border and optional accent glow.
class AthleticCard extends StatelessWidget {
  const AthleticCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderColor = AppColors.borderTranslucent,
    this.glowColor,
    this.borderRadius = AppSpacing.radiusLg,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color? glowColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      gradient: AppColors.obsidianCardGradient,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: glowColor == null
          ? null
          : [
              BoxShadow(
                color: glowColor!.withValues(alpha: 0.14),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
    );

    final content = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (onTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: () {
          AppHaptics.light();
          onTap!();
        },
        child: content,
      ),
    );
  }
}

/// Frosted glassmorphism container for navigation bars and camera overlays.
class GlassmorphicContainer extends StatelessWidget {
  const GlassmorphicContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
    this.borderRadius = AppSpacing.radiusLg,
    this.sigma = 16,
    this.backgroundColor = AppColors.glassOverlay,
    this.borderColor = AppColors.borderTranslucent,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double sigma;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Animated glowing Cyber Cyan / Volt Lime orb used to summon the persistent AI Coach.
class NeonCoachOrbButton extends StatefulWidget {
  const NeonCoachOrbButton({
    super.key,
    required this.onPressed,
    this.size = 56,
  });

  final VoidCallback onPressed;
  final double size;

  @override
  State<NeonCoachOrbButton> createState() => _NeonCoachOrbButtonState();
}

class _NeonCoachOrbButtonState extends State<NeonCoachOrbButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glow = 10 + (_controller.value * 10);
        return GestureDetector(
          onTap: () {
            AppHaptics.medium();
            widget.onPressed();
          },
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.aiOrbGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyberCyan.withValues(alpha: 0.42),
                  blurRadius: glow,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: AppColors.voltLime.withValues(alpha: 0.28),
                  blurRadius: glow * 1.2,
                  spreadRadius: 0.5,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.obsidian,
                size: 26,
              ),
            ),
          ),
        );
      },
    );
  }
}
