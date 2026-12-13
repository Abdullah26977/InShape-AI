import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../ai_coach/domain/workout_plan.dart';
import '../data/exercise_media_repository.dart';
import 'active_workout_screen.dart';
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
                      label: 'Animated Video',
                      icon: Icons.play_circle_fill_rounded,
                      selected: !_showAnatomyMode,
                      onTap: () {
                        AppHaptics.selection();
                        setState(() => _showAnatomyMode = false);
                      },
                    ),
                  ),
                  Expanded(
                    child: _ModeToggleButton(
                      label: '3D Muscle View',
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
              gradient: AppColors.forestHeroGradient,
              borderColor: AppColors.forestGlow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${exercise.muscleGroup.toUpperCase()} • ${exercise.difficulty.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.1,
                          color: AppColors.emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Tempo ${exercise.tempoLabel}',
                        style: AppTypography.monoMetric(
                          fontSize: 12,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gear: ${exercise.equipment}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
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
                          backgroundColor: AppColors.gold,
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
              title: 'How to Set Up',
              accent: AppColors.emerald,
              icon: Icons.tune_rounded,
              items: exercise.setupCues,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ChecklistSection(
              title: 'Step-by-Step Form',
              accent: AppColors.gold,
              icon: Icons.check_circle_outline_rounded,
              items: exercise.executionCues,
            ),
            const SizedBox(height: AppSpacing.sm),
            _ChecklistSection(
              title: 'Mistakes to Avoid',
              accent: AppColors.coralRed,
              icon: Icons.warning_amber_rounded,
              items: exercise.commonMistakes,
            ),
            const SizedBox(height: AppSpacing.sm),
            AthleticCard(
              borderColor: AppColors.emerald.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.air_rounded,
                        size: 18,
                        color: AppColors.emerald,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Breathing & Pro Tip',
                        style: AppTypography.displayTitle(
                          fontSize: 15,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    exercise.breathingCue,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tip: ${exercise.proTip}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      AppHaptics.light();
                      unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ActiveWorkoutScreen(
                              title: exercise.name,
                              focus: exercise.muscleGroup,
                              exercises: [
                                PlannedExercise(
                                  exerciseId: exercise.id,
                                  name: exercise.name,
                                  sets: 3,
                                  reps: 12,
                                  restSeconds: 60,
                                  primaryMuscles: exercise.primaryMuscles,
                                  notes: exercise.proTip,
                                  supportsPoseTracking:
                                      exercise.supportsPoseTracking,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Log Sets'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      AppHaptics.medium();
                      final targetId =
                          exercise.supportsPoseTracking ? exercise.id : 'squat';
                      unawaited(context.push('/pose-trainer/$targetId'));
                    },
                    icon: const Icon(Icons.videocam_rounded),
                    label: Text(
                      exercise.supportsPoseTracking
                          ? 'Start Camera Coach'
                          : 'Open Camera Coach',
                    ),
                  ),
                ),
              ],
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
          color: selected ? AppColors.gold : Colors.transparent,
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
      borderColor: accent.withValues(alpha: 0.35),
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
