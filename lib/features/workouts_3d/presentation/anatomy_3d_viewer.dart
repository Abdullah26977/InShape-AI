import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/exercise_catalog_item.dart';

/// Interactive 360-degree `.glb` 3D muscle viewer powered by `model_viewer_plus`,
/// loading bundled dark-green & gold anatomical models offline.
class Anatomy3DViewer extends StatelessWidget {
  const Anatomy3DViewer({
    super.key,
    required this.exercise,
  });

  final ExerciseCatalogItem exercise;

  bool get _supportsEmbeddedModelViewer {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsEmbeddedModelViewer) {
      return _AnatomyFallbackCard(exercise: exercise);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ModelViewer(
            src: exercise.modelGlbSource,
            alt: '${exercise.name} 3D muscle model',
            cameraControls: true,
            autoRotate: true,
            autoPlay: true,
            autoRotateDelay: 900,
            backgroundColor: AppColors.obsidian,
            loading: Loading.eager,
          ),
          Positioned(
            left: AppSpacing.sm,
            top: AppSpacing.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: AppColors.borderGold),
              ),
              child: Text(
                'Gold = Primary Muscles',
                style: AppTypography.monoMetric(
                  fontSize: 10,
                  color: AppColors.gold,
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.sm,
            bottom: AppSpacing.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: AppColors.borderTranslucent),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.threesixty_rounded,
                    size: 15,
                    color: AppColors.emerald,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Drag to rotate • Pinch to zoom',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnatomyFallbackCard extends StatelessWidget {
  const _AnatomyFallbackCard({required this.exercise});
  final ExerciseCatalogItem exercise;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.forestHeroGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.forestGlow),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.accessibility_new_rounded,
            size: 46,
            color: AppColors.gold,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '3D Muscle Focus Map',
            style: AppTypography.displayTitle(fontSize: 16),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Main Muscles: ${exercise.primaryMuscles.join(', ')}\nSupport Muscles: ${exercise.secondaryMuscles.join(', ')}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
