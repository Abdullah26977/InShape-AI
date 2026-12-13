import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/formatters.dart';
import '../domain/pose_session_models.dart';

Future<void> showSetSummarySheet(
  BuildContext context, {
  required WorkoutSetSummary summary,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SetSummarySheet(summary: summary),
  );
}

class SetSummarySheet extends StatelessWidget {
  const SetSummarySheet({
    super.key,
    required this.summary,
  });

  final WorkoutSetSummary summary;

  @override
  Widget build(BuildContext context) {
    final scoreColor = summary.formAccuracyPercent >= 85
        ? AppColors.emerald
        : (summary.formAccuracyPercent >= 65
            ? AppColors.amber
            : AppColors.coralRed);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Lottie.asset(
                    'assets/animations/trophy_burst.json',
                    repeat: false,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Set Complete • ${summary.exerciseName}',
                    style: AppTypography.displayTitle(fontSize: 19),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                MetricPill(
                  label: 'REPS',
                  value: '${summary.reps} / ${summary.targetReps}',
                  accentColor: AppColors.gold,
                ),
                MetricPill(
                  label: 'FORM SCORE',
                  value: '${summary.formAccuracyPercent.round()}%',
                  accentColor: scoreColor,
                ),
                MetricPill(
                  label: 'BURNED',
                  value: '${summary.caloriesBurned.toStringAsFixed(1)} kcal',
                  accentColor: AppColors.emerald,
                ),
                MetricPill(
                  label: 'TIME',
                  value: AppFormatters.formatDurationSeconds(
                    summary.durationSeconds,
                  ),
                  accentColor: AppColors.textPrimary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (summary.formIssues.isEmpty)
              const Text(
                'Great form! No mistakes detected during your set.',
                style: TextStyle(color: AppColors.emerald),
              )
            else ...[
              const Text(
                'Things to Watch Next Set:',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              for (final issue in summary.formIssues)
                Text(
                  '• $issue',
                  style: const TextStyle(color: AppColors.coralRed),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Save & Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
