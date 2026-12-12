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
import '../../dashboard/presentation/calorie_ring_painter.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import 'manual_log_sheet.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashState = ref.watch(dashboardControllerProvider);
    final profile = ref.watch(coachControllerProvider).profile;

    final goalCal = profile?.dailyCalories ?? 2200;
    final goalP = profile?.proteinGrams ?? 155;
    final goalC = profile?.carbsGrams ?? 230;
    final goalF = profile?.fatsGrams ?? 70;
    final goalWater = profile?.waterGoalMl ?? 2600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrition & Meal Vision'),
        actions: [
          IconButton(
            tooltip: 'Quick Manual Log',
            onPressed: () => unawaited(showManualMealLogSheet(context)),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            104,
          ),
          children: [
            AthleticCard(
              borderColor: AppColors.voltLime.withValues(alpha: 0.35),
              child: Column(
                children: [
                  Row(
                    children: [
                      CalorieProgressRing(
                        consumedCalories: dashState.todayCalories,
                        goalCalories: goalCal,
                        size: 132,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          children: [
                            MacroBar(
                              label: 'Protein',
                              consumed: dashState.todayProtein,
                              target: goalP,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            MacroBar(
                              label: 'Carbs',
                              consumed: dashState.todayCarbs,
                              target: goalC,
                              color: AppColors.cyberCyan,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            MacroBar(
                              label: 'Fats',
                              consumed: dashState.todayFats,
                              target: goalF,
                              color: AppColors.amber,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              unawaited(showManualMealLogSheet(context)),
                          icon: const Icon(Icons.edit_note_rounded),
                          label: const Text('Manual Log'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            AppHaptics.medium();
                            unawaited(context.push('/food-scanner'));
                          },
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('AI Food Scanner'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              borderColor: AppColors.cyberCyan.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_drink_rounded,
                    color: AppColors.cyberCyan,
                    size: 28,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Water: ${dashState.todayWaterMl} / $goalWater ml',
                      style: AppTypography.monoMetric(
                        fontSize: 15,
                        color: AppColors.cyberCyan,
                      ),
                    ),
                  ),
                  TextButton(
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
                  TextButton(
                    onPressed: () {
                      AppHaptics.light();
                      unawaited(
                        ref
                            .read(dashboardControllerProvider.notifier)
                            .addWater(500),
                      );
                    },
                    child: const Text('+500 ml'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionHeader(
              title: 'Today\'s Meals (${dashState.todayMeals.length})',
            ),
            const SizedBox(height: AppSpacing.xs),
            if (dashState.todayMeals.isEmpty)
              const AthleticCard(
                child: Text(
                  'No meals logged today yet. Snap your meal with AI Food Vision or add a quick manual entry.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (final meal in dashState.todayMeals)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AthleticCard(
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.voltLime.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusSm),
                          ),
                          child: Center(
                            child: Text(
                              '${meal.healthScore}',
                              style: AppTypography.monoMetric(
                                fontSize: 14,
                                color: AppColors.voltLime,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${meal.mealName} (${meal.mealType.label})',
                                style: AppTypography.displayTitle(fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${meal.calories} kcal • P ${meal.proteinGrams.round()}g · C ${meal.carbsGrams.round()}g · F ${meal.fatsGrams.round()}g',
                                style: AppTypography.monoMetric(
                                  fontSize: 11,
                                  color: AppColors.cyberCyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove entry',
                          onPressed: () => ref
                              .read(dashboardControllerProvider.notifier)
                              .deleteMeal(meal.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.textMuted,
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
