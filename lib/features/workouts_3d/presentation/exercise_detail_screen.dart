import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../data/exercise_media_repository.dart';
import 'anatomy_3d_viewer.dart';
import 'motion_video_player.dart';

class ExerciseDetailScreen extends ConsumerStatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.exerciseId,
  });

  final String exerciseId;

  @override
  ConsumerState<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  bool _showAnatomyMode = false;

  @override
  Widget build(BuildContext context) {
    final exercise =
        ref.watch(exerciseMediaRepositoryProvider).getById(widget.exerciseId);

    return Scaffold(
      appBar: AppBar(
        title: Text(exercise.name),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.charcoalElevated,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.borderTranslucent),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeToggleButton(
                      label: '3D Motion Loop',
                      icon: Icons.play_arrow_rounded,
                      selected: !_showAnatomyMode,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() => _showAnatomyMode = false);
                      },
                    ),
                  ),
                  Expanded(
                    child: _ModeToggleButton(
                      label: '3D Anatomy (.glb)',
                      icon: Icons.view_in_ar_rounded,
                      selected: _showAnatomyMode,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() => _showAnatomyMode = true);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 270,
              child: _showAnatomyMode
                  ? Anatomy3DViewer(exercise: exercise)
                  : MotionVideoPlayer(exercise: exercise),
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        exercise.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.2,
                          color: AppColors.cyberCyan,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Tempo ${exercise.tempoLabel}',
                        style: AppTypography.monoMetric(
                          fontSize: 12,
                          color: AppColors.voltLime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final m in exercise.primaryMuscles)
                        Chip(
                          label: Text(
                            m,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.obsidian,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          backgroundColor: AppColors.voltLime,
                          side: BorderSide.none,
                        ),
                      for (final m in exercise.secondaryMuscles)
                        Chip(
                          label: Text(
                            m,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          backgroundColor: AppColors.charcoalElevated,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ChecklistSection(
              title: 'Setup',
              accent: AppColors.cyberCyan,
              icon: Icons.tune_rounded,
              items: exercise.setupCues,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ChecklistSection(
              title: 'Execution',
              accent: AppColors.voltLime,
              icon: Icons.check_circle_outline_rounded,
              items: exercise.executionCues,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ChecklistSection(
              title: 'Common Mistakes to Avoid',
              accent: AppColors.coralRed,
              icon: Icons.warning_amber_rounded,
              items: exercise.commonMistakes,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (exercise.supportsPoseTracking)
              ElevatedButton.icon(
                onPressed: () {
                  AppHaptics.medium();
                  unawaited(context.push('/pose-trainer/${exercise.id}'));
                },
                icon: const Icon(Icons.videocam_rounded),
                label: const Text('Start AI Camera Tracking'),
              )
            else
              OutlinedButton.icon(
                onPressed: () {
                  AppHaptics.light();
                  unawaited(context.push('/pose-trainer/squat'));
                },
                icon: const Icon(Icons.videocam_outlined),
                label: const Text('Open Pose Trainer (Supported Lifts)'),
              ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _ModeToggleButton extends StatelessWidget {
  const _ModeToggleButton({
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.voltLime : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.obsidian : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.obsidian : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistSection extends StatelessWidget {
  const _ChecklistSection({
    required this.title,
    required this.accent,
    required this.icon,
    required this.items,
  });

  final String title;
  final Color accent;
  final IconData icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return AthleticCard(
      borderColor: accent.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: AppSpacing.xs),
              Text(
                title,
                style: AppTypography.displayTitle(fontSize: 15, color: accent),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      items[i],
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
