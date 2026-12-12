import 'dart:math' as math;

/// Lightweight 2D pose coordinate decoupled from platform camera/ML Kit types.
class PosePoint2D {
  const PosePoint2D({
    required this.x,
    required this.y,
    this.likelihood = 1.0,
  });

  final double x;
  final double y;
  final double likelihood;

  bool get isReliable => likelihood >= 0.45;
}

/// Pure-Dart biomechanical angle and vector geometry helpers.
abstract final class PoseAngleMath {
  /// Returns the interior angle at vertex [b] formed by segments BA and BC in degrees [0, 180].
  static double calculateJointAngleDegrees(
    PosePoint2D a,
    PosePoint2D b,
    PosePoint2D c,
  ) {
    final radiansBa = math.atan2(a.y - b.y, a.x - b.x);
    final radiansBc = math.atan2(c.y - b.y, c.x - b.x);
    var degrees = (radiansBc - radiansBa).abs() * 180.0 / math.pi;
    if (degrees > 180.0) {
      degrees = 360.0 - degrees;
    }
    return degrees;
  }

  /// Computes tilt angle relative to vertical axis in degrees [0, 180].
  /// 0 deg = upright vertical; 90 deg = horizontal.
  static double calculateVerticalTiltDegrees(
    PosePoint2D top,
    PosePoint2D bottom,
  ) {
    final dx = (top.x - bottom.x).abs();
    final dy = bottom.y - top.y;
    return math.atan2(dx, dy) * 180.0 / math.pi;
  }

  static double calculateDistance(PosePoint2D a, PosePoint2D b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return math.sqrt((dx * dx) + (dy * dy));
  }

  static PosePoint2D calculateMidpoint(PosePoint2D a, PosePoint2D b) {
    return PosePoint2D(
      x: (a.x + b.x) / 2.0,
      y: (a.y + b.y) / 2.0,
      likelihood: math.min(a.likelihood, b.likelihood),
    );
  }
}

/// Exponential moving average smoother to eliminate frame-to-frame pose landmark jitter.
class ExponentialAngleSmoother {
  ExponentialAngleSmoother({this.alpha = 0.35})
      : assert(alpha > 0 && alpha <= 1.0);

  final double alpha;
  double? _current;

  double? get value => _current;

  double update(double sample) {
    final previous = _current;
    if (previous == null) {
      _current = sample;
      return sample;
    }
    final smoothed = (alpha * sample) + ((1.0 - alpha) * previous);
    _current = smoothed;
    return smoothed;
  }

  void reset() {
    _current = null;
  }
}
