import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../providers/rov_state_provider.dart';
import '../../theme/app_colors.dart';
import 'rov_pose.dart';

/// A performant, native-Flutter underwater scene: caustics (fragment shader),
/// god rays, marine snow, bioluminescent drifters and a patrolling ROV that
/// periodically surges toward the camera. Designed as a full-bleed background.
class OceanBackground extends StatefulWidget {
  const OceanBackground({super.key, this.rovState});

  /// Optional bridge so the scene can report ROV state to the widget tree.
  final RovStateProvider? rovState;

  @override
  State<OceanBackground> createState() => _OceanBackgroundState();
}

class _OceanBackgroundState extends State<OceanBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _clock = ValueNotifier<double>(0);

  ui.FragmentShader? _caustics;
  late final List<_Snow> _snow;
  late final List<_Drifter> _drifters;
  late final List<_Ray> _rays;

  @override
  void initState() {
    super.initState();
    final math.Random rng = math.Random(42);
    _snow = List<_Snow>.generate(140, (_) => _Snow.random(rng));
    _drifters = List<_Drifter>.generate(16, (int i) => _Drifter.random(rng, i));
    _rays = List<_Ray>.generate(6, (_) => _Ray.random(rng));
    _loadShader();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadShader() async {
    try {
      final ui.FragmentProgram program =
          await ui.FragmentProgram.fromAsset('shaders/caustics.frag');
      if (mounted) setState(() => _caustics = program.fragmentShader());
    } catch (_) {
      // Gracefully skip caustics if the shader can't compile on this device.
    }
  }

  void _onTick(Duration elapsed) {
    final double t = elapsed.inMicroseconds / 1e6;
    _clock.value = t;
    final RovPose pose = rovPoseAt(t);
    widget.rovState?.update(pose.phase, pose.proximity);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _caustics?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Base vertical gradient: darker at depth.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0xFF206088),
                  AppColors.oceanVoid,
                  Color(0xFF0E3247),
                ],
                stops: <double>[0.0, 0.55, 1.0],
              ),
            ),
          ),
          if (_caustics != null)
            CustomPaint(
                painter: _CausticsPainter(_caustics!, _clock),
                size: Size.infinite),
          CustomPaint(painter: _GodRaysPainter(_rays, _clock), size: Size.infinite),
          CustomPaint(
              painter: _DriftersPainter(_drifters, _clock), size: Size.infinite),
          CustomPaint(painter: _SnowPainter(_snow, _clock), size: Size.infinite),
          CustomPaint(painter: _RovPainter(_clock), size: Size.infinite),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Caustics (fragment shader)
// ---------------------------------------------------------------------------
class _CausticsPainter extends CustomPainter {
  _CausticsPainter(this.shader, this.clock) : super(repaint: clock);
  final ui.FragmentShader shader;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    // Caustics wash over the lower "seafloor" band.
    final double top = size.height * 0.5;
    final Rect rect = Rect.fromLTWH(0, top, size.width, size.height - top);
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height - top)
      ..setFloat(2, clock.value);
    canvas.save();
    canvas.translate(0, top);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height - top),
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.plus,
    );
    canvas.restore();
    // Keep a hint of the rect var used for clarity/bounds.
    assert(rect.width >= 0);
  }

  @override
  bool shouldRepaint(covariant _CausticsPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// God rays
// ---------------------------------------------------------------------------
class _Ray {
  _Ray(this.x, this.width, this.phase);
  final double x; // 0..1
  final double width; // fraction of screen width
  final double phase;

  factory _Ray.random(math.Random r) =>
      _Ray(r.nextDouble(), 0.06 + r.nextDouble() * 0.1, r.nextDouble() * 6.28);
}

class _GodRaysPainter extends CustomPainter {
  _GodRaysPainter(this.rays, this.clock) : super(repaint: clock);
  final List<_Ray> rays;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = clock.value;
    for (final _Ray ray in rays) {
      final double sway = math.sin(t * 0.08 + ray.phase) * 0.06;
      final double cx = ray.x * size.width;
      final double w = ray.width * size.width;
      final Path path = Path()
        ..moveTo(cx - w * 0.25, 0)
        ..lineTo(cx + w * 0.25, 0)
        ..lineTo(cx + w + sway * size.width, size.height)
        ..lineTo(cx - w + sway * size.width, size.height)
        ..close();
      final Paint paint = Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(
          Offset(cx, 0),
          Offset(cx, size.height),
          <Color>[
            AppColors.sonarCyan.withValues(alpha: 0.05),
            AppColors.sonarBlue.withValues(alpha: 0.0),
          ],
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GodRaysPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Marine snow
// ---------------------------------------------------------------------------
class _Snow {
  _Snow(this.x, this.y0, this.speed, this.radius, this.driftFreq,
      this.driftPhase, this.opacity);
  final double x; // 0..1
  final double y0; // 0..1
  final double speed; // per second (fraction of height)
  final double radius;
  final double driftFreq;
  final double driftPhase;
  final double opacity;

  factory _Snow.random(math.Random r) => _Snow(
        r.nextDouble(),
        r.nextDouble(),
        0.008 + r.nextDouble() * 0.02,
        0.6 + r.nextDouble() * 1.4,
        0.3 + r.nextDouble() * 0.8,
        r.nextDouble() * 6.28,
        0.15 + r.nextDouble() * 0.35,
      );
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, this.clock) : super(repaint: clock);
  final List<_Snow> flakes;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = clock.value;
    final Paint paint = Paint()..color = const Color(0xFFAADDFF);
    for (final _Snow f in flakes) {
      final double y = ((f.y0 + t * f.speed) % 1.0) * size.height;
      final double x = f.x * size.width +
          math.sin(t * f.driftFreq + f.driftPhase) * 6;
      paint.color = const Color(0xFFAADDFF).withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(x, y), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Bioluminescent drifters
// ---------------------------------------------------------------------------
class _Drifter {
  _Drifter(this.color, this.x0, this.y0, this.fx, this.fy, this.ax, this.ay,
      this.pulseFreq, this.seed, this.baseRadius);
  final Color color;
  final double x0, y0, fx, fy, ax, ay, pulseFreq, seed, baseRadius;

  factory _Drifter.random(math.Random r, int i) => _Drifter(
        AppColors.biolum[i % AppColors.biolum.length],
        r.nextDouble(),
        r.nextDouble(),
        0.05 + r.nextDouble() * 0.12,
        0.04 + r.nextDouble() * 0.1,
        0.06 + r.nextDouble() * 0.08,
        0.05 + r.nextDouble() * 0.07,
        0.5 + r.nextDouble() * 1.5,
        r.nextDouble() * 6.28,
        2.0 + r.nextDouble() * 2.5,
      );
}

class _DriftersPainter extends CustomPainter {
  _DriftersPainter(this.drifters, this.clock) : super(repaint: clock);
  final List<_Drifter> drifters;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = clock.value;
    for (final _Drifter d in drifters) {
      final double x =
          (d.x0 + math.sin(t * d.fx + d.seed) * d.ax) % 1.0 * size.width;
      final double y =
          (d.y0 + math.cos(t * d.fy + d.seed) * d.ay) % 1.0 * size.height;
      final double pulse = 0.4 + math.sin(t * d.pulseFreq + d.seed) * 0.35;
      final double radius = d.baseRadius * (0.85 + pulse * 0.5);
      final Paint glow = Paint()
        ..color = d.color.withValues(alpha: 0.10 + pulse * 0.18)
        ..blendMode = BlendMode.plus
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(Offset(x, y), radius * 3, glow);
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = d.color.withValues(alpha: 0.5 + pulse * 0.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DriftersPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// ROV
// ---------------------------------------------------------------------------
class _RovPainter extends CustomPainter {
  _RovPainter(this.clock) : super(repaint: clock);
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = clock.value;
    final RovPose pose = rovPoseAt(t);

    final double scale = _lerpD(0.7, 2.0, pose.depth);
    final double bodyW = size.width * 0.20 * scale;
    final double bodyH = bodyW * 0.6;
    final double cx = size.width * (0.5 + pose.x * 0.33);
    final double cy = size.height * 0.4 +
        math.sin(t * 0.4) * 8 + // hover drift
        (pose.depth - 0.34) * size.height * 0.12; // sink slightly when close
    final double roll = math.sin(t * 0.3) * 0.022;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(roll);
    // Mirror to face travel direction.
    if (pose.facing < -0.05) canvas.scale(-1, 1);

    _drawHeadlights(canvas, bodyW, bodyH, pose.headlight);
    _drawBody(canvas, bodyW, bodyH);
    _drawThrusters(canvas, bodyW, bodyH, t);

    canvas.restore();
  }

  void _drawHeadlights(Canvas canvas, double w, double h, double intensity) {
    final Paint beam = Paint()
      ..blendMode = BlendMode.plus
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    for (final double dx in <double>[-w * 0.25, w * 0.25]) {
      final Offset origin = Offset(dx, h * 0.1);
      final Path cone = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx - w * 0.5, h * 2.4)
        ..lineTo(origin.dx + w * 0.5, h * 2.4)
        ..close();
      beam.shader = ui.Gradient.linear(
        origin,
        Offset(origin.dx, h * 2.4),
        <Color>[
          AppColors.sonarCyan.withValues(alpha: 0.35 * intensity),
          AppColors.sonarCyan.withValues(alpha: 0.0),
        ],
      );
      canvas.drawPath(cone, beam);
    }
  }

  void _drawBody(Canvas canvas, double w, double h) {
    // Main chassis.
    final RRect chassis = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Radius.circular(h * 0.28),
    );
    canvas.drawRRect(
        chassis, Paint()..color = const Color(0xFF0B2434));
    canvas.drawRRect(
      chassis,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = AppColors.sonarCyan.withValues(alpha: 0.8),
    );
    // Top frame bar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(0, -h * 0.55), width: w * 0.7, height: h * 0.22),
        Radius.circular(h * 0.1),
      ),
      Paint()..color = const Color(0xFF12303F),
    );
    // Two headlight lenses.
    for (final double dx in <double>[-w * 0.25, w * 0.25]) {
      canvas.drawCircle(Offset(dx, h * 0.05), h * 0.14,
          Paint()..color = AppColors.sonarPulse);
      canvas.drawCircle(
          Offset(dx, h * 0.05),
          h * 0.14,
          Paint()
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
            ..color = AppColors.sonarPulse.withValues(alpha: 0.6));
    }
    // Sensor dot.
    canvas.drawCircle(Offset(0, -h * 0.1), h * 0.06,
        Paint()..color = AppColors.statusLoss.withValues(alpha: 0.9));
  }

  void _drawThrusters(Canvas canvas, double w, double h, double t) {
    final Paint housing = Paint()..color = const Color(0xFF0A1E2B);
    final Paint blade = Paint()
      ..color = AppColors.sonarCyan.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final double dx in <double>[-w * 0.55, w * 0.55]) {
      canvas.drawCircle(Offset(dx, 0), h * 0.3, housing);
      canvas.save();
      canvas.translate(dx, 0);
      canvas.rotate(t * 6); // fast spin
      for (int i = 0; i < 3; i++) {
        canvas.rotate(2.09);
        canvas.drawLine(Offset.zero, Offset(0, h * 0.26), blade);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RovPainter oldDelegate) => false;

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;
}
