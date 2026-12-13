import 'dart:math' as math;

import '../../../core/utils/pose_angle_math.dart';
import 'exercise_biomechanics.dart';

/// Biomechanical rep-phase state machine (`Ready` -> `Descending` -> `Peak` -> `Completed`)
/// with real-time posture fault detection and rolling accuracy scoring.
class RepStateMachine {
  RepStateMachine({
    required this.exerciseId,
    double smoothingAlpha = 0.45,
  }) : _angleSmoother = ExponentialAngleSmoother(alpha: smoothingAlpha);

  final String exerciseId;
  final ExponentialAngleSmoother _angleSmoother;

  RepPhase _phase = RepPhase.ready;
  int _repCount = 0;
  int _cleanReps = 0;
  bool _currentRepHadFault = false;
  double _minAngleInRep = 180.0;
  double _maxAngleInRep = 0.0;
  double _lastSmoothedAngle = 175.0;

  final Map<String, int> _issueFrequency = {};

  RepPhase get phase => _phase;
  int get repCount => _repCount;
  List<String> get recordedIssues => _issueFrequency.keys.toList();

  double get formAccuracyPercent {
    if (_repCount == 0) {
      return _currentRepHadFault ? 75.0 : 100.0;
    }
    return ((_cleanReps / _repCount) * 100.0).clamp(0.0, 100.0);
  }

  double get estimatedCaloriesBurned {
    final factor = switch (exerciseId) {
      'deadlift' => 0.52,
      'squat' => 0.45,
      'lunge' => 0.42,
      'pushup' => 0.38,
      'shoulder_press' => 0.34,
      'bicep_curl' => 0.25,
      _ => 0.35,
    };
    return double.parse((_repCount * factor).toStringAsFixed(1));
  }

  void reset() {
    _phase = RepPhase.ready;
    _repCount = 0;
    _cleanReps = 0;
    _currentRepHadFault = false;
    _minAngleInRep = 180.0;
    _maxAngleInRep = 0.0;
    _lastSmoothedAngle = 175.0;
    _issueFrequency.clear();
    _angleSmoother.reset();
  }

  FormEvaluation processFrame(PoseSnapshot pose) {
    final measurement = _extractJointMeasurement(pose);
    if (measurement == null) {
      return FormEvaluation(
        exerciseId: exerciseId,
        phase: _phase,
        repCount: _repCount,
        repJustCompleted: false,
        primaryAngleDegrees: _lastSmoothedAngle,
        formAccuracyPercent: formAccuracyPercent,
        flaggedJoints: const {},
        angleVertexJoint: _defaultVertexForExercise(),
        caloriesBurned: estimatedCaloriesBurned,
        alertMessage: 'Step back so full body joints are visible',
        hasAllLandmarks: false,
      );
    }

    final smoothedAngle = _angleSmoother.update(measurement.primaryAngle);
    _lastSmoothedAngle = smoothedAngle;

    var repJustCompleted = false;
    String? alert = measurement.formFaultMessage;
    final flagged = Set<JointRole>.from(measurement.flaggedJoints);

    if (alert != null) {
      _currentRepHadFault = true;
      _issueFrequency.update(alert, (v) => v + 1, ifAbsent: () => 1);
    }

    if (exerciseId == 'shoulder_press') {
      // Shoulder press cycles LOW (rack ~95 deg) -> HIGH (lockout ~165 deg) -> LOW.
      if (_phase == RepPhase.completed) {
        _phase = RepPhase.ready;
      }

      if (_phase == RepPhase.ready) {
        _currentRepHadFault = alert != null;
        _maxAngleInRep = smoothedAngle;
        if (smoothedAngle > 118.0) {
          _phase = RepPhase.descending;
        }
      } else if (_phase == RepPhase.descending) {
        _maxAngleInRep = math.max(_maxAngleInRep, smoothedAngle);
        if (smoothedAngle >= 160.0) {
          _phase = RepPhase.peak;
        } else if (smoothedAngle <= 104.0 && _maxAngleInRep < 152.0) {
          const incompleteMsg = 'Press all the way overhead to lockout';
          alert ??= incompleteMsg;
          _issueFrequency.update(incompleteMsg, (v) => v + 1, ifAbsent: () => 1);
          flagged.addAll([JointRole.leftElbow, JointRole.rightElbow]);
          _phase = RepPhase.ready;
        }
      } else if (_phase == RepPhase.peak) {
        if (smoothedAngle <= 108.0) {
          _phase = RepPhase.completed;
          _repCount++;
          if (!_currentRepHadFault) _cleanReps++;
          repJustCompleted = true;
          _currentRepHadFault = false;
        }
      }
    } else {
      // Squat, push-up, bicep curl, lunge cycle HIGH (extended) -> LOW (peak flexion) -> HIGH.
      final thresholds = _thresholdsForExercise(exerciseId);

      if (_phase == RepPhase.completed) {
        _phase = RepPhase.ready;
      }

      if (_phase == RepPhase.ready) {
        _currentRepHadFault = alert != null;
        _minAngleInRep = smoothedAngle;
        if (smoothedAngle < thresholds.enterDescendingBelow) {
          _phase = RepPhase.descending;
        }
      } else if (_phase == RepPhase.descending) {
        _minAngleInRep = math.min(_minAngleInRep, smoothedAngle);
        if (smoothedAngle <= thresholds.peakBelow) {
          _phase = RepPhase.peak;
        } else if (smoothedAngle >= thresholds.completeAbove) {
          final shallowMsg = thresholds.shallowRepCue;
          alert ??= shallowMsg;
          _issueFrequency.update(shallowMsg, (v) => v + 1, ifAbsent: () => 1);
          flagged.add(measurement.vertexJoint);
          _phase = RepPhase.ready;
        }
      } else if (_phase == RepPhase.peak) {
        if (smoothedAngle >= thresholds.completeAbove) {
          _phase = RepPhase.completed;
          _repCount++;
          if (!_currentRepHadFault) _cleanReps++;
          repJustCompleted = true;
          _currentRepHadFault = false;
        }
      }
    }

    return FormEvaluation(
      exerciseId: exerciseId,
      phase: _phase,
      repCount: _repCount,
      repJustCompleted: repJustCompleted,
      primaryAngleDegrees: double.parse(smoothedAngle.toStringAsFixed(1)),
      formAccuracyPercent: double.parse(formAccuracyPercent.toStringAsFixed(1)),
      flaggedJoints: flagged,
      angleVertexJoint: measurement.vertexJoint,
      caloriesBurned: estimatedCaloriesBurned,
      alertMessage: alert,
      hasAllLandmarks: true,
    );
  }

  _JointMeasurement? _extractJointMeasurement(PoseSnapshot pose) {
    switch (exerciseId) {
      case 'squat':
        return _measureSquat(pose);
      case 'pushup':
        return _measurePushup(pose);
      case 'bicep_curl':
        return _measureBicepCurl(pose);
      case 'lunge':
        return _measureLunge(pose);
      case 'shoulder_press':
        return _measureShoulderPress(pose);
      case 'deadlift':
        return _measureDeadlift(pose);
      default:
        return _measureSquat(pose);
    }
  }

  _JointMeasurement? _measureSquat(PoseSnapshot pose) {
    final useLeft = pose.preferLeftSide(
      const [
        JointRole.leftShoulder,
        JointRole.leftHip,
        JointRole.leftKnee,
        JointRole.leftAnkle,
      ],
      const [
        JointRole.rightShoulder,
        JointRole.rightHip,
        JointRole.rightKnee,
        JointRole.rightAnkle,
      ],
    );

    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;
    final kneeRole = useLeft ? JointRole.leftKnee : JointRole.rightKnee;
    final ankleRole = useLeft ? JointRole.leftAnkle : JointRole.rightAnkle;

    if (!pose.hasAll([hipRole, kneeRole, ankleRole])) return null;

    final kneeAngle = PoseAngleMath.calculateJointAngleDegrees(
      pose[hipRole]!,
      pose[kneeRole]!,
      pose[ankleRole]!,
    );

    String? fault;
    final flagged = <JointRole>{};
    if (pose.hasAll([shoulderRole, hipRole])) {
      final torsoTilt = PoseAngleMath.calculateVerticalTiltDegrees(
        pose[shoulderRole]!,
        pose[hipRole]!,
      );
      if (torsoTilt > 42.0) {
        fault = 'Keep your back straight';
        flagged.addAll([shoulderRole, hipRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: kneeAngle,
      vertexJoint: kneeRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  _JointMeasurement? _measurePushup(PoseSnapshot pose) {
    final useLeft = pose.preferLeftSide(
      const [
        JointRole.leftShoulder,
        JointRole.leftElbow,
        JointRole.leftWrist,
      ],
      const [
        JointRole.rightShoulder,
        JointRole.rightElbow,
        JointRole.rightWrist,
      ],
    );

    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final elbowRole = useLeft ? JointRole.leftElbow : JointRole.rightElbow;
    final wristRole = useLeft ? JointRole.leftWrist : JointRole.rightWrist;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;
    final ankleRole = useLeft ? JointRole.leftAnkle : JointRole.rightAnkle;

    if (!pose.hasAll([shoulderRole, elbowRole, wristRole])) return null;

    final elbowAngle = PoseAngleMath.calculateJointAngleDegrees(
      pose[shoulderRole]!,
      pose[elbowRole]!,
      pose[wristRole]!,
    );

    String? fault;
    final flagged = <JointRole>{};

    if (pose.hasAll([shoulderRole, hipRole, ankleRole])) {
      final plankAngle = PoseAngleMath.calculateJointAngleDegrees(
        pose[shoulderRole]!,
        pose[hipRole]!,
        pose[ankleRole]!,
      );
      if (plankAngle < 150.0) {
        fault = 'Keep your back straight';
        flagged.addAll([hipRole, shoulderRole]);
      }
    }

    if (fault == null && pose.hasAll([elbowRole, shoulderRole, hipRole])) {
      final flareAngle = PoseAngleMath.calculateJointAngleDegrees(
        pose[elbowRole]!,
        pose[shoulderRole]!,
        pose[hipRole]!,
      );
      if (elbowAngle < 130.0 && flareAngle > 72.0) {
        fault = 'Don\'t flare elbows';
        flagged.addAll([elbowRole, shoulderRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: elbowAngle,
      vertexJoint: elbowRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  _JointMeasurement? _measureBicepCurl(PoseSnapshot pose) {
    final useLeft = pose.preferLeftSide(
      const [
        JointRole.leftShoulder,
        JointRole.leftElbow,
        JointRole.leftWrist,
      ],
      const [
        JointRole.rightShoulder,
        JointRole.rightElbow,
        JointRole.rightWrist,
      ],
    );

    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final elbowRole = useLeft ? JointRole.leftElbow : JointRole.rightElbow;
    final wristRole = useLeft ? JointRole.leftWrist : JointRole.rightWrist;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;

    if (!pose.hasAll([shoulderRole, elbowRole, wristRole])) return null;

    final elbowAngle = PoseAngleMath.calculateJointAngleDegrees(
      pose[shoulderRole]!,
      pose[elbowRole]!,
      pose[wristRole]!,
    );

    String? fault;
    final flagged = <JointRole>{};
    if (pose.hasAll([shoulderRole, hipRole])) {
      final torsoLen =
          PoseAngleMath.calculateDistance(pose[shoulderRole]!, pose[hipRole]!);
      final elbowSwing = (pose[elbowRole]!.x - pose[shoulderRole]!.x).abs();
      final torsoLean = PoseAngleMath.calculateVerticalTiltDegrees(
        pose[shoulderRole]!,
        pose[hipRole]!,
      );
      if (torsoLen > 0 && (elbowSwing > torsoLen * 0.38 || torsoLean > 20.0)) {
        fault = 'Pin elbows to your sides';
        flagged.addAll([elbowRole, shoulderRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: elbowAngle,
      vertexJoint: elbowRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  _JointMeasurement? _measureLunge(PoseSnapshot pose) {
    final leftReady = pose.hasAll(
      const [JointRole.leftHip, JointRole.leftKnee, JointRole.leftAnkle],
    );
    final rightReady = pose.hasAll(
      const [JointRole.rightHip, JointRole.rightKnee, JointRole.rightAnkle],
    );
    if (!leftReady && !rightReady) return null;

    final leftAngle = leftReady
        ? PoseAngleMath.calculateJointAngleDegrees(
            pose[JointRole.leftHip]!,
            pose[JointRole.leftKnee]!,
            pose[JointRole.leftAnkle]!,
          )
        : 180.0;
    final rightAngle = rightReady
        ? PoseAngleMath.calculateJointAngleDegrees(
            pose[JointRole.rightHip]!,
            pose[JointRole.rightKnee]!,
            pose[JointRole.rightAnkle]!,
          )
        : 180.0;

    final useLeft = leftAngle <= rightAngle;
    final kneeAngle = useLeft ? leftAngle : rightAngle;
    final kneeRole = useLeft ? JointRole.leftKnee : JointRole.rightKnee;
    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;

    String? fault;
    final flagged = <JointRole>{};
    if (pose.hasAll([shoulderRole, hipRole])) {
      final tilt = PoseAngleMath.calculateVerticalTiltDegrees(
        pose[shoulderRole]!,
        pose[hipRole]!,
      );
      if (tilt > 26.0) {
        fault = 'Keep your back straight';
        flagged.addAll([shoulderRole, hipRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: kneeAngle,
      vertexJoint: kneeRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  _JointMeasurement? _measureShoulderPress(PoseSnapshot pose) {
    final useLeft = pose.preferLeftSide(
      const [
        JointRole.leftShoulder,
        JointRole.leftElbow,
        JointRole.leftWrist,
      ],
      const [
        JointRole.rightShoulder,
        JointRole.rightElbow,
        JointRole.rightWrist,
      ],
    );

    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final elbowRole = useLeft ? JointRole.leftElbow : JointRole.rightElbow;
    final wristRole = useLeft ? JointRole.leftWrist : JointRole.rightWrist;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;

    if (!pose.hasAll([shoulderRole, elbowRole, wristRole])) return null;

    final elbowAngle = PoseAngleMath.calculateJointAngleDegrees(
      pose[shoulderRole]!,
      pose[elbowRole]!,
      pose[wristRole]!,
    );

    String? fault;
    final flagged = <JointRole>{};
    if (pose.hasAll([shoulderRole, hipRole])) {
      final tilt = PoseAngleMath.calculateVerticalTiltDegrees(
        pose[shoulderRole]!,
        pose[hipRole]!,
      );
      if (tilt > 20.0) {
        fault = 'Keep your back straight';
        flagged.addAll([shoulderRole, hipRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: elbowAngle,
      vertexJoint: elbowRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  _JointMeasurement? _measureDeadlift(PoseSnapshot pose) {
    final useLeft = pose.preferLeftSide(
      const [
        JointRole.leftShoulder,
        JointRole.leftHip,
        JointRole.leftKnee,
      ],
      const [
        JointRole.rightShoulder,
        JointRole.rightHip,
        JointRole.rightKnee,
      ],
    );

    final shoulderRole =
        useLeft ? JointRole.leftShoulder : JointRole.rightShoulder;
    final hipRole = useLeft ? JointRole.leftHip : JointRole.rightHip;
    final kneeRole = useLeft ? JointRole.leftKnee : JointRole.rightKnee;
    final ankleRole = useLeft ? JointRole.leftAnkle : JointRole.rightAnkle;

    if (!pose.hasAll([shoulderRole, hipRole, kneeRole])) return null;

    final hipAngle = PoseAngleMath.calculateJointAngleDegrees(
      pose[shoulderRole]!,
      pose[hipRole]!,
      pose[kneeRole]!,
    );

    String? fault;
    final flagged = <JointRole>{};
    if (pose.hasAll([kneeRole, ankleRole])) {
      final kneeAngle = PoseAngleMath.calculateJointAngleDegrees(
        pose[hipRole]!,
        pose[kneeRole]!,
        pose[ankleRole]!,
      );
      if (kneeAngle < 120.0) {
        fault = 'Push hips back instead of squatting';
        flagged.addAll([hipRole, kneeRole]);
      }
    }

    return _JointMeasurement(
      primaryAngle: hipAngle,
      vertexJoint: hipRole,
      formFaultMessage: fault,
      flaggedJoints: flagged,
    );
  }

  JointRole _defaultVertexForExercise() {
    return switch (exerciseId) {
      'squat' || 'lunge' => JointRole.leftKnee,
      'deadlift' => JointRole.leftHip,
      _ => JointRole.leftElbow,
    };
  }

  _RepThresholds _thresholdsForExercise(String id) {
    return switch (id) {
      'squat' => const _RepThresholds(
          enterDescendingBelow: 142.0,
          peakBelow: 100.0,
          completeAbove: 150.0,
          shallowRepCue: 'Lower hips to 90 degrees',
        ),
      'pushup' => const _RepThresholds(
          enterDescendingBelow: 138.0,
          peakBelow: 95.0,
          completeAbove: 150.0,
          shallowRepCue: 'Lower chest closer to floor',
        ),
      'bicep_curl' => const _RepThresholds(
          enterDescendingBelow: 128.0,
          peakBelow: 58.0,
          completeAbove: 140.0,
          shallowRepCue: 'Curl all the way up for full squeeze',
        ),
      'lunge' => const _RepThresholds(
          enterDescendingBelow: 136.0,
          peakBelow: 102.0,
          completeAbove: 148.0,
          shallowRepCue: 'Lower back knee toward 90 degrees',
        ),
      'deadlift' => const _RepThresholds(
          enterDescendingBelow: 148.0,
          peakBelow: 108.0,
          completeAbove: 162.0,
          shallowRepCue: 'Hinge hips deeper until hamstrings stretch',
        ),
      _ => const _RepThresholds(
          enterDescendingBelow: 142.0,
          peakBelow: 100.0,
          completeAbove: 150.0,
          shallowRepCue: 'Complete full range of motion',
        ),
    };
  }
}

class _JointMeasurement {
  const _JointMeasurement({
    required this.primaryAngle,
    required this.vertexJoint,
    required this.flaggedJoints,
    this.formFaultMessage,
  });

  final double primaryAngle;
  final JointRole vertexJoint;
  final Set<JointRole> flaggedJoints;
  final String? formFaultMessage;
}

class _RepThresholds {
  const _RepThresholds({
    required this.enterDescendingBelow,
    required this.peakBelow,
    required this.completeAbove,
    required this.shallowRepCue,
  });

  final double enterDescendingBelow;
  final double peakBelow;
  final double completeAbove;
  final String shallowRepCue;
}
