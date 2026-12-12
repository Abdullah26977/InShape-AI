import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/metabolic_calculator.dart';
import 'coach_controller.dart';

class OnboardingChatScreen extends ConsumerStatefulWidget {
  const OnboardingChatScreen({super.key});

  @override
  ConsumerState<OnboardingChatScreen> createState() =>
      _OnboardingChatScreenState();
}

class _OnboardingChatScreenState extends ConsumerState<OnboardingChatScreen> {
  int _step = 0;

  FitnessGoal _goal = FitnessGoal.recomposition;
  BiologicalSex _sex = BiologicalSex.male;
  int _age = 24;
  bool _useMetricHeight = true;
  double _heightCm = 175;
  int _heightFeet = 5;
  int _heightInches = 9;

  bool _useMetricWeight = true;
  double _weightKg = 74;
  double _targetWeightKg = 70;

  ActivityLevel _activityLevel = ActivityLevel.moderate;
  WorkoutEnvironment _environment = WorkoutEnvironment.homeBodyweight;
  int _daysPerWeek = 4;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  double get _effectiveHeightCm => _useMetricHeight
      ? _heightCm
      : ((_heightFeet * 12) + _heightInches) * 2.54;

  double get _effectiveWeightKg => _weightKg;
  double get _effectiveTargetWeightKg => _targetWeightKg;

  void _advanceStep(int nextStep) {
    AppHaptics.light();
    setState(() => _step = nextStep);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (_scrollController.hasClients) {
          unawaited(
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            ),
          );
        }
      }),
    );
  }

  Future<void> _generatePlan() async {
    AppHaptics.medium();
    await ref.read(coachControllerProvider.notifier).completeOnboarding(
          goal: _goal,
          sex: _sex,
          age: _age,
          heightCm: _effectiveHeightCm,
          weightKg: _effectiveWeightKg,
          targetWeightKg: _effectiveTargetWeightKg,
          activityLevel: _activityLevel,
          environment: _environment,
          daysPerWeek: _daysPerWeek,
        );
  }

  @override
  Widget build(BuildContext context) {
    final coachState = ref.watch(coachControllerProvider);
    final preview = MetabolicCalculator.computeTargets(
      sex: _sex,
      age: _age,
      heightCm: _effectiveHeightCm,
      weightKg: _effectiveWeightKg,
      targetWeightKg: _effectiveTargetWeightKg,
      activityLevel: _activityLevel,
      goal: _goal,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppColors.cyberCyan,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            const Text('AI Coach Onboarding'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: Text(
                'STEP ${_step + 1}/4',
                style: AppTypography.monoMetric(
                  fontSize: 12,
                  color: AppColors.voltLime,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / 4,
              backgroundColor: AppColors.charcoalElevated,
              color: AppColors.voltLime,
              minHeight: 3,
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  const _AgentBubble(
                    message:
                        'Hey athlete — skip the 12-screen forms. Tell me your main mission and I will compute your BMR, TDEE, macros, and a 7-day AI workout split.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _GoalQuestionBlock(
                    selected: _goal,
                    onSelect: (goal) {
                      setState(() => _goal = goal);
                      if (_step < 1) _advanceStep(1);
                    },
                  ),
                  if (_step >= 1) ...[
                    const SizedBox(height: AppSpacing.md),
                    _UserReplyPill(text: 'Goal: ${_goal.label}'),
                    const SizedBox(height: AppSpacing.sm),
                    const _AgentBubble(
                      message:
                          'Locked in. Now share your biometrics so I can calibrate your Mifflin-St Jeor metabolism.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _BiometricsBlock(
                      sex: _sex,
                      age: _age,
                      useMetricHeight: _useMetricHeight,
                      heightCm: _heightCm,
                      heightFeet: _heightFeet,
                      heightInches: _heightInches,
                      useMetricWeight: _useMetricWeight,
                      weightKg: _weightKg,
                      targetWeightKg: _targetWeightKg,
                      onSexChanged: (s) => setState(() => _sex = s),
                      onAgeChanged: (a) => setState(() => _age = a),
                      onToggleHeightUnit: (m) =>
                          setState(() => _useMetricHeight = m),
                      onHeightCmChanged: (h) => setState(() => _heightCm = h),
                      onHeightImperialChanged: (ft, inch) => setState(() {
                        _heightFeet = ft;
                        _heightInches = inch;
                      }),
                      onToggleWeightUnit: (m) =>
                          setState(() => _useMetricWeight = m),
                      onWeightChanged: (w) => setState(() => _weightKg = w),
                      onTargetWeightChanged: (tw) =>
                          setState(() => _targetWeightKg = tw),
                      onContinue: () => _advanceStep(2),
                      showContinue: _step == 1,
                    ),
                  ],
                  if (_step >= 2) ...[
                    const SizedBox(height: AppSpacing.md),
                    _UserReplyPill(
                      text:
                          '${_sex.label}, $_age yrs • ${_effectiveHeightCm.round()} cm • ${_weightKg.toStringAsFixed(1)} → ${_targetWeightKg.toStringAsFixed(1)} kg',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _AgentBubble(
                      message:
                          'Where are you training, how active is your lifestyle, and how many days per week can you commit?',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _TrainingContextBlock(
                      activityLevel: _activityLevel,
                      environment: _environment,
                      daysPerWeek: _daysPerWeek,
                      onActivityChanged: (a) =>
                          setState(() => _activityLevel = a),
                      onEnvironmentChanged: (e) =>
                          setState(() => _environment = e),
                      onDaysChanged: (d) => setState(() => _daysPerWeek = d),
                      onContinue: () => _advanceStep(3),
                      showContinue: _step == 2,
                    ),
                  ],
                  if (_step >= 3) ...[
                    const SizedBox(height: AppSpacing.md),
                    _UserReplyPill(
                      text:
                          '${_environment.label} • $_daysPerWeek days/wk • ${_activityLevel.name.toUpperCase()}',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _AgentBubble(
                      message:
                          'Here are your personalized metabolic targets. Tap below and I will generate your 7-day split.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AthleticCard(
                      borderColor: AppColors.voltLime.withValues(alpha: 0.4),
                      glowColor: AppColors.voltLime,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DAILY METABOLIC BLUEPRINT',
                            style: AppTypography.displayTitle(
                              fontSize: 13,
                              color: AppColors.cyberCyan,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              MetricPill(
                                label: 'BMR',
                                value: '${preview.bmr.round()} kcal',
                                accentColor: AppColors.cyberCyan,
                              ),
                              MetricPill(
                                label: 'TDEE',
                                value: '${preview.tdee.round()} kcal',
                                accentColor: AppColors.textPrimary,
                              ),
                              MetricPill(
                                label: 'DAILY TARGET',
                                value: '${preview.dailyCalories} kcal',
                                accentColor: AppColors.voltLime,
                              ),
                              MetricPill(
                                label: 'PROTEIN',
                                value: '${preview.proteinGrams} g',
                                accentColor: AppColors.emerald,
                              ),
                              MetricPill(
                                label: 'CARBS',
                                value: '${preview.carbsGrams} g',
                                accentColor: AppColors.cyberCyan,
                              ),
                              MetricPill(
                                label: 'FATS',
                                value: '${preview.fatsGrams} g',
                                accentColor: AppColors.amber,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: coachState.isGeneratingPlan
                                  ? null
                                  : _generatePlan,
                              icon: coachState.isGeneratingPlan
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.obsidian,
                                      ),
                                    )
                                  : const Icon(Icons.auto_awesome_rounded),
                              label: Text(
                                coachState.isGeneratingPlan
                                    ? 'Building Your 7-Day Split...'
                                    : 'Generate AI Workout Plan',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgentBubble extends StatelessWidget {
  const _AgentBubble({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.aiOrbGradient,
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            size: 18,
            color: AppColors.obsidian,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: AthleticCard(
            padding: const EdgeInsets.all(AppSpacing.sm),
            borderColor: AppColors.cyberCyan.withValues(alpha: 0.35),
            child: Text(message),
          ),
        ),
      ],
    );
  }
}

class _UserReplyPill extends StatelessWidget {
  const _UserReplyPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.voltLime.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: AppColors.voltLime.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.voltLime,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _GoalQuestionBlock extends StatelessWidget {
  const _GoalQuestionBlock({
    required this.selected,
    required this.onSelect,
  });

  final FitnessGoal selected;
  final ValueChanged<FitnessGoal> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: FitnessGoal.values.map((goal) {
        final isSelected = goal == selected;
        return ChoiceChip(
          label: Text(goal.label),
          selected: isSelected,
          selectedColor: AppColors.voltLime,
          labelStyle: TextStyle(
            color: isSelected ? AppColors.obsidian : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
          backgroundColor: AppColors.charcoalElevated,
          side: BorderSide(
            color: isSelected
                ? AppColors.voltLime
                : AppColors.borderTranslucent,
          ),
          onSelected: (_) => onSelect(goal),
        );
      }).toList(),
    );
  }
}

class _BiometricsBlock extends StatelessWidget {
  const _BiometricsBlock({
    required this.sex,
    required this.age,
    required this.useMetricHeight,
    required this.heightCm,
    required this.heightFeet,
    required this.heightInches,
    required this.useMetricWeight,
    required this.weightKg,
    required this.targetWeightKg,
    required this.onSexChanged,
    required this.onAgeChanged,
    required this.onToggleHeightUnit,
    required this.onHeightCmChanged,
    required this.onHeightImperialChanged,
    required this.onToggleWeightUnit,
    required this.onWeightChanged,
    required this.onTargetWeightChanged,
    required this.onContinue,
    required this.showContinue,
  });

  final BiologicalSex sex;
  final int age;
  final bool useMetricHeight;
  final double heightCm;
  final int heightFeet;
  final int heightInches;
  final bool useMetricWeight;
  final double weightKg;
  final double targetWeightKg;
  final ValueChanged<BiologicalSex> onSexChanged;
  final ValueChanged<int> onAgeChanged;
  final ValueChanged<bool> onToggleHeightUnit;
  final ValueChanged<double> onHeightCmChanged;
  final void Function(int feet, int inches) onHeightImperialChanged;
  final ValueChanged<bool> onToggleWeightUnit;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<double> onTargetWeightChanged;
  final VoidCallback onContinue;
  final bool showContinue;

  @override
  Widget build(BuildContext context) {
    final displayWeight =
        useMetricWeight ? weightKg : (weightKg * 2.20462);
    final displayTarget =
        useMetricWeight ? targetWeightKg : (targetWeightKg * 2.20462);

    return AthleticCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Biological Sex',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: BiologicalSex.values.map((item) {
              final active = item == sex;
              return ChoiceChip(
                label: Text(item.label),
                selected: active,
                selectedColor: AppColors.cyberCyan,
                labelStyle: TextStyle(
                  color: active ? AppColors.obsidian : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onSexChanged(item),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Age'),
              Text(
                '$age yrs',
                style: AppTypography.monoMetric(
                  fontSize: 15,
                  color: AppColors.voltLime,
                ),
              ),
            ],
          ),
          Slider(
            value: age.toDouble(),
            min: 14,
            max: 80,
            divisions: 66,
            activeColor: AppColors.voltLime,
            onChanged: (v) => onAgeChanged(v.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Height'),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('cm')),
                  ButtonSegment(value: false, label: Text('ft/in')),
                ],
                selected: {useMetricHeight},
                onSelectionChanged: (s) => onToggleHeightUnit(s.first),
              ),
            ],
          ),
          if (useMetricHeight) ...[
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${heightCm.round()} cm',
                style: AppTypography.monoMetric(
                  fontSize: 15,
                  color: AppColors.cyberCyan,
                ),
              ),
            ),
            Slider(
              value: heightCm,
              min: 130,
              max: 220,
              divisions: 90,
              activeColor: AppColors.cyberCyan,
              onChanged: onHeightCmChanged,
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: heightFeet,
                    decoration: const InputDecoration(labelText: 'Feet'),
                    items: [4, 5, 6, 7]
                        .map((f) => DropdownMenuItem(value: f, child: Text('$f ft')))
                        .toList(),
                    onChanged: (f) {
                      if (f != null) onHeightImperialChanged(f, heightInches);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: heightInches,
                    decoration: const InputDecoration(labelText: 'Inches'),
                    items: List.generate(12, (i) => i)
                        .map((i) => DropdownMenuItem(value: i, child: Text('$i in')))
                        .toList(),
                    onChanged: (inch) {
                      if (inch != null) {
                        onHeightImperialChanged(heightFeet, inch);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weight & Target'),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('kg')),
                  ButtonSegment(value: false, label: Text('lbs')),
                ],
                selected: {useMetricWeight},
                onSelectionChanged: (s) => onToggleWeightUnit(s.first),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Current Weight'),
              Text(
                '${displayWeight.toStringAsFixed(1)} ${useMetricWeight ? 'kg' : 'lbs'}',
                style: AppTypography.monoMetric(fontSize: 14),
              ),
            ],
          ),
          Slider(
            value: weightKg,
            min: 40,
            max: 160,
            divisions: 120,
            activeColor: AppColors.voltLime,
            onChanged: onWeightChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Target Weight'),
              Text(
                '${displayTarget.toStringAsFixed(1)} ${useMetricWeight ? 'kg' : 'lbs'}',
                style: AppTypography.monoMetric(
                  fontSize: 14,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
          Slider(
            value: targetWeightKg,
            min: 40,
            max: 160,
            divisions: 120,
            activeColor: AppColors.emerald,
            onChanged: onTargetWeightChanged,
          ),
          if (showContinue) ...[
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                child: const Text('Confirm Biometrics'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrainingContextBlock extends StatelessWidget {
  const _TrainingContextBlock({
    required this.activityLevel,
    required this.environment,
    required this.daysPerWeek,
    required this.onActivityChanged,
    required this.onEnvironmentChanged,
    required this.onDaysChanged,
    required this.onContinue,
    required this.showContinue,
  });

  final ActivityLevel activityLevel;
  final WorkoutEnvironment environment;
  final int daysPerWeek;
  final ValueChanged<ActivityLevel> onActivityChanged;
  final ValueChanged<WorkoutEnvironment> onEnvironmentChanged;
  final ValueChanged<int> onDaysChanged;
  final VoidCallback onContinue;
  final bool showContinue;

  @override
  Widget build(BuildContext context) {
    return AthleticCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Workout Environment',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: WorkoutEnvironment.values.map((env) {
              final active = env == environment;
              return ChoiceChip(
                label: Text(env.label),
                selected: active,
                selectedColor: AppColors.voltLime,
                labelStyle: TextStyle(
                  color: active ? AppColors.obsidian : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => onEnvironmentChanged(env),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<ActivityLevel>(
            initialValue: activityLevel,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Daily Activity Level'),
            items: ActivityLevel.values
                .map(
                  (lvl) => DropdownMenuItem(
                    value: lvl,
                    child: Text(
                      lvl.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) onActivityChanged(v);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Training Days / Week'),
              Text(
                '$daysPerWeek days',
                style: AppTypography.monoMetric(
                  fontSize: 15,
                  color: AppColors.voltLime,
                ),
              ),
            ],
          ),
          Slider(
            value: daysPerWeek.toDouble(),
            min: 1,
            max: 7,
            divisions: 6,
            activeColor: AppColors.voltLime,
            onChanged: (v) => onDaysChanged(v.round()),
          ),
          if (showContinue) ...[
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                child: const Text('Compute My Macros'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
