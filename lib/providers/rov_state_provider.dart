import 'package:flutter/foundation.dart';

/// High-level ROV state exposed to the UI. The animated scene flips this to
/// [approach] when the ROV surges toward the camera, letting cards react.
enum RovState { patrol, approach }

/// Bridges the animated ocean scene and the widget tree. The scene writes the
/// current [RovState]; UI reads it to apply the `rov-near` illumination.
class RovStateProvider extends ChangeNotifier {
  RovState _state = RovState.patrol;
  RovState get state => _state;
  bool get isNear => _state == RovState.approach;

  /// 0..1 proximity used to modulate glow intensity during approach.
  double _proximity = 0;
  double get proximity => _proximity;

  void update(RovState state, double proximity) {
    final bool changed = state != _state ||
        (proximity - _proximity).abs() > 0.02;
    _state = state;
    _proximity = proximity.clamp(0, 1);
    if (changed) notifyListeners();
  }
}
