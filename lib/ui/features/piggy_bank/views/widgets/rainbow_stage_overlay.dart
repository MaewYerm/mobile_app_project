import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'hand_drawn_fx.dart';

/// Full-screen alternating rainbow stage-spotlight overlay framing the screen
/// edges whenever a grand deposit (`>= ฿1,000`) lands.
///
/// Renders stylized stage-can spotlight lamps (`กระบอกไฟฉาก`) mounted around
/// the viewport perimeter casting sweeping, alternating rainbow volumetric
/// light beams, shimmering prismatic edge glows, and hand-inked sparkle motes
/// while keeping the center piggy bank and interactive UI completely clear.
class RainbowStageOverlay extends StatefulWidget {
  const RainbowStageOverlay({super.key, required this.triggerVersion});

  final int triggerVersion;

  @override
  State<RainbowStageOverlay> createState() => _RainbowStageOverlayState();
}

class _RainbowStageOverlayState extends State<RainbowStageOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4600),
    )..addStatusListener(_handleStatusChanged);

    if (widget.triggerVersion > 0) {
      _startShow();
    }
  }

  @override
  void didUpdateWidget(covariant RainbowStageOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerVersion != oldWidget.triggerVersion &&
        widget.triggerVersion > 0) {
      _startShow();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {});
    }
  }

  void _startShow() {
    setState(() {});
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleStatusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.isAnimating) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      key: const Key('rainbow_stage_overlay_active'),
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              size: Size.infinite,
              painter: _RainbowStagePainter(progress: _controller.value),
            );
          },
        ),
      ),
    );
  }
}

class _StageFixtureSpec {
  const _StageFixtureSpec({
    required this.normX,
    required this.normY,
    required this.baseAngle,
    required this.sweepAmplitude,
    required this.sweepSpeed,
    required this.phase,
    required this.lengthFactor,
    required this.spreadAngle,
    required this.colorOffset,
  });

  final double normX;
  final double normY;
  final double baseAngle;
  final double sweepAmplitude;
  final double sweepSpeed;
  final double phase;
  final double lengthFactor;
  final double spreadAngle;
  final int colorOffset;
}

class _RainbowStagePainter extends CustomPainter {
  const _RainbowStagePainter({required this.progress});

  final double progress;

  static const List<Color> _stagePalette = <Color>[
    Color(0xFFFF3E8E), // Vivid Hot Pink
    Color(0xFFFF8A1F), // Stage Amber Orange
    Color(0xFFFFDF38), // Spotlight Laser Gold
    Color(0xFF28E08C), // Neon Mint Emerald
    Color(0xFF29D4FF), // Electric Stage Cyan
    Color(0xFF9C66FF), // Concert Violet
    Color(0xFFFF5CE1), // Neon Magenta
  ];

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  Color _alternatingRainbowColor(double seconds, int colorOffset) {
    // Smooth rhythmic DMX-style alternating rainbow stage color shift
    final cycle = seconds * 1.85 + colorOffset * 2.0;
    final idxA = cycle.floor() % _stagePalette.length;
    final idxB = (idxA + 1) % _stagePalette.length;
    final frac = cycle - cycle.floorToDouble();
    // Hold each pure rainbow color crisply, then glide cleanly into the next color
    final blend = _smoothstep(0.68, 1.0, frac);
    return Color.lerp(_stagePalette[idxA], _stagePalette[idxB], blend)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    final seconds = progress * 4.6;
    final fadeIn = _smoothstep(0.0, 0.08, progress);
    final fadeOut = 1.0 - _smoothstep(0.76, 1.0, progress);
    final masterAlpha = (fadeIn * fadeOut).clamp(0.0, 1.0);
    if (masterAlpha <= 0.01) return;

    final popEnv = Curves.easeOutBack.transform(
      (progress / 0.11).clamp(0.0, 1.0),
    );
    final isCompact = size.width < 560;
    final refSpan = isCompact
        ? math.min(size.width, size.height) * 0.92
        : math.min(size.width, size.height) * 0.82;
    final steppedFrame = HandDrawnFx.steppedFrame(seconds, fps: 9.0);

    // 1. Alternating prismatic rainbow edge wash framing all 4 sides of the screen
    _paintRainbowEdgeWash(
      canvas: canvas,
      size: size,
      seconds: seconds,
      alpha: masterAlpha,
    );

    // 2. Perimeter stage spotlight fixtures ("กระบอกไฟฉากสีรุ้งสลับกัน")
    final fixtures = isCompact
        ? const <_StageFixtureSpec>[
            // Top edge & corners
            _StageFixtureSpec(
              normX: 0.04,
              normY: 0.0,
              baseAngle: 1.04,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.2,
              phase: 0.0,
              lengthFactor: 0.72,
              spreadAngle: 0.22,
              colorOffset: 0,
            ),
            _StageFixtureSpec(
              normX: 0.50,
              normY: 0.0,
              baseAngle: math.pi * 0.5,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.5,
              phase: 1.4,
              lengthFactor: 0.52,
              spreadAngle: 0.20,
              colorOffset: 2,
            ),
            _StageFixtureSpec(
              normX: 0.96,
              normY: 0.0,
              baseAngle: math.pi - 1.04,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.2,
              phase: 2.8,
              lengthFactor: 0.72,
              spreadAngle: 0.22,
              colorOffset: 4,
            ),
            // Left & Right edge side cans
            _StageFixtureSpec(
              normX: 0.0,
              normY: 0.36,
              baseAngle: 0.24,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.6,
              phase: 0.9,
              lengthFactor: 0.58,
              spreadAngle: 0.21,
              colorOffset: 1,
            ),
            _StageFixtureSpec(
              normX: 1.0,
              normY: 0.36,
              baseAngle: math.pi - 0.24,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.6,
              phase: 3.7,
              lengthFactor: 0.58,
              spreadAngle: 0.21,
              colorOffset: 5,
            ),
            _StageFixtureSpec(
              normX: 0.0,
              normY: 0.68,
              baseAngle: -0.30,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.4,
              phase: 2.1,
              lengthFactor: 0.58,
              spreadAngle: 0.21,
              colorOffset: 3,
            ),
            _StageFixtureSpec(
              normX: 1.0,
              normY: 0.68,
              baseAngle: math.pi + 0.30,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.4,
              phase: 4.9,
              lengthFactor: 0.58,
              spreadAngle: 0.21,
              colorOffset: 6,
            ),
            // Bottom grand corner searchlights
            _StageFixtureSpec(
              normX: 0.06,
              normY: 1.0,
              baseAngle: -1.02,
              sweepAmplitude: 0.28,
              sweepSpeed: 2.1,
              phase: 1.1,
              lengthFactor: 0.82,
              spreadAngle: 0.23,
              colorOffset: 5,
            ),
            _StageFixtureSpec(
              normX: 0.94,
              normY: 1.0,
              baseAngle: -math.pi + 1.02,
              sweepAmplitude: 0.28,
              sweepSpeed: 2.1,
              phase: 4.2,
              lengthFactor: 0.82,
              spreadAngle: 0.23,
              colorOffset: 2,
            ),
          ]
        : const <_StageFixtureSpec>[
            // Wide viewport: full VIP concert perimeter rig (12 alternating rainbow lamps!)
            // Top rig (4 lamps)
            _StageFixtureSpec(
              normX: 0.04,
              normY: 0.0,
              baseAngle: 0.88,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.1,
              phase: 0.0,
              lengthFactor: 0.84,
              spreadAngle: 0.21,
              colorOffset: 0,
            ),
            _StageFixtureSpec(
              normX: 0.28,
              normY: 0.0,
              baseAngle: 1.28,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.4,
              phase: 1.3,
              lengthFactor: 0.68,
              spreadAngle: 0.19,
              colorOffset: 2,
            ),
            _StageFixtureSpec(
              normX: 0.72,
              normY: 0.0,
              baseAngle: math.pi - 1.28,
              sweepAmplitude: 0.24,
              sweepSpeed: 2.4,
              phase: 2.7,
              lengthFactor: 0.68,
              spreadAngle: 0.19,
              colorOffset: 4,
            ),
            _StageFixtureSpec(
              normX: 0.96,
              normY: 0.0,
              baseAngle: math.pi - 0.88,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.1,
              phase: 4.1,
              lengthFactor: 0.84,
              spreadAngle: 0.21,
              colorOffset: 6,
            ),
            // Left & right side walls (4 lamps)
            _StageFixtureSpec(
              normX: 0.0,
              normY: 0.34,
              baseAngle: 0.22,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.5,
              phase: 0.8,
              lengthFactor: 0.64,
              spreadAngle: 0.20,
              colorOffset: 1,
            ),
            _StageFixtureSpec(
              normX: 1.0,
              normY: 0.34,
              baseAngle: math.pi - 0.22,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.5,
              phase: 3.5,
              lengthFactor: 0.64,
              spreadAngle: 0.20,
              colorOffset: 5,
            ),
            _StageFixtureSpec(
              normX: 0.0,
              normY: 0.68,
              baseAngle: -0.26,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.3,
              phase: 2.0,
              lengthFactor: 0.64,
              spreadAngle: 0.20,
              colorOffset: 3,
            ),
            _StageFixtureSpec(
              normX: 1.0,
              normY: 0.68,
              baseAngle: math.pi + 0.26,
              sweepAmplitude: 0.26,
              sweepSpeed: 2.3,
              phase: 4.8,
              lengthFactor: 0.64,
              spreadAngle: 0.20,
              colorOffset: 0,
            ),
            // Bottom grand searchlight rig (4 lamps)
            _StageFixtureSpec(
              normX: 0.05,
              normY: 1.0,
              baseAngle: -0.88,
              sweepAmplitude: 0.28,
              sweepSpeed: 2.0,
              phase: 1.1,
              lengthFactor: 0.90,
              spreadAngle: 0.22,
              colorOffset: 5,
            ),
            _StageFixtureSpec(
              normX: 0.28,
              normY: 1.0,
              baseAngle: -1.30,
              sweepAmplitude: 0.22,
              sweepSpeed: 2.5,
              phase: 3.1,
              lengthFactor: 0.66,
              spreadAngle: 0.19,
              colorOffset: 1,
            ),
            _StageFixtureSpec(
              normX: 0.72,
              normY: 1.0,
              baseAngle: -math.pi + 1.30,
              sweepAmplitude: 0.22,
              sweepSpeed: 2.5,
              phase: 5.0,
              lengthFactor: 0.66,
              spreadAngle: 0.19,
              colorOffset: 3,
            ),
            _StageFixtureSpec(
              normX: 0.95,
              normY: 1.0,
              baseAngle: -math.pi + 0.88,
              sweepAmplitude: 0.28,
              sweepSpeed: 2.0,
              phase: 2.4,
              lengthFactor: 0.90,
              spreadAngle: 0.22,
              colorOffset: 2,
            ),
          ];

    // Pass A: Volumetric sweeping rainbow spotlight beams
    for (var i = 0; i < fixtures.length; i++) {
      final f = fixtures[i];
      final origin = Offset(f.normX * size.width, f.normY * size.height);
      final angle =
          f.baseAngle + math.sin(seconds * f.sweepSpeed + f.phase) * f.sweepAmplitude;
      final color = _alternatingRainbowColor(seconds, f.colorOffset);
      // Alternating stage-light chase pulse (even & odd lamps alternate peak brightness!)
      final chaseWave = math.sin(seconds * 5.2 + (i.isEven ? 0.0 : math.pi));
      final intensity = (0.72 + chaseWave * 0.28) * masterAlpha;
      final beamLength = refSpan * f.lengthFactor * popEnv.clamp(0.4, 1.08);

      _paintSpotlightBeam(
        canvas: canvas,
        origin: origin,
        angle: angle,
        beamLength: beamLength,
        spreadAngle: f.spreadAngle,
        color: color,
        intensity: intensity,
        frame: steppedFrame,
        seed: i * 29 + 7,
        isCompact: isCompact,
      );
    }

    // Pass B: Stylized hand-inked spotlight cans & glowing lens flares along screen borders
    for (var i = 0; i < fixtures.length; i++) {
      final f = fixtures[i];
      final origin = Offset(f.normX * size.width, f.normY * size.height);
      final angle =
          f.baseAngle + math.sin(seconds * f.sweepSpeed + f.phase) * f.sweepAmplitude;
      final color = _alternatingRainbowColor(seconds, f.colorOffset);
      final chaseWave = math.sin(seconds * 5.2 + (i.isEven ? 0.0 : math.pi));
      final intensity = (0.76 + chaseWave * 0.24) * masterAlpha;

      _paintStageLampCan(
        canvas: canvas,
        origin: origin,
        angle: angle,
        color: color,
        intensity: intensity,
        scale: (isCompact ? 0.78 : 1.0) * popEnv.clamp(0.2, 1.12),
        frame: steppedFrame,
        seed: i * 17 + 3,
      );
    }
  }

  void _paintRainbowEdgeWash({
    required Canvas canvas,
    required Size size,
    required double seconds,
    required double alpha,
  }) {
    final topColor = _alternatingRainbowColor(seconds, 0);
    final rightColor = _alternatingRainbowColor(seconds, 2);
    final bottomColor = _alternatingRainbowColor(seconds, 4);
    final leftColor = _alternatingRainbowColor(seconds, 6);

    final edgeDepthY = (size.height * 0.14).clamp(48.0, 120.0);
    final edgeDepthX = (size.width * 0.12).clamp(42.0, 118.0);

    // Top rainbow strip
    final topRect = Rect.fromLTWH(0, 0, size.width, edgeDepthY);
    canvas.drawRect(
      topRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            topColor.withValues(alpha: 0.22 * alpha),
            Colors.transparent,
          ],
        ).createShader(topRect),
    );

    // Bottom rainbow strip
    final bottomRect = Rect.fromLTWH(
      0,
      size.height - edgeDepthY,
      size.width,
      edgeDepthY,
    );
    canvas.drawRect(
      bottomRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[
            bottomColor.withValues(alpha: 0.22 * alpha),
            Colors.transparent,
          ],
        ).createShader(bottomRect),
    );

    // Left rainbow strip
    final leftRect = Rect.fromLTWH(0, 0, edgeDepthX, size.height);
    canvas.drawRect(
      leftRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            leftColor.withValues(alpha: 0.24 * alpha),
            Colors.transparent,
          ],
        ).createShader(leftRect),
    );

    // Right rainbow strip
    final rightRect = Rect.fromLTWH(
      size.width - edgeDepthX,
      0,
      edgeDepthX,
      size.height,
    );
    canvas.drawRect(
      rightRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: <Color>[
            rightColor.withValues(alpha: 0.24 * alpha),
            Colors.transparent,
          ],
        ).createShader(rightRect),
    );
  }

  void _paintSpotlightBeam({
    required Canvas canvas,
    required Offset origin,
    required double angle,
    required double beamLength,
    required double spreadAngle,
    required Color color,
    required double intensity,
    required int frame,
    required int seed,
    required bool isCompact,
  }) {
    if (intensity <= 0.01 || beamLength <= 8.0) return;

    final apertureHalf = isCompact ? 11.0 : 15.0;
    final farHalf = apertureHalf + math.tan(spreadAngle) * beamLength;
    final coreFarHalf = apertureHalf * 0.55 + math.tan(spreadAngle * 0.44) * beamLength;
    final brightTint = Color.lerp(color, Colors.white, 0.55)!;

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);

    // 1. Wide volumetric outer rainbow cone
    final outerCone = Path()
      ..moveTo(6.0, -apertureHalf)
      ..lineTo(beamLength, -farHalf)
      ..lineTo(beamLength, farHalf)
      ..lineTo(6.0, apertureHalf)
      ..close();

    canvas.drawPath(
      outerCone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            brightTint.withValues(alpha: 0.52 * intensity),
            color.withValues(alpha: 0.34 * intensity),
            color.withValues(alpha: 0.14 * intensity),
            color.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.24, 0.64, 1.0],
        ).createShader(Rect.fromLTRB(0, -farHalf, beamLength, farHalf)),
    );

    // 2. Focused luminous inner core ray
    final innerCone = Path()
      ..moveTo(6.0, -apertureHalf * 0.52)
      ..lineTo(beamLength * 0.88, -coreFarHalf)
      ..lineTo(beamLength * 0.88, coreFarHalf)
      ..lineTo(6.0, apertureHalf * 0.52)
      ..close();

    canvas.drawPath(
      innerCone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.55 * intensity),
            brightTint.withValues(alpha: 0.28 * intensity),
            color.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.38, 1.0],
        ).createShader(
          Rect.fromLTRB(0, -coreFarHalf, beamLength * 0.88, coreFarHalf),
        ),
    );

    // 3. Subtle hand-drawn stepped light-ray edge streaks + shimmering stage bokeh dust
    final n1 = HandDrawnFx.noise(frame, seed + 1);
    final n2 = HandDrawnFx.noise(frame, seed + 5);
    final streakLen = beamLength * (0.48 + (n1 + 1.0) * 0.12);
    final streakY = (apertureHalf + math.tan(spreadAngle * 0.86) * streakLen);

    canvas.drawLine(
      Offset(14.0, -apertureHalf * 0.9),
      Offset(streakLen, -streakY),
      Paint()
        ..strokeWidth = isCompact ? 1.5 : 2.1
        ..strokeCap = StrokeCap.round
        ..color = brightTint.withValues(alpha: 0.36 * intensity),
    );
    canvas.drawLine(
      Offset(14.0, apertureHalf * 0.9),
      Offset(streakLen * 0.92, streakY * 0.92),
      Paint()
        ..strokeWidth = isCompact ? 1.5 : 2.1
        ..strokeCap = StrokeCap.round
        ..color = brightTint.withValues(alpha: 0.32 * intensity),
    );

    // Floating sparkling dust motes dancing inside the light cone
    for (var m = 0; m < 2; m++) {
      final nm = HandDrawnFx.noise(frame, seed + 21 + m * 11);
      final dist = beamLength * (0.28 + m * 0.26 + nm * 0.07);
      final localHalf = apertureHalf + math.tan(spreadAngle * 0.65) * dist;
      final yPos = (m.isEven ? n2 : -n1) * localHalf * 0.72;
      final r = (isCompact ? 3.5 : 4.8) * (1.0 - m * 0.22);
      _drawLensStar(
        canvas: canvas,
        center: Offset(dist, yPos),
        radius: r,
        color: Colors.white.withValues(alpha: (0.72 - m * 0.18) * intensity),
        inkColor: HandDrawnFx.comicInk.withValues(alpha: 0.32 * intensity),
      );
    }

    canvas.restore();
  }

  void _paintStageLampCan({
    required Canvas canvas,
    required Offset origin,
    required double angle,
    required Color color,
    required double intensity,
    required double scale,
    required int frame,
    required int seed,
  }) {
    if (intensity <= 0.01) return;

    final brightTint = Color.lerp(color, Colors.white, 0.65)!;
    final n1 = HandDrawnFx.noise(frame, seed);

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    canvas.scale(scale);

    // Soft intense rainbow halo blooming right out of the spotlight aperture
    final haloR = 38.0 + n1 * 4.0;
    canvas.drawCircle(
      const Offset(10, 0),
      haloR,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.78 * intensity),
            color.withValues(alpha: 0.54 * intensity),
            color.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.42, 1.0],
        ).createShader(Rect.fromCircle(center: const Offset(10, 0), radius: haloR)),
    );

    // Stylized dark-plum stage spotlight housing ("กระบอกไฟฉาก") with uneven comic ink rim
    final canPath = Path()
      ..moveTo(-14, -12)
      ..lineTo(8, -16)
      ..quadraticBezierTo(15, -15, 14, -11)
      ..lineTo(14, 11)
      ..quadraticBezierTo(15, 15, 8, 16)
      ..lineTo(-14, 12)
      ..close();

    canvas.drawPath(
      canPath,
      Paint()..color = HandDrawnFx.comicInk.withValues(alpha: 0.94 * intensity),
    );

    // Subtle metallic highlight stripe along the spotlight barrel
    canvas.drawLine(
      const Offset(-8, -7),
      const Offset(8, -9),
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.36 * intensity),
    );

    // Glowing rainbow front lens cap
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12, 0), width: 9.0, height: 25.0),
      Paint()..color = color.withValues(alpha: 0.96 * intensity),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12.5, 0), width: 5.0, height: 16.0),
      Paint()..color = brightTint.withValues(alpha: 0.96 * intensity),
    );

    // Crisp comic lens-flare star popping right off the spotlight glass
    _drawLensStar(
      canvas: canvas,
      center: const Offset(16, 0),
      radius: 10.5 + n1 * 2.2,
      color: Colors.white.withValues(alpha: 0.92 * intensity),
      inkColor: color.withValues(alpha: 0.65 * intensity),
    );

    canvas.restore();
  }

  void _drawLensStar({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required Color color,
    required Color inkColor,
  }) {
    Path star(double r) {
      final inner = r * 0.26;
      return Path()
        ..moveTo(center.dx, center.dy - r)
        ..quadraticBezierTo(
          center.dx + inner * 0.4,
          center.dy - inner * 0.4,
          center.dx + r,
          center.dy,
        )
        ..quadraticBezierTo(
          center.dx + inner * 0.4,
          center.dy + inner * 0.4,
          center.dx,
          center.dy + r,
        )
        ..quadraticBezierTo(
          center.dx - inner * 0.4,
          center.dy + inner * 0.4,
          center.dx - r,
          center.dy,
        )
        ..quadraticBezierTo(
          center.dx - inner * 0.4,
          center.dy - inner * 0.4,
          center.dx,
          center.dy - r,
        )
        ..close();
    }

    canvas.drawPath(star(radius * 1.24), Paint()..color = inkColor);
    canvas.drawPath(star(radius * 0.92), Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RainbowStagePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
