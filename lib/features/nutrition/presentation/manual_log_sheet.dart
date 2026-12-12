import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/meal_models.dart';

Future<void> showManualMealLogSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const ManualLogSheet(),
  );
}

class ManualLogSheet extends ConsumerStatefulWidget {
  const ManualLogSheet({super.key});

  @override
  ConsumerState<ManualLogSheet> createState() => _ManualLogSheetState();
}

class _ManualLogSheetState extends ConsumerState<ManualLogSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _calCtrl = TextEditingController(text: '450');
  final _proteinCtrl = TextEditingController(text: '35');
  final _carbsCtrl = TextEditingController(text: '45');
  final _fatsCtrl = TextEditingController(text: '14');
  MealType _mealType = MealType.lunch;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _calCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    AppHaptics.medium();

    final entry = MealEntry(
      id: const Uuid().v4(),
      mealName: _nameCtrl.text.trim(),
      mealType: _mealType,
      items: const [],
      portionMultiplier: 1.0,
      calories: int.tryParse(_calCtrl.text.trim()) ?? 400,
      proteinGrams: double.tryParse(_proteinCtrl.text.trim()) ?? 30,
      carbsGrams: double.tryParse(_carbsCtrl.text.trim()) ?? 40,
      fatsGrams: double.tryParse(_fatsCtrl.text.trim()) ?? 12,
      healthScore: 80,
      coachTip: 'Manually logged entry.',
      loggedAt: DateTime.now(),
    );

    await ref.read(dashboardControllerProvider.notifier).addMeal(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        inset + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quick Manual Meal Log',
                style: AppTypography.displayTitle(fontSize: 18),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Meal Name (e.g. Whey Shake & Banana)',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _calCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Calories'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: TextFormField(
                      controller: _proteinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Protein (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _carbsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Carbs (g)'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: TextFormField(
                      controller: _fatsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Fats (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<MealType>(
                initialValue: _mealType,
                decoration: const InputDecoration(labelText: 'Meal Slot'),
                items: MealType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _mealType = v);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              ElevatedButton(
                onPressed: _save,
                child: const Text('Add Meal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
