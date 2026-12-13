import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'ai_brand_icons.dart';
import 'app_theme.dart';

/// Matte dark forest-slate card with subtle hairline border and optional glow.
class AthleticCard extends StatelessWidget {
  const AthleticCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderColor = AppColors.borderTranslucent,
    this.glowColor,
    this.gradient = AppColors.obsidianCardGradient,
    this.borderRadius = AppSpacing.radiusLg,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color? glowColor;
  final Gradient gradient;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: glowColor == null
          ? null
          : [
              BoxShadow(
                color: glowColor!.withValues(alpha: 0.16),
                blurRadius: 18,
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

/// Custom animated Tactical AI Core button to summon the persistent AI Coach.
class NeonCoachOrbButton extends StatefulWidget {
  const NeonCoachOrbButton({
    super.key,
    required this.onPressed,
    this.size = 58,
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
        final glow = 8 + (_controller.value * 10);
        return GestureDetector(
          onTap: () {
            AppHaptics.medium();
            widget.onPressed();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.forestGreen, AppColors.obsidian],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.78),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emerald.withValues(alpha: 0.25),
                  blurRadius: glow,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.28),
                  blurRadius: glow * 1.1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedAICoreIcon(size: widget.size * 0.58),
                const SizedBox(width: 6),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI COACH',
                      style: AppTypography.displayTitle(
                        fontSize: 11,
                        color: AppColors.gold,
                      ),
                    ),
                    const Text(
                      'Ask now',
                      style: TextStyle(
                        fontSize: 9,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        );
      },
    );
  }
}
