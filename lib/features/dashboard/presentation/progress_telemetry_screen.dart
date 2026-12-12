import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/formatters.dart';
import '../../ai_coach/presentation/coach_controller.dart';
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

    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: _windowDays - 1));

    // Calorie Adherence series across selected window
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

    // Weight series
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

    // Form accuracy series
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress Telemetry'),
        actions: [
          TextButton.icon(
            onPressed: () => unawaited(
              _showWeightDialog(context, profile?.weightKg ?? 72),
            ),
            icon: const Icon(Icons.monitor_weight_outlined, size: 18),
            label: const Text('Log Weight'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7D')),
                ButtonSegment(value: 30, label: Text('30D')),
                ButtonSegment(value: 90, label: Text('90D')),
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
                  accentColor: AppColors.voltLime,
                ),
                MetricPill(
                  label: 'TOTAL SETS',
                  value: '${recentSessions.length}',
                  accentColor: AppColors.cyberCyan,
                ),
                MetricPill(
                  label: 'AVG ACCURACY',
                  value: recentSessions.isEmpty
                      ? '--'
                      : '${dashState.averageFormAccuracy.round()}%',
                  accentColor: AppColors.emerald,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weight Trend (kg)',
                    style: AppTypography.displayTitle(fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  NeonTrendLineChart(
                    points: weightPoints,
                    lineColor: AppColors.cyberCyan,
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
                    'Form Accuracy Score (%)',
                    style: AppTypography.displayTitle(fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  NeonTrendLineChart(
                    points: formPoints,
                    lineColor: AppColors.emerald,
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
                    'Calorie Adherence vs $targetCalories kcal Goal',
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
          ],
        ),
      ),
    );
  }

  Future<void> _showWeightDialog(BuildContext context, double initialKg) async {
    var selected = initialKg;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.charcoal,
          title: const Text('Log Today\'s Weight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${selected.toStringAsFixed(1)} kg',
                style: AppTypography.monoMetric(
                  fontSize: 26,
                  color: AppColors.voltLime,
                ),
              ),
              Slider(
                value: selected,
                min: 40,
                max: 160,
                divisions: 240,
                activeColor: AppColors.voltLime,
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                unawaited(
                  ref
                      .read(dashboardControllerProvider.notifier)
                      .logWeight(double.parse(selected.toStringAsFixed(1))),
                );
                Navigator.of(context).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
