import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/formatters.dart';
import '../../ai_coach/domain/workout_plan.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/exercise_media_repository.dart';
import '../domain/workout_session_models.dart';
import 'motion_video_player.dart';

class _SetLogEntry {
  _SetLogEntry({required this.weightKg, required this.reps});
  double weightKg;
  int reps;
  bool completed = false;
}

/// Guided full workout player with animated video demos, set/weight logging,
/// automatic rest countdown timer, and optional AI Camera form checking.
class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({
    super.key,
    required this.title,
    required this.focus,
    required this.exercises,
  });

  final String title;
  final String focus;
  final List<PlannedExercise> exercises;

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  late final List<List<_SetLogEntry>> _setLogs;
  int _currentExerciseIndex = 0;
  bool _showDemoVideo = true;

  int _elapsedSeconds = 0;
  Timer? _sessionClock;

  int _restRemainingSeconds = 0;
  int _restTotalSeconds = 60;
  Timer? _restTimer;

  @override
  void initState() {
    super.initState();
    _setLogs = widget.exercises.map((ex) {
      final defaultWeight = (ex.exerciseId == 'pushup' ||
              ex.exerciseId == 'plank' ||
              ex.exerciseId == 'pullup' ||
              ex.exerciseId == 'glute_bridge')
          ? 0.0
          : 20.0;
      return List.generate(
        ex.sets,
        (_) => _SetLogEntry(weightKg: defaultWeight, reps: ex.reps),
      );
    }).toList();

    _sessionClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _sessionClock?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  void _startRestTimer(int seconds) {
    _restTimer?.cancel();
    setState(() {
      _restTotalSeconds = seconds;
      _restRemainingSeconds = seconds;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_restRemainingSeconds <= 1) {
        timer.cancel();
        AppHaptics.medium();
        setState(() => _restRemainingSeconds = 0);
      } else {
        setState(() => _restRemainingSeconds--);
      }
    });
  }

  void _toggleSet(int exIdx, int setIdx) {
    AppHaptics.medium();
    final setEntry = _setLogs[exIdx][setIdx];
    setState(() {
      setEntry.completed = !setEntry.completed;
    });
    if (setEntry.completed) {
      _startRestTimer(widget.exercises[exIdx].restSeconds);
    }
  }

  int get _completedSetsCount => _setLogs.fold<int>(
        0,
        (sum, list) => sum + list.where((s) => s.completed).length,
      );

  int get _totalSetsCount =>
      _setLogs.fold<int>(0, (sum, list) => sum + list.length);

  double get _totalVolumeKg {
    var vol = 0.0;
    for (final list in _setLogs) {
      for (final s in list) {
        if (s.completed) {
          vol += (s.weightKg > 0 ? s.weightKg : 1.0) * s.reps;
        }
      }
    }
    return vol;
  }

  int get _totalRepsCompleted {
    var reps = 0;
    for (final list in _setLogs) {
      for (final s in list) {
        if (s.completed) reps += s.reps;
      }
    }
    return reps;
  }

  Future<void> _finishWorkout() async {
    _sessionClock?.cancel();
    _restTimer?.cancel();
    AppHaptics.medium();

    final completedSets = _completedSetsCount;
    final totalReps = _totalRepsCompleted;
    final volume = _totalVolumeKg;
    final calories = double.parse(
      (totalReps * 0.42 + (_elapsedSeconds / 60.0) * 4.5).toStringAsFixed(1),
    );

    final log = CompletedWorkoutLog(
      id: const Uuid().v4(),
      title: widget.title,
      focus: widget.focus,
      durationSeconds: _elapsedSeconds,
      totalSets: completedSets,
      totalReps: totalReps,
      totalVolumeKg: double.parse(volume.toStringAsFixed(1)),
      caloriesBurned: calories,
      exerciseIds: widget.exercises.map((e) => e.exerciseId).toList(),
      completedAt: DateTime.now(),
    );

    await ref
        .read(dashboardControllerProvider.notifier)
        .saveCompletedWorkout(log);

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _WorkoutCompleteSheet(log: log),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currentEx = widget.exercises[_currentExerciseIndex];
    final catalogItem =
        ref.watch(exerciseMediaRepositoryProvider).getById(currentEx.exerciseId);
    final currentSets = _setLogs[_currentExerciseIndex];
    final progress = _totalSetsCount == 0
        ? 0.0
        : (_completedSetsCount / _totalSetsCount).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: AppTypography.displayTitle(fontSize: 17)),
            Text(
              '${AppFormatters.formatDurationSeconds(_elapsedSeconds)} • $_completedSetsCount/$_totalSetsCount sets done',
              style: AppTypography.monoMetric(
                fontSize: 11,
                color: AppColors.emerald,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _finishWorkout,
            child: const Text(
              'Finish',
              style: TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: AppColors.charcoalElevated,
              color: AppColors.gold,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // Exercise step switcher
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.exercises.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final ex = widget.exercises[idx];
                        final selected = idx == _currentExerciseIndex;
                        final allDone = _setLogs[idx].every((s) => s.completed);
                        return ChoiceChip(
                          label: Text(
                            '${idx + 1}. ${ex.name.split(' ').take(2).join(' ')}',
                          ),
                          selected: selected,
                          selectedColor: AppColors.gold,
                          backgroundColor: allDone
                              ? AppColors.forestGreen
                              : AppColors.charcoalElevated,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.obsidian
                                : AppColors.textPrimary,
                          ),
                          onSelected: (_) {
                            AppHaptics.selection();
                            setState(() => _currentExerciseIndex = idx);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Collapsible Animated Demo Video
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          currentEx.name,
                          style: AppTypography.displayTitle(fontSize: 20),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _showDemoVideo = !_showDemoVideo),
                        icon: Icon(
                          _showDemoVideo
                              ? Icons.visibility_off_outlined
                              : Icons.play_circle_outline_rounded,
                          size: 18,
                          color: AppColors.emerald,
                        ),
                        label: Text(
                          _showDemoVideo ? 'Hide Video' : 'Show Video',
                          style: const TextStyle(color: AppColors.emerald),
                        ),
                      ),
                    ],
                  ),
                  if (_showDemoVideo) ...[
                    SizedBox(
                      height: 215,
                      child: MotionVideoPlayer(exercise: catalogItem),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],

                  // Coach Note + AI Camera Button
                  AthleticCard(
                    gradient: AppColors.forestHeroGradient,
                    borderColor: AppColors.forestGlow,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            currentEx.notes,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (currentEx.supportsPoseTracking) ...[
                          const SizedBox(width: AppSpacing.sm),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            onPressed: () => unawaited(
                              context.push('/pose-trainer/${currentEx.exerciseId}'),
                            ),
                            icon: const Icon(Icons.videocam_rounded, size: 18),
                            label: const Text('AI Cam'),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Rest Timer Banner when active
                  if (_restRemainingSeconds > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    AthleticCard(
                      borderColor: AppColors.gold,
                      glowColor: AppColors.gold,
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 52,
                                height: 52,
                                child: CircularProgressIndicator(
                                  value: _restTotalSeconds > 0
                                      ? _restRemainingSeconds / _restTotalSeconds
                                      : 0,
                                  strokeWidth: 4,
                                  backgroundColor: AppColors.charcoalElevated,
                                  color: AppColors.gold,
                                ),
                              ),
                              Text(
                                '${_restRemainingSeconds}s',
                                style: AppTypography.monoMetric(
                                  fontSize: 13,
                                  color: AppColors.gold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rest Timer Active',
                                  style: AppTypography.displayTitle(
                                    fontSize: 15,
                                    color: AppColors.gold,
                                  ),
                                ),
                                const Text(
                                  'Catch your breath before the next set',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _restRemainingSeconds += 15,
                            ),
                            child: const Text('+15s'),
                          ),
                          TextButton(
                            onPressed: () {
                              _restTimer?.cancel();
                              setState(() => _restRemainingSeconds = 0);
                            },
                            child: const Text(
                              'Skip',
                              style: TextStyle(color: AppColors.emerald),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(title: 'Track Your Sets'),
                  const SizedBox(height: AppSpacing.xs),

                  for (var sIdx = 0; sIdx < currentSets.length; sIdx++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: _SetTrackerRow(
                        setNumber: sIdx + 1,
                        entry: currentSets[sIdx],
                        onWeightDelta: (delta) {
                          AppHaptics.selection();
                          setState(() {
                            currentSets[sIdx].weightKg =
                                (currentSets[sIdx].weightKg + delta)
                                    .clamp(0.0, 300.0);
                          });
                        },
                        onRepsDelta: (delta) {
                          AppHaptics.selection();
                          setState(() {
                            currentSets[sIdx].reps =
                                (currentSets[sIdx].reps + delta).clamp(1, 100);
                          });
                        },
                        onToggleComplete: () =>
                            _toggleSet(_currentExerciseIndex, sIdx),
                      ),
                    ),

                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      if (_currentExerciseIndex < widget.exercises.length - 1)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              AppHaptics.selection();
                              setState(() => _currentExerciseIndex++);
                            },
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('Next Exercise'),
                          ),
                        )
                      else
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _finishWorkout,
                            icon: const Icon(Icons.flag_rounded),
                            label: const Text('Finish & Save Workout'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetTrackerRow extends StatelessWidget {
  const _SetTrackerRow({
    required this.setNumber,
    required this.entry,
    required this.onWeightDelta,
    required this.onRepsDelta,
    required this.onToggleComplete,
  });

  final int setNumber;
  final _SetLogEntry entry;
  final ValueChanged<double> onWeightDelta;
  final ValueChanged<int> onRepsDelta;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    return AthleticCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderColor: entry.completed
          ? AppColors.emerald
          : AppColors.borderTranslucent,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: entry.completed
                  ? AppColors.emerald
                  : AppColors.charcoalElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              '$setNumber',
              style: AppTypography.monoMetric(
                fontSize: 13,
                color: entry.completed
                    ? AppColors.obsidian
                    : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _MiniCounter(
                  label: 'WEIGHT',
                  value: entry.weightKg == 0
                      ? 'BW'
                      : '${entry.weightKg.toStringAsFixed(0)}kg',
                  onMinus: () => onWeightDelta(-2.5),
                  onPlus: () => onWeightDelta(2.5),
                ),
                _MiniCounter(
                  label: 'REPS',
                  value: '${entry.reps}',
                  onMinus: () => onRepsDelta(-1),
                  onPlus: () => onRepsDelta(1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: entry.completed
                  ? AppColors.emerald
                  : AppColors.charcoalElevated,
              foregroundColor:
                  entry.completed ? AppColors.obsidian : AppColors.gold,
            ),
            onPressed: onToggleComplete,
            icon: Icon(
              entry.completed ? Icons.check_rounded : Icons.check_box_outline_blank_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCounter extends StatelessWidget {
  const _MiniCounter({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onMinus,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.remove_circle_outline, size: 18),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                value,
                style: AppTypography.monoMetric(
                  fontSize: 13,
                  color: AppColors.gold,
                ),
              ),
            ),
            InkWell(
              onTap: onPlus,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.add_circle_outline, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WorkoutCompleteSheet extends StatelessWidget {
  const _WorkoutCompleteSheet({required this.log});
  final CompletedWorkoutLog log;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Lottie.asset(
                'assets/animations/trophy_burst.json',
                repeat: false,
              ),
            ),
            Text(
              'Workout Complete!',
              style: AppTypography.displayTitle(
                fontSize: 22,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              log.title,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.center,
              children: [
                MetricPill(
                  label: 'SETS',
                  value: '${log.totalSets}',
                  accentColor: AppColors.gold,
                ),
                MetricPill(
                  label: 'REPS',
                  value: '${log.totalReps}',
                  accentColor: AppColors.emerald,
                ),
                MetricPill(
                  label: 'VOLUME',
                  value: '${log.totalVolumeKg.round()} kg',
                  accentColor: AppColors.goldBright,
                ),
                MetricPill(
                  label: 'BURNED',
                  value: '${log.caloriesBurned.round()} kcal',
                  accentColor: AppColors.amber,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Save & Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
