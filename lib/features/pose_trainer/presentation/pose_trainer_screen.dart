import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/core_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/pose_angle_math.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../../workouts_3d/data/exercise_media_repository.dart';
import '../data/pose_mlkit_adapter.dart';
import '../domain/exercise_biomechanics.dart';
import '../domain/pose_session_models.dart';
import '../domain/rep_state_machine.dart';
import 'pose_skeleton_painter.dart';
import 'set_summary_sheet.dart';

class PoseTrainerScreen extends ConsumerStatefulWidget {
  const PoseTrainerScreen({
    super.key,
    required this.initialExerciseId,
  });

  final String initialExerciseId;

  @override
  ConsumerState<PoseTrainerScreen> createState() => _PoseTrainerScreenState();
}

class _PoseTrainerScreenState extends ConsumerState<PoseTrainerScreen> {
  late String _exerciseId = widget.initialExerciseId;
  late RepStateMachine _machine = RepStateMachine(exerciseId: _exerciseId);

  CameraController? _cameraController;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _cameraReady = false;
  String? _cameraFallbackReason;

  PoseDetector? _poseDetector;
  bool _processingFrame = false;

  PoseSnapshot? _latestSnapshot;
  FormEvaluation? _evaluation;
  Size _sensorSize = const Size(720, 1280);
  InputImageRotation _sensorRotation = InputImageRotation.rotation90deg;

  int _elapsedSeconds = 0;
  int _targetReps = 12;
  bool _voiceMuted = false;
  Timer? _clockTimer;
  Timer? _simTimer;
  bool _isSimulating = false;
  double _simPhase = 0;

  @override
  void initState() {
    super.initState();
    _initPoseDetector();
    unawaited(_initCamera());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  void _initPoseDetector() {
    if (kIsWeb) return;
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );
  }

  Future<void> _initCamera() async {
    if (kIsWeb) {
      setState(() {
        _cameraFallbackReason =
            'Live camera tracking works on Android & iPhone. Tap below to preview with the Simulated Pose Demo.';
      });
      return;
    }

    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _cameraFallbackReason =
              'Camera access is disabled. Enable camera permission or preview with Simulated Pose Mode.';
        });
        return;
      }

      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraFallbackReason =
              'No camera detected on this device. Start the Simulated Pose Demo below to test rep counting.';
        });
        return;
      }

      final frontIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _cameraIndex = frontIndex >= 0 ? frontIndex : 0;
      await _startCameraAt(_cameraIndex);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraFallbackReason =
            'Camera unavailable ($error). Start the Simulated Pose Demo below.';
      });
    }
  }

  Future<void> _startCameraAt(int index) async {
    await _cameraController?.stopImageStream().catchError((_) {});
    await _cameraController?.dispose();

    final desc = _cameras[index];
    final controller = CameraController(
      desc,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }

    _cameraController = controller;
    _cameraReady = true;
    _cameraFallbackReason = null;
    setState(() {});

    await controller.startImageStream(_onCameraFrame);
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    if (_processingFrame || _poseDetector == null || _cameraController == null) {
      return;
    }
    _processingFrame = true;

    try {
      final frame = PoseMlkitAdapter.toInputImage(image, _cameraController!);
      if (frame == null) return;

      final poses = await _poseDetector!.processImage(frame.inputImage);
      if (!mounted || poses.isEmpty) return;

      final snapshot = PoseMlkitAdapter.fromMlkitPose(poses.first);
      _applySnapshot(
        snapshot,
        sensorSize: frame.imageSize,
        rotation: frame.rotation,
      );
    } catch (error) {
      debugPrint('Pose frame processing skipped: $error');
    } finally {
      _processingFrame = false;
    }
  }

  void _applySnapshot(
    PoseSnapshot snapshot, {
    required Size sensorSize,
    required InputImageRotation rotation,
  }) {
    final eval = _machine.processFrame(snapshot);
    final tts = ref.read(ttsServiceProvider);

    if (!_voiceMuted) {
      if (eval.repJustCompleted) {
        AppHaptics.light();
        unawaited(tts.speakCue('Rep ${eval.repCount}', force: true));
      } else if (eval.alertMessage != null && eval.hasAllLandmarks) {
        unawaited(tts.speakCue(eval.alertMessage!));
      }
    }

    if (!mounted) return;
    setState(() {
      _latestSnapshot = snapshot;
      _evaluation = eval;
      _sensorSize = sensorSize;
      _sensorRotation = rotation;
    });
  }

  void _switchExercise(String newId) {
    AppHaptics.selection();
    setState(() {
      _exerciseId = newId;
      _machine = RepStateMachine(exerciseId: newId);
      _evaluation = null;
      _elapsedSeconds = 0;
    });
  }

  void _toggleVoice() {
    AppHaptics.selection();
    setState(() => _voiceMuted = !_voiceMuted);
    ref.read(ttsServiceProvider).setMuted(_voiceMuted);
  }

  void _toggleSimulation() {
    AppHaptics.medium();
    if (_isSimulating) {
      _simTimer?.cancel();
      setState(() => _isSimulating = false);
      return;
    }

    setState(() => _isSimulating = true);
    _simTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      _simPhase += 0.28;
      final cycle = (1 - (_simPhase % 2 - 1).abs());
      final snap = _buildSyntheticPose(cycle);
      _applySnapshot(
        snap,
        sensorSize: const Size(720, 1280),
        rotation: InputImageRotation.rotation0deg,
      );
    });
  }

  PoseSnapshot _buildSyntheticPose(double depth01) {
    final isPress = _exerciseId == 'shoulder_press';
    final isDeadlift = _exerciseId == 'deadlift';
    final kneeBendY = (isPress || isDeadlift) ? 0.0 : depth01 * 130;
    final hipY = 640 + kneeBendY;
    final shoulderY = isDeadlift
        ? 390 + (depth01 * 185)
        : 390 + kneeBendY;
    final shoulderXOffset = isDeadlift ? depth01 * 80 : 0.0;
    final elbowFlex = depth01 * 120;

    return PoseSnapshot(
      joints: {
        JointRole.leftShoulder: PosePoint2D(
          x: 280 + shoulderXOffset,
          y: shoulderY,
        ),
        JointRole.rightShoulder: PosePoint2D(
          x: 440 + shoulderXOffset,
          y: shoulderY,
        ),
        JointRole.leftElbow: isPress
            ? PosePoint2D(
                x: 215 + (depth01 * 45),
                y: shoulderY - (depth01 * 110),
              )
            : PosePoint2D(
                x: 240 + shoulderXOffset,
                y: shoulderY + 120 - (elbowFlex * 0.25),
              ),
        JointRole.rightElbow: isPress
            ? PosePoint2D(
                x: 505 - (depth01 * 45),
                y: shoulderY - (depth01 * 110),
              )
            : PosePoint2D(
                x: 480 + shoulderXOffset,
                y: shoulderY + 120 - (elbowFlex * 0.25),
              ),
        JointRole.leftWrist: isPress
            ? PosePoint2D(
                x: 215 + (depth01 * 20),
                y: shoulderY - 90 - (depth01 * 135),
              )
            : PosePoint2D(
                x: 240 + shoulderXOffset,
                y: shoulderY + 230 - (elbowFlex * 1.4),
              ),
        JointRole.rightWrist: isPress
            ? PosePoint2D(
                x: 505 - (depth01 * 20),
                y: shoulderY - 90 - (depth01 * 135),
              )
            : PosePoint2D(
                x: 480 + shoulderXOffset,
                y: shoulderY + 230 - (elbowFlex * 1.4),
              ),
        JointRole.leftHip: PosePoint2D(x: 300 - (isDeadlift ? depth01 * 70 : 0), y: hipY),
        JointRole.rightHip: PosePoint2D(x: 420 - (isDeadlift ? depth01 * 70 : 0), y: hipY),
        JointRole.leftKnee: PosePoint2D(
          x: 285 - (depth01 * (isDeadlift ? 5 : 45)),
          y: 860 - (depth01 * (isDeadlift ? 5 : 30)),
        ),
        JointRole.rightKnee: PosePoint2D(
          x: 435 + (depth01 * (isDeadlift ? 5 : 45)),
          y: 860 - (depth01 * (isDeadlift ? 5 : 30)),
        ),
        JointRole.leftAnkle: const PosePoint2D(x: 295, y: 1090),
        JointRole.rightAnkle: const PosePoint2D(x: 425, y: 1090),
      },
    );
  }

  Future<void> _finishSet() async {
    _simTimer?.cancel();
    _clockTimer?.cancel();
    AppHaptics.medium();

    final catalog =
        ref.read(exerciseMediaRepositoryProvider).getById(_exerciseId);
    final summary = WorkoutSetSummary(
      id: const Uuid().v4(),
      exerciseId: _exerciseId,
      exerciseName: catalog.name,
      reps: _machine.repCount,
      targetReps: _targetReps,
      formAccuracyPercent: _machine.formAccuracyPercent,
      caloriesBurned: _machine.estimatedCaloriesBurned,
      durationSeconds: _elapsedSeconds,
      formIssues: _machine.recordedIssues,
      completedAt: DateTime.now(),
    );

    await ref
        .read(dashboardControllerProvider.notifier)
        .recordWorkoutSession(summary);

    if (!mounted) return;
    await showSetSummarySheet(context, summary: summary);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _clockTimer?.cancel();
    final cc = _cameraController;
    if (cc != null) {
      unawaited(cc.dispose());
    }
    final pd = _poseDetector;
    if (pd != null) {
      unawaited(pd.close());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracked =
        ref.watch(exerciseMediaRepositoryProvider).getPoseTrackedExercises();
    final eval = _evaluation;
    final hasAlert = eval?.alertMessage != null && (eval?.hasAllLandmarks ?? false);
    final isFront = _cameras.isNotEmpty &&
        _cameras[_cameraIndex].lensDirection == CameraLensDirection.front;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_cameraReady && _cameraController != null)
            CameraPreview(_cameraController!)
          else
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.forestHeroGradient,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.accessibility_new_rounded,
                    size: 64,
                    color: AppColors.gold,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _cameraFallbackReason ?? 'Starting AI Camera Coach...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton.icon(
                    onPressed: _toggleSimulation,
                    icon: Icon(
                      _isSimulating
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _isSimulating
                          ? 'Stop Pose Demo'
                          : 'Start Pose Demo',
                    ),
                  ),
                ],
              ),
            ),

          IgnorePointer(
            child: CustomPaint(
              painter: PoseSkeletonPainter(
                snapshot: _latestSnapshot,
                imageSize: _sensorSize,
                rotation: _sensorRotation,
                mirrorHorizontally: _cameraReady && isFront,
                flaggedJoints: eval?.flaggedJoints ?? const {},
                angleVertexJoint:
                    eval?.angleVertexJoint ?? JointRole.leftKnee,
                primaryAngleDegrees: eval?.primaryAngleDegrees ?? 175,
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.glassOverlay,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: tracked.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final item = tracked[index];
                              final selected = item.id == _exerciseId;
                              return ChoiceChip(
                                label: Text(
                                  item.name.split(' ').last,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AppColors.obsidian
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppColors.gold,
                                backgroundColor: AppColors.glassOverlay,
                                onSelected: (_) => _switchExercise(item.id),
                              );
                            },
                          ),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: _voiceMuted ? 'Unmute voice' : 'Mute voice',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.glassOverlay,
                        ),
                        onPressed: _toggleVoice,
                        icon: Icon(
                          _voiceMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: _voiceMuted
                              ? AppColors.textMuted
                              : AppColors.emerald,
                        ),
                      ),
                      if (_cameras.length > 1)
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.glassOverlay,
                          ),
                          onPressed: () async {
                            final next = (_cameraIndex + 1) % _cameras.length;
                            _cameraIndex = next;
                            await _startCameraAt(next);
                          },
                          icon: const Icon(Icons.cameraswitch_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  GlassmorphicContainer(
                    borderColor: AppColors.forestGlow,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'REPS',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${_machine.repCount} / $_targetReps',
                              style: AppTypography.monoMetric(
                                fontSize: 28,
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Text(
                              'PHASE',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              (eval?.phase ?? RepPhase.ready).label.toUpperCase(),
                              style: AppTypography.displayTitle(
                                fontSize: 15,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'FORM / TIME',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${_machine.formAccuracyPercent.round()}% • ${AppFormatters.formatDurationSeconds(_elapsedSeconds)}',
                              style: AppTypography.monoMetric(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (eval?.alertMessage != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    GlassmorphicContainer(
                      borderColor: hasAlert
                          ? AppColors.coralRed
                          : AppColors.emerald,
                      backgroundColor: hasAlert
                          ? AppColors.coralRed.withValues(alpha: 0.25)
                          : AppColors.glassOverlay,
                      child: Row(
                        children: [
                          Icon(
                            hasAlert
                                ? Icons.warning_amber_rounded
                                : Icons.info_outline_rounded,
                            color: hasAlert
                                ? AppColors.coralRed
                                : AppColors.emerald,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              eval!.alertMessage!,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: hasAlert
                                    ? AppColors.coralRed
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),

                  GlassmorphicContainer(
                    borderColor: AppColors.forestGlow,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Rep Goal:',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Wrap(
                              spacing: 6,
                              children: [8, 10, 12, 15].map((r) {
                                final sel = r == _targetReps;
                                return GestureDetector(
                                  onTap: () => setState(() => _targetReps = r),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? AppColors.gold
                                          : AppColors.charcoalElevated,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$r',
                                      style: AppTypography.monoMetric(
                                        fontSize: 12,
                                        color: sel
                                            ? AppColors.obsidian
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            if (_cameraReady)
                              OutlinedButton(
                                onPressed: _toggleSimulation,
                                child: Text(_isSimulating ? 'Stop Sim' : 'Demo'),
                              ),
                            if (_cameraReady) const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _finishSet,
                                icon: const Icon(Icons.flag_rounded),
                                label: const Text('Finish Set & Save'),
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
          ),
        ],
      ),
    );
  }
}
