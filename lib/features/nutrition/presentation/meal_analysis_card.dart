import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../domain/meal_models.dart';

class MealAnalysisCard extends StatefulWidget {
  const MealAnalysisCard({
    super.key,
    required this.draft,
    required this.onSave,
    required this.onDiscard,
  });

  final MealAnalysisDraft draft;
  final void Function(MealAnalysisDraft finalDraft, MealType mealType) onSave;
  final VoidCallback onDiscard;

  @override
  State<MealAnalysisCard> createState() => _MealAnalysisCardState();
}

class _MealAnalysisCardState extends State<MealAnalysisCard> {
  late MealAnalysisDraft _draft = widget.draft;
  late final TextEditingController _nameController =
      TextEditingController(text: widget.draft.mealName);
  MealType _mealType = MealType.lunch;

  @override
  void didUpdateWidget(covariant MealAnalysisCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft != widget.draft) {
      _draft = widget.draft;
      _nameController.text = widget.draft.mealName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scoreColor = _draft.healthScore >= 80
        ? AppColors.emerald
        : (_draft.healthScore >= 55 ? AppColors.amber : AppColors.coralRed);

    return AthleticCard(
      borderColor: AppColors.cyberCyan.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  style: AppTypography.displayTitle(fontSize: 18),
                  decoration: const InputDecoration(
                    labelText: 'Detected Meal',
                    isDense: true,
                  ),
                  onChanged: (v) => _draft = _draft.copyWith(mealName: v),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: scoreColor.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    Text(
                      '${_draft.healthScore}',
                      style: AppTypography.monoMetric(
                        fontSize: 18,
                        color: scoreColor,
                      ),
                    ),
                    Text(
                      'SCORE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Macro summary row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MacroTile(
                label: 'CALORIES',
                value: '${_draft.scaledCalories}',
                unit: 'kcal',
                color: AppColors.voltLime,
              ),
              _MacroTile(
                label: 'PROTEIN',
                value: _draft.scaledProtein.toStringAsFixed(0),
                unit: 'g',
                color: AppColors.emerald,
              ),
              _MacroTile(
                label: 'CARBS',
                value: _draft.scaledCarbs.toStringAsFixed(0),
                unit: 'g',
                color: AppColors.cyberCyan,
              ),
              _MacroTile(
                label: 'FATS',
                value: _draft.scaledFats.toStringAsFixed(0),
                unit: 'g',
                color: AppColors.amber,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Portion Multiplier Slider (0.5x to 2.0x)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Portion Size Multiplier',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '${_draft.portionMultiplier.toStringAsFixed(1)}x (${_draft.scaledTotalGrams.round()}g)',
                style: AppTypography.monoMetric(
                  fontSize: 13,
                  color: AppColors.voltLime,
                ),
              ),
            ],
          ),
          Slider(
            value: _draft.portionMultiplier,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            activeColor: AppColors.voltLime,
            onChanged: (v) {
              AppHaptics.selection();
              setState(() {
                _draft = _draft.copyWith(portionMultiplier: v);
              });
            },
          ),

          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Identified Items',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in _draft.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '• ${item.name} (${(item.estimatedGrams * _draft.portionMultiplier).round()}g)',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    '${(item.calories * _draft.portionMultiplier).round()} kcal',
                    style: AppTypography.monoMetric(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.cyberCyan.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(
                color: AppColors.cyberCyan.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: AppColors.cyberCyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _draft.coachTip,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 6,
            children: MealType.values.map((t) {
              final selected = t == _mealType;
              return ChoiceChip(
                label: Text(t.label),
                selected: selected,
                selectedColor: AppColors.voltLime,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.obsidian : AppColors.textPrimary,
                ),
                onSelected: (_) => setState(() => _mealType = t),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onDiscard,
                  child: const Text('Retake'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () {
                    AppHaptics.medium();
                    widget.onSave(
                      _draft.copyWith(
                        mealName: _nameController.text.trim().isEmpty
                            ? _draft.mealName
                            : _nameController.text.trim(),
                      ),
                      _mealType,
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save to Daily Log'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroTile extends StatelessWidget {
  const _MacroTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.charcoalElevated,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.borderTranslucent),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$value$unit',
            style: AppTypography.monoMetric(fontSize: 14, color: color),
          ),
        ],
      ),
    );
  }
}
