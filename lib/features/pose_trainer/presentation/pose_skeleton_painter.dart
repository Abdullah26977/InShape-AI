import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/pose_angle_math.dart';
import '../domain/exercise_biomechanics.dart';

/// Draws glowing neon skeletal links, Coral Red joint error highlights,
/// and a real-time biomechanical joint-angle arc over the camera feed.
class PoseSkeletonPainter extends CustomPainter {
  const PoseSkeletonPainter({
    required this.snapshot,
    required this.imageSize,
    required this.rotation,
    required this.mirrorHorizontally,
    required this.flaggedJoints,
    required this.angleVertexJoint,
    required this.primaryAngleDegrees,
  });

  final PoseSnapshot? snapshot;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool mirrorHorizontally;
  final Set<JointRole> flaggedJoints;
  final JointRole angleVertexJoint;
  final double primaryAngleDegrees;

  static const List<(JointRole, JointRole)> _connections = [
    (JointRole.leftShoulder, JointRole.rightShoulder),
    (JointRole.leftShoulder, JointRole.leftElbow),
    (JointRole.leftElbow, JointRole.leftWrist),
    (JointRole.rightShoulder, JointRole.rightElbow),
    (JointRole.rightElbow, JointRole.rightWrist),
    (JointRole.leftShoulder, JointRole.leftHip),
    (JointRole.rightShoulder, JointRole.rightHip),
    (JointRole.leftHip, JointRole.rightHip),
    (JointRole.leftHip, JointRole.leftKnee),
    (JointRole.leftKnee, JointRole.leftAnkle),
    (JointRole.rightHip, JointRole.rightKnee),
    (JointRole.rightKnee, JointRole.rightAnkle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pose = snapshot;
    if (pose == null || imageSize.width <= 0 || imageSize.height <= 0) {
      return;
    }

    final mapped = <JointRole, Offset>{};
    for (final entry in pose.joints.entries) {
      if (entry.value.isReliable) {
        mapped[entry.key] = _translatePoint(entry.value, size);
      }
    }

    for (final bone in _connections) {
      final a = mapped[bone.$1];
      final b = mapped[bone.$2];
      if (a == null || b == null) continue;

      final isAlertBone =
          flaggedJoints.contains(bone.$1) || flaggedJoints.contains(bone.$2);
      final color = isAlertBone ? AppColors.coralRed : AppColors.voltLime;

      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.35)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(a, b, glowPaint);
      canvas.drawLine(a, b, linePaint);
    }

    // Draw live joint angle arc around primary vertex joint
    final vertex = mapped[angleVertexJoint];
    if (vertex != null) {
      final arcPaint = Paint()
        ..color = flaggedJoints.contains(angleVertexJoint)
            ? AppColors.coralRed
            : AppColors.cyberCyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6;

      final sweepRad = (primaryAngleDegrees.clamp(0, 180) * math.pi) / 180.0;
      canvas.drawArc(
        Rect.fromCircle(center: vertex, radius: 24),
        -math.pi / 2,
        sweepRad,
        false,
        arcPaint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${primaryAngleDegrees.round()}°',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, vertex + const Offset(18, -18));
    }

    // Draw joint nodes
    for (final entry in mapped.entries) {
      final isFlagged = flaggedJoints.contains(entry.key);
      final nodeColor =
          isFlagged ? AppColors.coralRed : AppColors.cyberCyan;

      if (isFlagged) {
        canvas.drawCircle(
          entry.value,
          12,
          Paint()..color = AppColors.coralRed.withValues(alpha: 0.35),
        );
      }

      canvas.drawCircle(
        entry.value,
        isFlagged ? 7.5 : 5.5,
        Paint()..color = nodeColor,
      );
      canvas.drawCircle(
        entry.value,
        2.5,
        Paint()..color = AppColors.obsidian,
      );
    }
  }

  Offset _translatePoint(PosePoint2D point, Size canvasSize) {
    final isRotated = rotation == InputImageRotation.rotation90deg ||
        rotation == InputImageRotation.rotation270deg;
    final sourceW = isRotated ? imageSize.height : imageSize.width;
    final sourceH = isRotated ? imageSize.width : imageSize.height;

    var x = point.x * (canvasSize.width / sourceW);
    final y = point.y * (canvasSize.height / sourceH);

    if (mirrorHorizontally) {
      x = canvasSize.width - x;
    }

    return Offset(x, y);
  }

  @override
  bool shouldRepaint(covariant PoseSkeletonPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.primaryAngleDegrees != primaryAngleDegrees ||
        oldDelegate.flaggedJoints.length != flaggedJoints.length;
  }
}
