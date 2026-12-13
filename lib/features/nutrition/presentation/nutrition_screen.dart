import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../ai_coach/presentation/ai_coach_drawer.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../dashboard/presentation/calorie_ring_painter.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/meal_models.dart';
import 'manual_log_sheet.dart';

class _QuickMealPreset {
  const _QuickMealPreset({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.score,
    required this.type,
  });

  final String name;
  final int calories;
  final double protein;
  final double carbs;
  final double fats;
  final int score;
  final MealType type;
}

const List<_QuickMealPreset> _quickMealPresets = [
  _QuickMealPreset(
    name: 'Grilled Chicken & Rice',
    calories: 560,
    protein: 48,
    carbs: 60,
    fats: 12,
    score: 92,
    type: MealType.lunch,
  ),
  _QuickMealPreset(
    name: 'Steak & 3 Eggs Plate',
    calories: 620,
    protein: 52,
    carbs: 6,
    fats: 42,
    score: 88,
    type: MealType.dinner,
  ),
  _QuickMealPreset(
    name: 'Whey Oats & Banana',
    calories: 440,
    protein: 34,
    carbs: 58,
    fats: 7,
    score: 90,
    type: MealType.breakfast,
  ),
  _QuickMealPreset(
    name: 'Salmon & Sweet Potato',
    calories: 590,
    protein: 42,
    carbs: 48,
    fats: 24,
    score: 95,
    type: MealType.dinner,
  ),
  _QuickMealPreset(
    name: 'Greek Yogurt & Whey Bowl',
    calories: 320,
    protein: 38,
    carbs: 28,
    fats: 5,
    score: 94,
    type: MealType.snack,
  ),
];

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

    final remainingCal = (goalCal - dashState.todayCalories).clamp(0, 9999);
    final remainingProtein = (goalP - dashState.todayProtein.round()).clamp(0, 500);
    final waterProgress =
        (dashState.todayWaterMl / (goalWater <= 0 ? 2500 : goalWater))
            .clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diet & Meals'),
        actions: [
          IconButton(
            tooltip: 'Add Meal Manually',
            onPressed: () => unawaited(showManualMealLogSheet(context)),
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.gold),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            110,
          ),
          children: [
            AthleticCard(
              gradient: AppColors.forestHeroGradient,
              borderColor: AppColors.forestGlow,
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
                              color: AppColors.gold,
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      MetricPill(
                        label: 'KCAL LEFT',
                        value: '$remainingCal kcal',
                        accentColor: AppColors.gold,
                      ),
                      MetricPill(
                        label: 'PROTEIN LEFT',
                        value: '${remainingProtein}g',
                        accentColor: AppColors.emerald,
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.restaurant_rounded,
                          size: 16,
                          color: AppColors.gold,
                        ),
                        label: const Text(
                          'Meal Ideas',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.gold,
                          ),
                        ),
                        backgroundColor: AppColors.charcoalElevated,
                        side: const BorderSide(color: AppColors.borderGold),
                        onPressed: () {
                          unawaited(
                            ref.read(coachControllerProvider.notifier).sendMessage(
                                  'I have $remainingCal kcal and ${remainingProtein}g protein left today. Give me 2 simple meal options.',
                                ),
                          );
                          unawaited(showAICoachDrawer(context));
                        },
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
                          label: const Text('Type Meal'),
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
                          label: const Text('Scan Food with AI'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Quick-Add High-Protein Meal Presets
            const SectionHeader(
              title: 'Quick High-Protein Meals',
              subtitle: 'Tap + to add a preset meal in one second',
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickMealPresets.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final preset = _quickMealPresets[index];
                  return SizedBox(
                    width: 205,
                    child: AthleticCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: AppColors.forestGlow.withValues(alpha: 0.7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            preset.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.displayTitle(fontSize: 14),
                          ),
                          Text(
                            '${preset.calories} kcal • ${preset.protein.round()}g protein',
                            style: AppTypography.monoMetric(
                              fontSize: 11,
                              color: AppColors.emerald,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                preset.type.label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  AppHaptics.medium();
                                  final entry = MealEntry(
                                    id: const Uuid().v4(),
                                    mealName: preset.name,
                                    mealType: preset.type,
                                    items: const [],
                                    portionMultiplier: 1.0,
                                    calories: preset.calories,
                                    proteinGrams: preset.protein,
                                    carbsGrams: preset.carbs,
                                    fatsGrams: preset.fats,
                                    healthScore: preset.score,
                                    coachTip: 'Quick-added high protein meal.',
                                    loggedAt: DateTime.now(),
                                  );
                                  unawaited(
                                    ref
                                        .read(dashboardControllerProvider
                                            .notifier)
                                        .addMeal(entry),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added ${preset.name}'),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    '+ Add',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.obsidian,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Hydration Tracker
            AthleticCard(
              borderColor: AppColors.emerald.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.local_drink_rounded,
                        color: AppColors.emerald,
                        size: 26,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Water: ${dashState.todayWaterMl} / $goalWater ml',
                          style: AppTypography.monoMetric(
                            fontSize: 14,
                            color: AppColors.emerald,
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
                        child: const Text('+250ml'),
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
                        child: const Text('+500ml'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: waterProgress,
                      minHeight: 7,
                      backgroundColor: AppColors.charcoalElevated,
                      color: AppColors.emerald,
                    ),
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
                  'No meals logged today yet. Scan your plate with AI, add a quick meal above, or type a meal manually.',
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
                            color: AppColors.gold.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusSm),
                          ),
                          child: Center(
                            child: Text(
                              '${meal.healthScore}',
                              style: AppTypography.monoMetric(
                                fontSize: 14,
                                color: AppColors.gold,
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
                                  color: AppColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete meal',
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
