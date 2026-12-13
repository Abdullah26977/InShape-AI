import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';

/// Full-option Gym & Athletic Calculators Lab:
/// 1) HIIT / Interval Timer, 2) 1RM Strength Zones,
/// 3) Visual Barbell Plate Loader, 4) Body Fat & Lean Mass Estimator.
class FitnessToolsScreen extends StatefulWidget {
  const FitnessToolsScreen({super.key});

  @override
  State<FitnessToolsScreen> createState() => _FitnessToolsScreenState();
}

class _FitnessToolsScreenState extends State<FitnessToolsScreen> {
  int _selectedTool = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gym Tools & Calculators'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _ToolTabChip(
                    label: 'Interval Timer',
                    icon: Icons.timer_rounded,
                    selected: _selectedTool == 0,
                    onTap: () => setState(() => _selectedTool = 0),
                  ),
                  const SizedBox(width: 8),
                  _ToolTabChip(
                    label: '1RM Strength',
                    icon: Icons.fitness_center_rounded,
                    selected: _selectedTool == 1,
                    onTap: () => setState(() => _selectedTool = 1),
                  ),
                  const SizedBox(width: 8),
                  _ToolTabChip(
                    label: 'Barbell Plates',
                    icon: Icons.view_week_rounded,
                    selected: _selectedTool == 2,
                    onTap: () => setState(() => _selectedTool = 2),
                  ),
                  const SizedBox(width: 8),
                  _ToolTabChip(
                    label: 'Body Fat %',
                    icon: Icons.straighten_rounded,
                    selected: _selectedTool == 3,
                    onTap: () => setState(() => _selectedTool = 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            switch (_selectedTool) {
              0 => const _IntervalTimerTool(),
              1 => const _OneRepMaxTool(),
              2 => const _BarbellPlateLoaderTool(),
              _ => const _BodyFatEstimatorTool(),
            },
          ],
        ),
      ),
    );
  }
}

class _ToolTabChip extends StatelessWidget {
  const _ToolTabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? AppColors.obsidian : AppColors.gold,
      ),
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.gold,
      backgroundColor: AppColors.charcoalElevated,
      labelStyle: TextStyle(
        color: selected ? AppColors.obsidian : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      onSelected: (_) {
        AppHaptics.selection();
        onTap();
      },
    );
  }
}

class _IntervalTimerTool extends StatefulWidget {
  const _IntervalTimerTool();

  @override
  State<_IntervalTimerTool> createState() => _IntervalTimerToolState();
}

class _IntervalTimerToolState extends State<_IntervalTimerTool> {
  int _workSeconds = 40;
  int _restSeconds = 20;
  int _rounds = 6;

  bool _isRunning = false;
  bool _inWorkPhase = true;
  int _currentRound = 1;
  int _secondsLeft = 40;
  Timer? _timer;

  void _startOrPause() {
    AppHaptics.medium();
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
        return;
      }
      AppHaptics.medium();
      if (_inWorkPhase) {
        if (_currentRound >= _rounds) {
          t.cancel();
          setState(() {
            _isRunning = false;
            _secondsLeft = 0;
          });
          return;
        }
        setState(() {
          _inWorkPhase = false;
          _secondsLeft = _restSeconds;
        });
      } else {
        setState(() {
          _inWorkPhase = true;
          _currentRound++;
          _secondsLeft = _workSeconds;
        });
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    AppHaptics.light();
    setState(() {
      _isRunning = false;
      _inWorkPhase = true;
      _currentRound = 1;
      _secondsLeft = _workSeconds;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalPhase = _inWorkPhase ? _workSeconds : _restSeconds;
    final progress = totalPhase == 0
        ? 0.0
        : (_secondsLeft / totalPhase).clamp(0.0, 1.0);
    final phaseColor = _secondsLeft == 0
        ? AppColors.emerald
        : (_inWorkPhase ? AppColors.gold : AppColors.emerald);

    return Column(
      children: [
        AthleticCard(
          gradient: AppColors.forestHeroGradient,
          borderColor: phaseColor.withValues(alpha: 0.65),
          child: Column(
            children: [
              Text(
                _secondsLeft == 0
                    ? 'ROUNDS COMPLETE!'
                    : (_inWorkPhase ? 'WORK HARD' : 'REST & BREATHE'),
                style: AppTypography.displayTitle(
                  fontSize: 16,
                  color: phaseColor,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: 170,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: AppColors.charcoalElevated,
                        color: phaseColor,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_secondsLeft}s',
                          style: AppTypography.monoMetric(
                            fontSize: 42,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Round $_currentRound / $_rounds',
                          style: AppTypography.monoMetric(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _startOrPause,
                      icon: Icon(
                        _isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(_isRunning ? 'Pause' : 'Start Timer'),
                    ),
                  ),
                ],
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
                'Timer Setup',
                style: AppTypography.displayTitle(fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SliderRow(
                label: 'Work Time',
                valueText: '${_workSeconds}s',
                value: _workSeconds.toDouble(),
                min: 10,
                max: 120,
                divisions: 22,
                color: AppColors.gold,
                onChanged: _isRunning
                    ? null
                    : (v) => setState(() {
                          _workSeconds = v.round();
                          _secondsLeft = _workSeconds;
                        }),
              ),
              _SliderRow(
                label: 'Rest Time',
                valueText: '${_restSeconds}s',
                value: _restSeconds.toDouble(),
                min: 5,
                max: 90,
                divisions: 17,
                color: AppColors.emerald,
                onChanged: _isRunning
                    ? null
                    : (v) => setState(() => _restSeconds = v.round()),
              ),
              _SliderRow(
                label: 'Rounds',
                valueText: '$_rounds',
                value: _rounds.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                color: AppColors.goldBright,
                onChanged: _isRunning
                    ? null
                    : (v) => setState(() => _rounds = v.round()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OneRepMaxTool extends StatefulWidget {
  const _OneRepMaxTool();

  @override
  State<_OneRepMaxTool> createState() => _OneRepMaxToolState();
}

class _OneRepMaxToolState extends State<_OneRepMaxTool> {
  double _weightKg = 60;
  int _reps = 5;

  @override
  Widget build(BuildContext context) {
    final oneRm =
        _reps == 1 ? _weightKg : _weightKg * (1.0 + (_reps / 30.0));

    return Column(
      children: [
        AthleticCard(
          gradient: AppColors.forestHeroGradient,
          borderColor: AppColors.borderGold,
          child: Column(
            children: [
              const Text(
                'ESTIMATED 1-REP MAX',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${oneRm.toStringAsFixed(1)} kg',
                style: AppTypography.monoMetric(
                  fontSize: 38,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _SliderRow(
                label: 'Weight Lifted',
                valueText: '${_weightKg.toStringAsFixed(0)} kg',
                value: _weightKg,
                min: 10,
                max: 240,
                divisions: 46,
                color: AppColors.gold,
                onChanged: (v) => setState(() => _weightKg = v),
              ),
              _SliderRow(
                label: 'Reps Completed',
                valueText: '$_reps reps',
                value: _reps.toDouble(),
                min: 1,
                max: 15,
                divisions: 14,
                color: AppColors.emerald,
                onChanged: (v) => setState(() => _reps = v.round()),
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
                'Recommended Training Weights',
                style: AppTypography.displayTitle(fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final zone in [
                ('95%', 'Peak Power (1–2 reps)', 0.95, AppColors.gold),
                ('85%', 'Heavy Strength (4–6 reps)', 0.85, AppColors.emerald),
                ('75%', 'Muscle Size (8–12 reps)', 0.75, AppColors.goldBright),
                ('65%', 'Endurance & Warm-Up (15+ reps)', 0.65, AppColors.textSecondary),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${zone.$1} — ${zone.$2}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      Text(
                        '${(oneRm * zone.$3).toStringAsFixed(1)} kg',
                        style: AppTypography.monoMetric(
                          fontSize: 14,
                          color: zone.$4,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarbellPlateLoaderTool extends StatefulWidget {
  const _BarbellPlateLoaderTool();

  @override
  State<_BarbellPlateLoaderTool> createState() => _BarbellPlateLoaderToolState();
}

class _BarbellPlateLoaderToolState extends State<_BarbellPlateLoaderTool> {
  double _targetWeightKg = 80;
  double _barWeightKg = 20;

  List<double> _computePlatesPerSide() {
    var remaining = ((_targetWeightKg - _barWeightKg) / 2.0).clamp(0.0, 200.0);
    const available = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];
    final result = <double>[];
    for (final plate in available) {
      while (remaining + 0.01 >= plate) {
        result.add(plate);
        remaining -= plate;
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final plates = _computePlatesPerSide();
    final loadedTotal =
        _barWeightKg + plates.fold<double>(0, (sum, p) => sum + p) * 2;

    return Column(
      children: [
        AthleticCard(
          gradient: AppColors.forestHeroGradient,
          borderColor: AppColors.forestGlow,
          child: Column(
            children: [
              Text(
                'Load Each Side of the Bar',
                style: AppTypography.displayTitle(fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                'Exact Bar Load: ${loadedTotal.toStringAsFixed(1)} kg',
                style: AppTypography.monoMetric(
                  fontSize: 15,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 110,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BarbellPainter(plates: plates),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (plates.isEmpty)
                const Text(
                  'Empty Bar Only (no extra plates needed)',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final p in plates)
                      MetricPill(
                        label: 'PLATE',
                        value: '${p % 1 == 0 ? p.toInt() : p} kg',
                        accentColor: p >= 20
                            ? AppColors.gold
                            : (p >= 10
                                ? AppColors.emerald
                                : AppColors.textPrimary),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AthleticCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Bar Weight'),
                  SegmentedButton<double>(
                    segments: const [
                      ButtonSegment(value: 20, label: Text('20 kg')),
                      ButtonSegment(value: 15, label: Text('15 kg')),
                    ],
                    selected: {_barWeightKg},
                    onSelectionChanged: (s) => setState(() {
                      _barWeightKg = s.first;
                      if (_targetWeightKg < _barWeightKg) {
                        _targetWeightKg = _barWeightKg;
                      }
                    }),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _SliderRow(
                label: 'Target Total Weight',
                valueText: '${_targetWeightKg.toStringAsFixed(1)} kg',
                value: _targetWeightKg,
                min: _barWeightKg,
                max: 240,
                divisions: ((240 - _barWeightKg) / 2.5).round(),
                color: AppColors.gold,
                onChanged: (v) => setState(() => _targetWeightKg = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarbellPainter extends CustomPainter {
  const _BarbellPainter({required this.plates});
  final List<double> plates;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    // Steel bar shaft
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16, cy - 5, size.width - 32, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF9FB0A7),
    );
    // Collar stop
    canvas.drawRect(
      Rect.fromCenter(center: Offset(size.width * 0.24, cy), width: 10, height: 24),
      Paint()..color = AppColors.gold,
    );

    var x = size.width * 0.28;
    for (final p in plates.take(6)) {
      final h = 34.0 + (p / 25.0) * 52.0;
      final w = p >= 15 ? 16.0 : 12.0;
      final color = p >= 20
          ? AppColors.gold
          : (p >= 10 ? AppColors.forestGreen : AppColors.charcoalElevated);
      final border = p >= 20 ? AppColors.goldBright : AppColors.emerald;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, cy - h / 2, w, h),
        const Radius.circular(3),
      );
      canvas.drawRRect(rect, Paint()..color = color);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      x += w + 4;
    }
  }

  @override
  bool shouldRepaint(covariant _BarbellPainter oldDelegate) => true;
}

class _BodyFatEstimatorTool extends StatefulWidget {
  const _BodyFatEstimatorTool();

  @override
  State<_BodyFatEstimatorTool> createState() => _BodyFatEstimatorToolState();
}

class _BodyFatEstimatorToolState extends State<_BodyFatEstimatorTool> {
  double _heightCm = 175;
  double _weightKg = 76;
  double _waistCm = 82;
  double _neckCm = 38;

  @override
  Widget build(BuildContext context) {
    final bmi = _weightKg / math.pow(_heightCm / 100.0, 2);
    final diff = (_waistCm - _neckCm).clamp(10.0, 100.0);
    // Standard US Navy Male Body Fat Formula
    final bodyFat = (495.0 /
                (1.0324 -
                    0.19077 * (math.log(diff) / math.ln10) +
                    0.15456 * (math.log(_heightCm) / math.ln10)) -
            450.0)
        .clamp(4.0, 48.0);
    final leanMass = _weightKg * (1.0 - bodyFat / 100.0);

    final category = bodyFat < 14
        ? 'Athletic Lean'
        : (bodyFat < 20 ? 'Fit & Strong' : 'Average / Cut Friendly');

    return Column(
      children: [
        AthleticCard(
          gradient: AppColors.forestHeroGradient,
          borderColor: AppColors.forestGlow,
          child: Column(
            children: [
              const Text(
                'ESTIMATED BODY FAT',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: AppColors.emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${bodyFat.toStringAsFixed(1)}%',
                style: AppTypography.monoMetric(
                  fontSize: 38,
                  color: AppColors.gold,
                ),
              ),
              Text(
                category,
                style: AppTypography.displayTitle(
                  fontSize: 15,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: [
                  MetricPill(
                    label: 'LEAN MASS',
                    value: '${leanMass.toStringAsFixed(1)} kg',
                    accentColor: AppColors.emerald,
                  ),
                  MetricPill(
                    label: 'BMI',
                    value: bmi.toStringAsFixed(1),
                    accentColor: AppColors.goldBright,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AthleticCard(
          child: Column(
            children: [
              _SliderRow(
                label: 'Height',
                valueText: '${_heightCm.round()} cm',
                value: _heightCm,
                min: 145,
                max: 215,
                divisions: 70,
                color: AppColors.emerald,
                onChanged: (v) => setState(() => _heightCm = v),
              ),
              _SliderRow(
                label: 'Weight',
                valueText: '${_weightKg.toStringAsFixed(1)} kg',
                value: _weightKg,
                min: 45,
                max: 150,
                divisions: 105,
                color: AppColors.gold,
                onChanged: (v) => setState(() => _weightKg = v),
              ),
              _SliderRow(
                label: 'Waist (at navel)',
                valueText: '${_waistCm.round()} cm',
                value: _waistCm,
                min: 60,
                max: 135,
                divisions: 75,
                color: AppColors.goldBright,
                onChanged: (v) => setState(() => _waistCm = v),
              ),
              _SliderRow(
                label: 'Neck',
                valueText: '${_neckCm.round()} cm',
                value: _neckCm,
                min: 30,
                max: 52,
                divisions: 22,
                color: AppColors.emerald,
                onChanged: (v) => setState(() => _neckCm = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final Color color;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text(
              valueText,
              style: AppTypography.monoMetric(fontSize: 14, color: color),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: color,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
