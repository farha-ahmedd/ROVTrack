import '../../providers/rov_state_provider.dart';

/// The ROV's on-screen pose at a moment in time. All values are normalised so
/// painters can map them onto any canvas size.
class RovPose {
  const RovPose({
    required this.x,
    required this.depth,
    required this.facing,
    required this.headlight,
    required this.proximity,
    required this.phase,
  });

  /// Horizontal position, -1 (left) .. 1 (right).
  final double x;

  /// Closeness to the camera, 0 (far) .. 1 (filling the screen).
  final double depth;

  /// Facing direction, -1 (left) .. 1 (right); ~0 when facing the camera.
  final double facing;

  /// Headlight intensity, 0 .. 1.
  final double headlight;

  /// Approach proximity, 0 .. 1 (drives the `rov-near` card reaction).
  final double proximity;

  final RovState phase;
}

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _smooth(double t) => t * t * (3 - 2 * t);

/// State-machine durations (seconds).
const double _patrol = 9.0;
const double _turn = 1.8;
const double _approach = 5.0;
const double kRovCycle = _patrol + _turn + _patrol + _turn + _approach; // 26.6

/// Pure function: the ROV pose at elapsed time [t] seconds. Implements the
/// PATROL_RIGHT → TURN → PATROL_LEFT → TURN → APPROACH loop.
RovPose rovPoseAt(double t) {
  final double lt = t % kRovCycle;

  // PATROL_RIGHT
  if (lt < _patrol) {
    final double k = lt / _patrol;
    return RovPose(
      x: _lerp(-0.7, 0.7, k),
      depth: 0.34,
      facing: 1,
      headlight: 0.4,
      proximity: 0,
      phase: RovState.patrol,
    );
  }
  // TURN_AROUND (1)
  if (lt < _patrol + _turn) {
    final double k = (lt - _patrol) / _turn;
    return RovPose(
      x: 0.7,
      depth: 0.34,
      facing: _lerp(1, -1, k),
      headlight: 0.25,
      proximity: 0,
      phase: RovState.patrol,
    );
  }
  // PATROL_LEFT
  if (lt < _patrol + _turn + _patrol) {
    final double k = (lt - _patrol - _turn) / _patrol;
    return RovPose(
      x: _lerp(0.7, -0.7, k),
      depth: 0.34,
      facing: -1,
      headlight: 0.4,
      proximity: 0,
      phase: RovState.patrol,
    );
  }
  // TURN_AROUND (2)
  if (lt < _patrol + _turn + _patrol + _turn) {
    final double k = (lt - _patrol - _turn - _patrol) / _turn;
    return RovPose(
      x: -0.7,
      depth: 0.34,
      facing: _lerp(-1, 1, k),
      headlight: 0.25,
      proximity: 0,
      phase: RovState.patrol,
    );
  }
  // APPROACH_CAMERA
  final double a = (lt - _patrol - _turn - _patrol - _turn) / _approach;
  final double x = _lerp(-0.7, 0.0, _smooth((a / 0.4).clamp(0, 1)));
  double depth;
  double headlight;
  if (a < 0.44) {
    final double k = a / 0.44;
    depth = _lerp(0.34, 1.0, _smooth(k));
    headlight = _lerp(0.4, 1.0, k);
  } else if (a < 0.56) {
    depth = 1.0;
    headlight = 1.0;
  } else {
    final double k = (a - 0.56) / 0.44;
    depth = _lerp(1.0, 0.34, _smooth(k));
    headlight = _lerp(1.0, 0.4, k);
  }
  final double proximity = ((depth - 0.34) / (1.0 - 0.34)).clamp(0, 1);
  return RovPose(
    x: x,
    depth: depth,
    facing: 0,
    headlight: headlight,
    proximity: proximity,
    phase: depth > 0.6 ? RovState.approach : RovState.patrol,
  );
}
