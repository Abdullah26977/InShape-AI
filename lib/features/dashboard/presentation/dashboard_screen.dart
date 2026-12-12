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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back, ${profile?.displayName ?? 'Athlete'}',
              style: AppTypography.displayTitle(fontSize: 20),
            ),
            Text(
              profile?.goal.label.toUpperCase() ?? 'INSHAPE TELEMETRY',
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 1.2,
                color: AppColors.cyberCyan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Progress Telemetry',
            onPressed: () => unawaited(context.push('/telemetry')),
            icon: const Icon(Icons.show_chart_rounded, color: AppColors.cyberCyan),
          ),
          IconButton(
            tooltip: 'Reminders & Settings',
            onPressed: () => context.go('/reminders'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.voltLime,
          onRefresh: () =>
              ref.read(dashboardControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              104,
            ),
            children: [
              // Streak & Live Metrics Row
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  MetricPill(
                    label: 'STREAK',
                    value: '${dashState.currentStreakDays}d',
                    icon: Icons.local_fire_department_rounded,
                    accentColor: AppColors.voltLime,
                  ),
                  MetricPill(
                    label: 'FORM SCORE',
                    value: dashState.sessions.isEmpty
                        ? '--'
                        : '${dashState.averageFormAccuracy.round()}%',
                    icon: Icons.verified_rounded,
                    accentColor: AppColors.cyberCyan,
                  ),
                  MetricPill(
                    label: 'REPS TODAY',
                    value: '${dashState.todayReps}',
                    icon: Icons.fitness_center_rounded,
                    accentColor: AppColors.emerald,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Daily Calorie & Macro Hub
              AthleticCard(
                borderColor: AppColors.voltLime.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Energy & Macros',
                          style: AppTypography.displayTitle(fontSize: 17),
                        ),
                        TextButton(
                          onPressed: () => context.go('/nutrition'),
                          child: const Text(
                            'Scan Meal',
                            style: TextStyle(
                              color: AppColors.voltLime,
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
                                color: AppColors.cyberCyan,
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
                          'Consumed: ${dashState.todayCalories} / $dailyCaloriesGoal kcal',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'BMR ${profile?.bmr.round() ?? 1700}',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.cyberCyan,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Hydration Tracker
              AthleticCard(
                borderColor: AppColors.cyberCyan.withValues(alpha: 0.3),
                child: Row(
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      color: AppColors.cyberCyan,
                      size: 32,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hydration',
                            style: AppTypography.displayTitle(fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${dashState.todayWaterMl} / $waterGoal ml',
                            style: AppTypography.monoMetric(
                              fontSize: 14,
                              color: AppColors.cyberCyan,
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
              ),
              const SizedBox(height: AppSpacing.md),

              // Today's Workout Split
              SectionHeader(
                title: 'Today\'s Training Split',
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
                        color: AppColors.cyberCyan,
                        size: 30,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todayPlanDay?.focus ?? 'Active Recovery Day',
                              style: AppTypography.displayTitle(fontSize: 15),
                            ),
                            const Text(
                              'Stay hydrated and hit your protein target, or launch a quick Pose Trainer set.',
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
                  borderColor: AppColors.voltLime.withValues(alpha: 0.35),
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
                              color: AppColors.voltLime,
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
                                : Icons.view_in_ar_rounded,
                            color: ex.supportsPoseTracking
                                ? AppColors.voltLime
                                : AppColors.cyberCyan,
                            size: 20,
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
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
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
                          icon: const Icon(Icons.videocam_rounded),
                          label: const Text('Launch AI Pose Trainer'),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: AppSpacing.md),
              AthleticCard(
                onTap: () => unawaited(context.push('/telemetry')),
                child: Row(
                  children: [
                    const Icon(
                      Icons.analytics_outlined,
                      color: AppColors.cyberCyan,
                      size: 28,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Progress Telemetry (7D / 30D / 90D)',
                            style: AppTypography.displayTitle(fontSize: 15),
                          ),
                          const Text(
                            'Inspect weight curves, form accuracy, and calorie adherence',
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
