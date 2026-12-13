import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../ai_coach/domain/workout_plan.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../data/exercise_media_repository.dart';
import 'active_workout_screen.dart';

class WorkoutsSplitScreen extends ConsumerStatefulWidget {
  const WorkoutsSplitScreen({super.key});

  @override
  ConsumerState<WorkoutsSplitScreen> createState() =>
      _WorkoutsSplitScreenState();
}

class _WorkoutsSplitScreenState extends ConsumerState<WorkoutsSplitScreen> {
  late int _selectedDayNumber = DateTime.now().weekday;
  String _selectedMuscleFilter = 'All';
  String _searchQuery = '';

  Future<void> _openCustomWorkoutBuilder() async {
    final allExercises = ref.read(exerciseMediaRepositoryProvider).getAll();
    final selectedIds = <String>{'squat', 'pushup', 'plank'};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Build Custom Workout',
                  style: AppTypography.displayTitle(fontSize: 20),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick the exercises you want to train right now.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 330),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: allExercises.length,
                    itemBuilder: (_, idx) {
                      final item = allExercises[idx];
                      final picked = selectedIds.contains(item.id);
                      return CheckboxListTile(
                        dense: true,
                        activeColor: AppColors.gold,
                        checkColor: AppColors.obsidian,
                        value: picked,
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.muscleGroup} • ${item.primaryMuscles.join(', ')}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        onChanged: (v) {
                          setModalState(() {
                            if (v == true) {
                              selectedIds.add(item.id);
                            } else {
                              selectedIds.remove(item.id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty
                      ? null
                      : () {
                          final chosen = allExercises
                              .where((e) => selectedIds.contains(e.id))
                              .map(
                                (e) => PlannedExercise(
                                  exerciseId: e.id,
                                  name: e.name,
                                  sets: 3,
                                  reps: e.id == 'plank' ? 45 : 12,
                                  restSeconds: 60,
                                  primaryMuscles: e.primaryMuscles,
                                  notes: e.proTip,
                                  supportsPoseTracking: e.supportsPoseTracking,
                                ),
                              )
                              .toList();
                          Navigator.of(ctx).pop();
                          unawaited(
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActiveWorkoutScreen(
                                  title: 'Custom Session',
                                  focus: '${chosen.length} Exercises',
                                  exercises: chosen,
                                ),
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Start Custom Workout (${selectedIds.length})'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coachState = ref.watch(coachControllerProvider);
    final plan = coachState.activePlan;
    final repo = ref.watch(exerciseMediaRepositoryProvider);
    final filteredExercises = repo.filter(
      muscleTag: _selectedMuscleFilter,
      query: _searchQuery,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workouts & Videos'),
        actions: [
          IconButton(
            tooltip: 'Build Custom Workout',
            onPressed: () => unawaited(_openCustomWorkoutBuilder()),
            icon: const Icon(Icons.playlist_add_rounded, color: AppColors.emerald),
          ),
          IconButton(
            tooltip: 'Open AI Camera Coach',
            onPressed: () => unawaited(context.push('/pose-trainer/squat')),
            icon: const Icon(Icons.videocam_rounded, color: AppColors.gold),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            110,
          ),
          children: [
            if (plan != null) ...[
              AthleticCard(
                gradient: AppColors.forestHeroGradient,
                borderColor: AppColors.forestGlow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            plan.title,
                            style: AppTypography.displayTitle(fontSize: 18),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => unawaited(_openCustomWorkoutBuilder()),
                          icon: const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 16,
                            color: AppColors.gold,
                          ),
                          label: const Text(
                            'Custom',
                            style: TextStyle(color: AppColors.gold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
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
                            selectedColor: AppColors.gold,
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
                      borderColor: AppColors.emerald.withValues(alpha: 0.4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.self_improvement_rounded,
                            color: AppColors.emerald,
                            size: 36,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${activeDay.dayName} • Rest & Recovery',
                                  style: AppTypography.displayTitle(fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Take a light walk, stretch tight muscles, and hit your water and protein goals today.',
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
                        subtitle:
                            '${activeDay.exercises.length} exercises • ~${activeDay.estimatedMinutes} min',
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
                                        ? AppColors.gold.withValues(alpha: 0.14)
                                        : AppColors.deepForest,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm,
                                    ),
                                  ),
                                  child: Icon(
                                    ex.supportsPoseTracking
                                        ? Icons.videocam_rounded
                                        : Icons.play_circle_fill_rounded,
                                    color: ex.supportsPoseTracking
                                        ? AppColors.gold
                                        : AppColors.emerald,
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
                                          color: AppColors.emerald,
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
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            AppHaptics.medium();
                            unawaited(
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ActiveWorkoutScreen(
                                    title:
                                        '${activeDay.dayName} • ${activeDay.focus}',
                                    focus: activeDay.focus,
                                    exercises: activeDay.exercises,
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text('Start ${activeDay.dayName} Workout'),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            const SectionHeader(
              title: 'Animated Exercise Library',
              subtitle: 'Tap any exercise for animated video & 3D muscle map',
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: const InputDecoration(
                hintText: 'Search exercise, muscle, or gear...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ExerciseMediaRepository.muscleFilterTags.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final tag = ExerciseMediaRepository.muscleFilterTags[idx];
                  final selected = tag == _selectedMuscleFilter;
                  return ChoiceChip(
                    label: Text(tag),
                    selected: selected,
                    selectedColor: AppColors.gold,
                    backgroundColor: AppColors.charcoalElevated,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.obsidian
                          : AppColors.textPrimary,
                    ),
                    onSelected: (_) {
                      AppHaptics.selection();
                      setState(() => _selectedMuscleFilter = tag);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (filteredExercises.isEmpty)
              const AthleticCard(
                child: Text(
                  'No matching exercises found. Try clearing your filter.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (final item in filteredExercises)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AthleticCard(
                    onTap: () => unawaited(context.push('/exercise/${item.id}')),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.deepForest,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusSm),
                            border: Border.all(
                              color: AppColors.forestGlow.withValues(alpha: 0.7),
                            ),
                          ),
                          child: const Icon(
                            Icons.play_circle_fill_rounded,
                            color: AppColors.gold,
                          ),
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
                                '${item.muscleGroup} • ${item.primaryMuscles.join(', ')}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${item.difficulty} • ${item.equipment}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: item.supportsPoseTracking
                                    ? AppColors.gold.withValues(alpha: 0.16)
                                    : AppColors.emerald.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.supportsPoseTracking ? 'AI CAM' : 'VIDEO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: item.supportsPoseTracking
                                      ? AppColors.gold
                                      : AppColors.emerald,
                                ),
                              ),
                            ),
                          ],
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
