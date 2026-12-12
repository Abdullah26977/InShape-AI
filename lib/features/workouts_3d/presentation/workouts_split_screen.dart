import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../data/exercise_media_repository.dart';

class WorkoutsSplitScreen extends ConsumerStatefulWidget {
  const WorkoutsSplitScreen({super.key});

  @override
  ConsumerState<WorkoutsSplitScreen> createState() =>
      _WorkoutsSplitScreenState();
}

class _WorkoutsSplitScreenState extends ConsumerState<WorkoutsSplitScreen> {
  late int _selectedDayNumber = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final coachState = ref.watch(coachControllerProvider);
    final plan = coachState.activePlan;
    final allExercises = ref.watch(exerciseMediaRepositoryProvider).getAll();

    return Scaffold(
      appBar: AppBar(
        title: const Text('3D Workouts & Split'),
        actions: [
          IconButton(
            tooltip: 'Open Live Pose Trainer',
            onPressed: () => unawaited(context.push('/pose-trainer/squat')),
            icon: const Icon(Icons.videocam_rounded, color: AppColors.voltLime),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            100,
          ),
          children: [
            if (plan != null) ...[
              AthleticCard(
                borderColor: AppColors.voltLime.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: AppTypography.displayTitle(fontSize: 18),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      plan.coachSummary,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: plan.days.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final day = plan.days[index];
                          final isSelected = day.dayNumber == _selectedDayNumber;
                          return ChoiceChip(
                            label: Text(
                              day.dayName.substring(0, 3).toUpperCase(),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.voltLime,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.obsidian
                                  : (day.isRestDay
                                      ? AppColors.textMuted
                                      : AppColors.textPrimary),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                            backgroundColor: AppColors.charcoalElevated,
                            onSelected: (_) {
                              AppHaptics.selection();
                              setState(() => _selectedDayNumber = day.dayNumber);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Builder(
                builder: (context) {
                  final activeDay = plan.dayForWeekday(_selectedDayNumber);
                  if (activeDay.isRestDay) {
                    return AthleticCard(
                      borderColor: AppColors.cyberCyan.withValues(alpha: 0.35),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.self_improvement_rounded,
                            color: AppColors.cyberCyan,
                            size: 36,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${activeDay.dayName} • ${activeDay.focus}',
                                  style: AppTypography.displayTitle(fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Focus on 8k-10k steps, hydration, and light thoracic/hip mobility today.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: '${activeDay.dayName} — ${activeDay.focus}',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final ex in activeDay.exercises)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: AthleticCard(
                            onTap: () => unawaited(
                              context.push('/exercise/${ex.exerciseId}'),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: ex.supportsPoseTracking
                                        ? AppColors.voltLime
                                            .withValues(alpha: 0.14)
                                        : AppColors.charcoalElevated,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm,
                                    ),
                                  ),
                                  child: Icon(
                                    ex.supportsPoseTracking
                                        ? Icons.accessibility_new_rounded
                                        : Icons.fitness_center_rounded,
                                    color: ex.supportsPoseTracking
                                        ? AppColors.voltLime
                                        : AppColors.cyberCyan,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.name,
                                        style: AppTypography.displayTitle(
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${ex.sets} sets × ${ex.reps} reps • ${ex.restSeconds}s rest',
                                        style: AppTypography.monoMetric(
                                          fontSize: 12,
                                          color: AppColors.cyberCyan,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ex.primaryMuscles.join(' · '),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (ex.supportsPoseTracking)
                                  IconButton(
                                    tooltip: 'Track with AI Camera',
                                    onPressed: () => unawaited(
                                      context.push(
                                        '/pose-trainer/${ex.exerciseId}',
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.videocam_rounded,
                                      color: AppColors.voltLime,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textMuted,
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            const SectionHeader(title: '3D Exercise Library'),
            const SizedBox(height: AppSpacing.xs),
            for (final item in allExercises)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AthleticCard(
                  onTap: () => unawaited(context.push('/exercise/${item.id}')),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.view_in_ar_rounded,
                        color: AppColors.cyberCyan,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: AppTypography.displayTitle(fontSize: 15),
                            ),
                            Text(
                              '${item.category} • ${item.primaryMuscles.join(', ')}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.supportsPoseTracking)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.voltLime.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'AI CAM',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.voltLime,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
