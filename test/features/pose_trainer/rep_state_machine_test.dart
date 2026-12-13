import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/core/utils/pose_angle_math.dart';
import 'package:inshape_ai/features/pose_trainer/domain/exercise_biomechanics.dart';
import 'package:inshape_ai/features/pose_trainer/domain/rep_state_machine.dart';

PoseSnapshot _squatFrame({
  required double kneeXOffset,
  required double hipY,
  double shoulderX = 300,
}) {
  return PoseSnapshot(
    joints: {
      JointRole.leftShoulder: PosePoint2D(x: shoulderX, y: hipY - 240),
      JointRole.leftHip: PosePoint2D(x: 300, y: hipY),
      JointRole.leftKnee: PosePoint2D(x: 300 + kneeXOffset, y: 780),
      JointRole.leftAnkle: const PosePoint2D(x: 300, y: 1020),
    },
  );
}

void main() {
  group('RepStateMachine', () {
    test('counts a clean squat rep through Ready -> Descending -> Peak -> Completed', () {
      final machine = RepStateMachine(exerciseId: 'squat', smoothingAlpha: 1.0);

      // Standing ready (~180 deg)
      var eval = machine.processFrame(_squatFrame(kneeXOffset: 0, hipY: 540));
      expect(eval.phase, RepPhase.ready);
      expect(eval.repCount, 0);

      // Descending (~125 deg)
      eval = machine.processFrame(_squatFrame(kneeXOffset: 110, hipY: 610));
      expect(eval.phase, RepPhase.descending);

      // Peak depth (~80 deg)
      eval = machine.processFrame(_squatFrame(kneeXOffset: 240, hipY: 770));
      expect(eval.phase, RepPhase.peak);

      // Completed standing back up
      eval = machine.processFrame(_squatFrame(kneeXOffset: 0, hipY: 540));
      expect(eval.phase, RepPhase.completed);
      expect(eval.repCount, 1);
      expect(eval.repJustCompleted, isTrue);
      expect(eval.formAccuracyPercent, 100.0);
    });

    test('flags excessive forward lean on squat and lowers accuracy score', () {
      final machine = RepStateMachine(exerciseId: 'squat', smoothingAlpha: 1.0);

      // Excessive forward lean: shoulder shifts far horizontally relative to hip
      final eval = machine.processFrame(
        _squatFrame(kneeXOffset: 120, hipY: 620, shoulderX: 550),
      );

      expect(eval.alertMessage, 'Keep your back straight');
      expect(eval.flaggedJoints, contains(JointRole.leftShoulder));
      expect(eval.flaggedJoints, contains(JointRole.leftHip));
    });

    test('tracks shoulder press cycle from rack to lockout and back', () {
      final machine = RepStateMachine(
        exerciseId: 'shoulder_press',
        smoothingAlpha: 1.0,
      );

      PoseSnapshot pressFrame(
        double elbowX,
        double elbowY,
        double wristX,
        double wristY,
      ) {
        return PoseSnapshot(
          joints: {
            JointRole.leftShoulder: const PosePoint2D(x: 300, y: 400),
            JointRole.leftElbow: PosePoint2D(x: elbowX, y: elbowY),
            JointRole.leftWrist: PosePoint2D(x: wristX, y: wristY),
            JointRole.leftHip: const PosePoint2D(x: 300, y: 680),
          },
        );
      }

      // Rack position (~90 deg)
      var eval = machine.processFrame(pressFrame(220, 400, 220, 320));
      expect(eval.phase, RepPhase.ready);

      // Pressing upward (~135 deg)
      eval = machine.processFrame(pressFrame(235, 340, 220, 220));
      expect(eval.phase, RepPhase.descending);

      // Overhead lockout (~177 deg)
      eval = machine.processFrame(pressFrame(260, 280, 225, 160));
      expect(eval.phase, RepPhase.peak);

      // Return to rack
      eval = machine.processFrame(pressFrame(220, 400, 220, 320));
      expect(eval.repCount, 1);
      expect(eval.repJustCompleted, isTrue);
    });

    test('tracks deadlift hip-hinge rep cleanly', () {
      final machine = RepStateMachine(
        exerciseId: 'deadlift',
        smoothingAlpha: 1.0,
      );

      PoseSnapshot hingeFrame(double shoulderX, double shoulderY) {
        return PoseSnapshot(
          joints: {
            JointRole.leftShoulder: PosePoint2D(x: shoulderX, y: shoulderY),
            JointRole.leftHip: const PosePoint2D(x: 300, y: 600),
            JointRole.leftKnee: const PosePoint2D(x: 310, y: 820),
            JointRole.leftAnkle: const PosePoint2D(x: 300, y: 1050),
          },
        );
      }

      var eval = machine.processFrame(hingeFrame(300, 360));
      expect(eval.phase, RepPhase.ready);

      // Hinge down ~125 deg
      eval = machine.processFrame(hingeFrame(440, 480));
      expect(eval.phase, RepPhase.descending);

      // Deep hinge ~95 deg
      eval = machine.processFrame(hingeFrame(520, 580));
      expect(eval.phase, RepPhase.peak);

      // Stand tall lockout
      eval = machine.processFrame(hingeFrame(300, 360));
      expect(eval.repCount, 1);
      expect(eval.repJustCompleted, isTrue);
    });
  });
}
