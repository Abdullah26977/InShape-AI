import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../../core/utils/pose_angle_math.dart';
import '../domain/exercise_biomechanics.dart';

abstract final class PoseMlkitAdapter {
  static const Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  static ({
    InputImage inputImage,
    Size imageSize,
    InputImageRotation rotation,
  })? toInputImage(
    CameraImage image,
    CameraController controller,
  ) {
    final camera = controller.description;
    final sensorOrientation = camera.sensorOrientation;

    InputImageRotation? rotation;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      var rotationCompensation =
          _orientations[controller.value.deviceOrientation];
      if (rotationCompensation == null) return null;
      if (camera.lensDirection == CameraLensDirection.front) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation =
            (sensorOrientation - rotationCompensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }
    if (rotation == null) return null;

    final rawFormat = image.format.raw;
    final format =
        rawFormat is int ? InputImageFormatValue.fromRawValue(rawFormat) : null;
    if (format == null) return null;
    if (defaultTargetPlatform == TargetPlatform.android &&
        format != InputImageFormat.nv21) {
      return null;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        format != InputImageFormat.bgra8888) {
      return null;
    }
    if (image.planes.length != 1) return null;

    final plane = image.planes.first;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    return (
      inputImage: InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: imageSize,
          rotation: rotation,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      ),
      imageSize: imageSize,
      rotation: rotation,
    );
  }

  static PoseSnapshot fromMlkitPose(Pose pose) {
    final map = <JointRole, PosePoint2D>{};

    void put(JointRole role, PoseLandmarkType type) {
      final landmark = pose.landmarks[type];
      if (landmark != null) {
        map[role] = PosePoint2D(
          x: landmark.x,
          y: landmark.y,
          likelihood: landmark.likelihood,
        );
      }
    }

    put(JointRole.leftShoulder, PoseLandmarkType.leftShoulder);
    put(JointRole.rightShoulder, PoseLandmarkType.rightShoulder);
    put(JointRole.leftElbow, PoseLandmarkType.leftElbow);
    put(JointRole.rightElbow, PoseLandmarkType.rightElbow);
    put(JointRole.leftWrist, PoseLandmarkType.leftWrist);
    put(JointRole.rightWrist, PoseLandmarkType.rightWrist);
    put(JointRole.leftHip, PoseLandmarkType.leftHip);
    put(JointRole.rightHip, PoseLandmarkType.rightHip);
    put(JointRole.leftKnee, PoseLandmarkType.leftKnee);
    put(JointRole.rightKnee, PoseLandmarkType.rightKnee);
    put(JointRole.leftAnkle, PoseLandmarkType.leftAnkle);
    put(JointRole.rightAnkle, PoseLandmarkType.rightAnkle);

    return PoseSnapshot(joints: map);
  }
}
