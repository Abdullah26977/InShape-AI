import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/formatters.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../workouts_3d/domain/workout_session_models.dart';
import 'dashboard_controller.dart';
import 'telemetry_charts.dart';

class ProgressTelemetryScreen extends ConsumerStatefulWidget {
  const ProgressTelemetryScreen({super.key});

  @override
  ConsumerState<ProgressTelemetryScreen> createState() =>
      _ProgressTelemetryScreenState();
}

class _ProgressTelemetryScreenState
    extends ConsumerState<ProgressTelemetryScreen> {
  int _windowDays = 7;

  @override
  Widget build(BuildContext context) {
    final dashState = ref.watch(dashboardControllerProvider);
    final profile = ref.watch(coachControllerProvider).profile;
    final targetCalories = profile?.dailyCalories ?? 2200;
    final waterGoal = profile?.waterGoalMl ?? 2600;
    final proteinGoal = profile?.proteinGrams ?? 155;

    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: _windowDays - 1));

    final caloriePoints = <TrendChartPoint>[];
    final step = _windowDays == 90 ? 7 : (_windowDays == 30 ? 3 : 1);
    for (var offset = _windowDays - 1; offset >= 0; offset -= step) {
      final day = now.subtract(Duration(days: offset));
      final key = AppFormatters.dateKey(day);
      final dayCalories = dashState.meals
          .where((m) => AppFormatters.dateKey(m.loggedAt) == key)
          .fold<int>(0, (sum, m) => sum + m.calories);
      caloriePoints.add(
        TrendChartPoint(
          label: _windowDays == 7
              ? AppFormatters.shortDayLabel(day)
              : AppFormatters.monthDayLabel(day),
          value: dayCalories.toDouble(),
        ),
      );
    }

    final weightPoints = dashState.dailyLogs
        .where((l) => l.weightKg != null)
        .map(
          (l) => TrendChartPoint(
            label: l.dateKey.substring(5),
            value: l.weightKg!,
          ),
        )
        .toList();
    if (weightPoints.isEmpty && profile != null) {
      weightPoints.add(
        TrendChartPoint(
          label: 'Today',
          value: profile.weightKg,
        ),
      );
    }

    final recentSessions = dashState.sessions
        .where((s) => !s.completedAt.isBefore(cutoff))
        .toList()
      ..sort((a, b) => a.completedAt.compareTo(b.completedAt));

    final formPoints = recentSessions
        .map(
          (s) => TrendChartPoint(
            label: AppFormatters.monthDayLabel(s.completedAt),
            value: s.formAccuracyPercent,
          ),
        )
        .toList();

    final badges = dashState.badges(
      waterGoalMl: waterGoal,
      proteinGoal: proteinGoal,
    );
    final unlockedCount = badges.where((b) => b.unlocked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress & Stats'),
        actions: [
          TextButton.icon(
            onPressed: () => unawaited(
              _showBodyCheckInDialog(context, profile?.weightKg ?? 74),
            ),
            icon: const Icon(
              Icons.monitor_weight_outlined,
              size: 18,
              color: AppColors.gold,
            ),
            label: const Text(
              'Check In',
              style: TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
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
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 Days')),
                ButtonSegment(value: 30, label: Text('30 Days')),
                ButtonSegment(value: 90, label: Text('90 Days')),
              ],
              selected: {_windowDays},
              onSelectionChanged: (sel) {
                AppHaptics.selection();
                setState(() => _windowDays = sel.first);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                MetricPill(
                  label: 'STREAK',
                  value: '${dashState.currentStreakDays} days',
                  accentColor: AppColors.gold,
                ),
                MetricPill(
                  label: 'WORKOUTS',
                  value: '${dashState.totalCompletedWorkouts}',
                  accentColor: AppColors.emerald,
                ),
                MetricPill(
                  label: 'TOTAL LIFTED',
                  value: '${dashState.totalVolumeKg.round()} kg',
                  accentColor: AppColors.goldBright,
                ),
                MetricPill(
                  label: 'AVG FORM',
                  value: recentSessions.isEmpty
                      ? '--'
                      : '${dashState.averageFormAccuracy.round()}%',
                  accentColor: AppColors.emeraldSoft,
                ),
              ],
            ),
            if (dashState.workoutLogs.isEmpty &&
                dashState.sessions.isEmpty &&
                dashState.meals.isEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              AthleticCard(
                gradient: AppColors.forestHeroGradient,
                borderColor: AppColors.forestGlow,
                child: Row(
                  children: [
                    const Icon(
                      Icons.insights_rounded,
                      color: AppColors.gold,
                      size: 32,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preview Charts Instantly',
                            style: AppTypography.displayTitle(fontSize: 15),
                          ),
                          const Text(
                            'Load 7 days of sample workouts and meals to test all graphs.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        AppHaptics.medium();
                        unawaited(
                          ref
                              .read(dashboardControllerProvider.notifier)
                              .loadDemoHistory(),
                        );
                      },
                      child: const Text('Load Demo'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weight Progress (kg)',
                    style: AppTypography.displayTitle(fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  NeonTrendLineChart(
                    points: weightPoints,
                    lineColor: AppColors.emerald,
                    unitSuffix: 'kg',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Camera Form Score (%)',
                    style: AppTypography.displayTitle(fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  NeonTrendLineChart(
                    points: formPoints,
                    lineColor: AppColors.gold,
                    unitSuffix: '%',
                    minY: 40,
                    maxY: 100,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Calories vs $targetCalories kcal Goal',
                    style: AppTypography.displayTitle(fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  CalorieAdherenceBarChart(
                    points: caloriePoints,
                    targetCalories: targetCalories,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionHeader(
              title: 'Earned Badges ($unlockedCount/${badges.length})',
              subtitle: 'Keep training consistently to unlock every badge',
            ),
            const SizedBox(height: AppSpacing.xs),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: badges.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final b = badges[index];
                return AthleticCard(
                  padding: const EdgeInsets.all(12),
                  gradient: b.unlocked
                      ? AppColors.forestHeroGradient
                      : AppColors.obsidianCardGradient,
                  borderColor: b.unlocked
                      ? AppColors.gold.withValues(alpha: 0.7)
                      : AppColors.borderTranslucent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Icon(
                            b.unlocked
                                ? Icons.emoji_events_rounded
                                : Icons.lock_outline_rounded,
                            size: 20,
                            color: b.unlocked
                                ? AppColors.gold
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              b.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.displayTitle(
                                fontSize: 13,
                                color: b.unlocked
                                    ? AppColors.gold
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        b.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (dashState.measurements.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              const SectionHeader(title: 'Body Check-Ins'),
              const SizedBox(height: AppSpacing.xs),
              for (final m in dashState.measurements.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AthleticCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppFormatters.monthDayLabel(m.loggedAt),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${m.weightKg.toStringAsFixed(1)} kg'
                          '${m.waistCm != null ? ' • Waist ${m.waistCm!.round()} cm' : ''}'
                          '${m.bodyFatPercent != null ? ' • ${m.bodyFatPercent!.toStringAsFixed(1)}% BF' : ''}',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (dashState.workoutLogs.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              const SectionHeader(title: 'Recent Completed Workouts'),
              const SizedBox(height: AppSpacing.xs),
              for (final w in dashState.workoutLogs.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AthleticCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.fitness_center_rounded,
                          color: AppColors.gold,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                w.title,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${w.totalSets} sets • ${w.totalReps} reps • ${w.totalVolumeKg.round()} kg lifted',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.monthDayLabel(w.completedAt),
                          style: AppTypography.monoMetric(
                            fontSize: 11,
                            color: AppColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showBodyCheckInDialog(
    BuildContext context,
    double initialKg,
  ) async {
    var weight = initialKg;
    final waistCtrl = TextEditingController();
    final bfCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.charcoal,
          title: const Text('Log Body Check-In'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${weight.toStringAsFixed(1)} kg',
                  style: AppTypography.monoMetric(
                    fontSize: 28,
                    color: AppColors.gold,
                  ),
                ),
                Slider(
                  value: weight.clamp(40.0, 160.0),
                  min: 40,
                  max: 160,
                  divisions: 240,
                  activeColor: AppColors.gold,
                  onChanged: (v) => setDialogState(() => weight = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: waistCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Waist (cm) - Optional',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: bfCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Body Fat % - Optional',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final log = BodyMeasurementLog(
                  id: const Uuid().v4(),
                  weightKg: double.parse(weight.toStringAsFixed(1)),
                  waistCm: double.tryParse(waistCtrl.text.trim()),
                  bodyFatPercent: double.tryParse(bfCtrl.text.trim()),
                  loggedAt: DateTime.now(),
                );
                unawaited(
                  ref
                      .read(dashboardControllerProvider.notifier)
                      .logMeasurement(log),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save Check-In'),
            ),
          ],
        ),
      ),
    );
    waistCtrl.dispose();
    bfCtrl.dispose();
  }
}
