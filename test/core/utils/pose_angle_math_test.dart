import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/core/utils/pose_angle_math.dart';

void main() {
  group('PoseAngleMath', () {
    test('calculates 90 degree right angle cleanly', () {
      const a = PosePoint2D(x: 0, y: 1);
      const b = PosePoint2D(x: 0, y: 0);
      const c = PosePoint2D(x: 1, y: 0);

      expect(PoseAngleMath.calculateJointAngleDegrees(a, b, c), closeTo(90.0, 0.01));
    });

    test('calculates 180 degree straight line and handles atan2 branch cut', () {
      const a = PosePoint2D(x: -1, y: 0);
      const b = PosePoint2D(x: 0, y: 0);
      const c = PosePoint2D(x: 1, y: 0);
      expect(PoseAngleMath.calculateJointAngleDegrees(a, b, c), closeTo(180.0, 0.01));

      // Across +/- pi branch cut
      const p1 = PosePoint2D(x: -1, y: 0.1);
      const p2 = PosePoint2D(x: -1, y: -0.1);
      final angle = PoseAngleMath.calculateJointAngleDegrees(p1, b, p2);
      expect(angle, lessThan(15.0));
      expect(angle, greaterThan(10.0));
    });

    test('computes vertical tilt and EMA smoothing correctly', () {
      const top = PosePoint2D(x: 100, y: 100);
      const bottom = PosePoint2D(x: 100, y: 300);
      expect(PoseAngleMath.calculateVerticalTiltDegrees(top, bottom), closeTo(0.0, 0.01));

      final smoother = ExponentialAngleSmoother(alpha: 0.5);
      expect(smoother.update(100), equals(100));
      expect(smoother.update(120), equals(110));
    });
  });
}
