import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/ai_brand_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../workouts_3d/presentation/active_workout_screen.dart';
import 'calorie_ring_painter.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coachState = ref.watch(coachControllerProvider);
    final dashState = ref.watch(dashboardControllerProvider);
    final profile = coachState.profile;
    final plan = coachState.activePlan;

    final dailyCaloriesGoal = profile?.dailyCalories ?? 2200;
    final proteinGoal = profile?.proteinGrams ?? 155;
    final carbsGoal = profile?.carbsGrams ?? 230;
    final fatsGoal = profile?.fatsGrams ?? 70;
    final waterGoal = profile?.waterGoalMl ?? 2600;

    final todayPlanDay = plan?.dayForWeekday(DateTime.now().weekday);
    final readiness = dashState.readinessScore(
      waterGoalMl: waterGoal,
      proteinGoalGrams: proteinGoal,
    );
    final waterProgress =
        (dashState.todayWaterMl / (waterGoal <= 0 ? 2500 : waterGoal))
            .clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const InShapeCrestLogo(size: 34),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${profile?.displayName ?? 'Athlete'}',
                    style: AppTypography.displayTitle(fontSize: 19),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    profile?.goal.label.toUpperCase() ?? 'DAILY TRAINING HUB',
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.1,
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Gym Tools & Calculators',
            onPressed: () => unawaited(context.push('/tools')),
            icon: const Icon(Icons.build_circle_outlined, color: AppColors.gold),
          ),
          IconButton(
            tooltip: 'Progress & Stats',
            onPressed: () => context.go('/progress'),
            icon: const Icon(Icons.bar_chart_rounded, color: AppColors.emerald),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () =>
              ref.read(dashboardControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              112,
            ),
            children: [
              // Readiness + Weekly Momentum Hero Card
              AthleticCard(
                gradient: AppColors.forestHeroGradient,
                borderColor: AppColors.forestGlow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'DAILY READINESS',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                                color: AppColors.emerald,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$readiness',
                                  style: AppTypography.monoMetric(
                                    fontSize: 32,
                                    color: AppColors.gold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  '/ 100',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            MetricPill(
                              label: 'STREAK',
                              value: '${dashState.currentStreakDays}d',
                              icon: Icons.local_fire_department_rounded,
                              accentColor: AppColors.gold,
                            ),
                            const SizedBox(width: 8),
                            MetricPill(
                              label: 'FORM',
                              value: dashState.sessions.isEmpty
                                  ? '--'
                                  : '${dashState.averageFormAccuracy.round()}%',
                              icon: Icons.verified_rounded,
                              accentColor: AppColors.emerald,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // 7-day check-in strip
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 7; i++)
                          _WeekDayDot(
                            label: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                            active: dashState.isWeekdayActive(i),
                            isToday: DateTime.now().weekday - 1 == i,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Quick-Launch Action Strip
              Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.play_circle_fill_rounded,
                      label: 'Start Workout',
                      accent: AppColors.gold,
                      onTap: () {
                        if (todayPlanDay != null && !todayPlanDay.isRestDay) {
                          unawaited(
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActiveWorkoutScreen(
                                  title:
                                      '${todayPlanDay.dayName} • ${todayPlanDay.focus}',
                                  focus: todayPlanDay.focus,
                                  exercises: todayPlanDay.exercises,
                                ),
                              ),
                            ),
                          );
                        } else {
                          context.go('/workouts');
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.videocam_rounded,
                      label: 'AI Camera',
                      accent: AppColors.emerald,
                      onTap: () => unawaited(context.push('/pose-trainer/squat')),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.camera_alt_rounded,
                      label: 'Scan Food',
                      accent: AppColors.goldBright,
                      onTap: () => unawaited(context.push('/food-scanner')),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.timer_rounded,
                      label: 'Gym Tools',
                      accent: AppColors.emeraldSoft,
                      onTap: () => unawaited(context.push('/tools')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Daily Calories & Macros Card
              AthleticCard(
                borderColor: AppColors.gold.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Food & Macros',
                          style: AppTypography.displayTitle(fontSize: 17),
                        ),
                        TextButton(
                          onPressed: () => context.go('/nutrition'),
                          child: const Text(
                            'Open Diet',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        CalorieProgressRing(
                          consumedCalories: dashState.todayCalories,
                          goalCalories: dailyCaloriesGoal,
                          size: 136,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            children: [
                              MacroBar(
                                label: 'Protein',
                                consumed: dashState.todayProtein,
                                target: proteinGoal,
                                color: AppColors.emerald,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              MacroBar(
                                label: 'Carbs',
                                consumed: dashState.todayCarbs,
                                target: carbsGoal,
                                color: AppColors.gold,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              MacroBar(
                                label: 'Fats',
                                consumed: dashState.todayFats,
                                target: fatsGoal,
                                color: AppColors.amber,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Eaten: ${dashState.todayCalories} / $dailyCaloriesGoal kcal',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Base Burn ${profile?.bmr.round() ?? 1700}',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Water + Daily Routine Checklist
              AthleticCard(
                borderColor: AppColors.forestGlow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.water_drop_rounded,
                          color: AppColors.emerald,
                          size: 28,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Daily Water Goal',
                                style: AppTypography.displayTitle(fontSize: 15),
                              ),
                              Text(
                                '${dashState.todayWaterMl} / $waterGoal ml',
                                style: AppTypography.monoMetric(
                                  fontSize: 14,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            AppHaptics.light();
                            unawaited(
                              ref
                                  .read(dashboardControllerProvider.notifier)
                                  .addWater(250),
                            );
                          },
                          child: const Text('+250 ml'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: waterProgress,
                        minHeight: 7,
                        backgroundColor: AppColors.charcoalElevated,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Daily Discipline Checklist',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _HabitToggleChip(
                          label: 'Creatine / Vitamins',
                          done: dashState.todayHabits.creatineDone,
                          onTap: () => ref
                              .read(dashboardControllerProvider.notifier)
                              .toggleHabit('creatine'),
                        ),
                        _HabitToggleChip(
                          label: '8,000+ Steps',
                          done: dashState.todayHabits.stepsDone,
                          onTap: () => ref
                              .read(dashboardControllerProvider.notifier)
                              .toggleHabit('steps'),
                        ),
                        _HabitToggleChip(
                          label: '7+ Hrs Sleep',
                          done: dashState.todayHabits.sleepDone,
                          onTap: () => ref
                              .read(dashboardControllerProvider.notifier)
                              .toggleHabit('sleep'),
                        ),
                        _HabitToggleChip(
                          label: 'Stretch 10m',
                          done: dashState.todayHabits.mobilityDone,
                          onTap: () => ref
                              .read(dashboardControllerProvider.notifier)
                              .toggleHabit('mobility'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Today's Training Plan
              SectionHeader(
                title: 'Today\'s Workout',
                actionLabel: 'Full Week',
                onAction: () => context.go('/workouts'),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (todayPlanDay == null || todayPlanDay.isRestDay)
                AthleticCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.spa_rounded,
                        color: AppColors.emerald,
                        size: 30,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todayPlanDay?.focus ?? 'Rest & Recovery Day',
                              style: AppTypography.displayTitle(fontSize: 15),
                            ),
                            const Text(
                              'Focus on water, protein, and light stretching, or jump into a quick workout.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                AthleticCard(
                  borderColor: AppColors.gold.withValues(alpha: 0.4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${todayPlanDay.dayName} • ${todayPlanDay.focus}',
                              style: AppTypography.displayTitle(fontSize: 16),
                            ),
                          ),
                          Text(
                            '~${todayPlanDay.estimatedMinutes} min',
                            style: AppTypography.monoMetric(
                              fontSize: 12,
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final ex in todayPlanDay.exercises)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onTap: () => unawaited(
                            context.push('/exercise/${ex.exerciseId}'),
                          ),
                          leading: Icon(
                            ex.supportsPoseTracking
                                ? Icons.videocam_rounded
                                : Icons.play_circle_fill_rounded,
                            color: ex.supportsPoseTracking
                                ? AppColors.gold
                                : AppColors.emerald,
                            size: 22,
                          ),
                          title: Text(
                            ex.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${ex.sets} sets × ${ex.reps} reps',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                AppHaptics.medium();
                                unawaited(
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ActiveWorkoutScreen(
                                        title:
                                            '${todayPlanDay.dayName} • ${todayPlanDay.focus}',
                                        focus: todayPlanDay.focus,
                                        exercises: todayPlanDay.exercises,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Start Workout'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                final firstTracked =
                                    todayPlanDay.exercises.firstWhere(
                                  (e) => e.supportsPoseTracking,
                                  orElse: () => todayPlanDay.exercises.first,
                                );
                                unawaited(
                                  context.push(
                                    '/pose-trainer/${firstTracked.supportsPoseTracking ? firstTracked.exerciseId : 'squat'}',
                                  ),
                                );
                              },
                              icon: const Icon(Icons.videocam_rounded, size: 18),
                              label: const Text('AI Cam'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: AppSpacing.md),
              AthleticCard(
                onTap: () => context.go('/progress'),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.gold,
                      size: 28,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Progress, Badges & Body Stats',
                            style: AppTypography.displayTitle(fontSize: 15),
                          ),
                          const Text(
                            'View weight charts, form accuracy, and earned trophies',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekDayDot extends StatelessWidget {
  const _WeekDayDot({
    required this.label,
    required this.active,
    required this.isToday,
  });

  final String label;
  final bool active;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? AppColors.gold
                : (isToday ? AppColors.forestGreen : AppColors.charcoalElevated),
            border: Border.all(
              color: isToday
                  ? AppColors.emerald
                  : (active ? AppColors.goldBright : AppColors.borderTranslucent),
              width: isToday ? 1.8 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: active
              ? const Icon(Icons.check_rounded, size: 17, color: AppColors.obsidian)
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color:
                        isToday ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
        ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AthleticCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      borderRadius: AppSpacing.radiusMd,
      borderColor: accent.withValues(alpha: 0.35),
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitToggleChip extends StatelessWidget {
  const _HabitToggleChip({
    required this.label,
    required this.done,
    required this.onTap,
  });

  final String label;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: done,
      selectedColor: AppColors.emerald,
      checkmarkColor: AppColors.obsidian,
      backgroundColor: AppColors.charcoalElevated,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: done ? AppColors.obsidian : AppColors.textSecondary,
      ),
      onSelected: (_) {
        AppHaptics.selection();
        onTap();
      },
    );
  }
}
