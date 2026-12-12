import '../../../core/utils/pose_angle_math.dart';

enum RepPhase {
  ready('Ready'),
  descending('Descending'),
  peak('Peak'),
  completed('Completed');

  const RepPhase(this.label);
  final String label;
}

enum JointRole {
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
}

class PoseSnapshot {
  const PoseSnapshot({required this.joints});

  final Map<JointRole, PosePoint2D> joints;

  PosePoint2D? operator [](JointRole role) => joints[role];

  bool hasAll(List<JointRole> roles) {
    for (final r in roles) {
      final point = joints[r];
      if (point == null || !point.isReliable) return false;
    }
    return true;
  }

  /// Picks whichever side (left vs right) has higher combined landmark confidence.
  bool preferLeftSide(
    List<JointRole> leftRoles,
    List<JointRole> rightRoles,
  ) {
    final leftScore = leftRoles.fold<double>(
      0,
      (sum, r) => sum + (joints[r]?.likelihood ?? 0),
    );
    final rightScore = rightRoles.fold<double>(
      0,
      (sum, r) => sum + (joints[r]?.likelihood ?? 0),
    );
    return leftScore >= rightScore;
  }
}

class FormEvaluation {
  const FormEvaluation({
    required this.exerciseId,
    required this.phase,
    required this.repCount,
    required this.repJustCompleted,
    required this.primaryAngleDegrees,
    required this.formAccuracyPercent,
    required this.flaggedJoints,
    required this.angleVertexJoint,
    required this.caloriesBurned,
    this.alertMessage,
    this.hasAllLandmarks = true,
  });

  final String exerciseId;
  final RepPhase phase;
  final int repCount;
  final bool repJustCompleted;
  final double primaryAngleDegrees;
  final double formAccuracyPercent;
  final Set<JointRole> flaggedJoints;
  final JointRole angleVertexJoint;
  final double caloriesBurned;
  final String? alertMessage;
  final bool hasAllLandmarks;
}
