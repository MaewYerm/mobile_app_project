import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Shared low-framerate (~9 FPS) hand-drawn ink & cel illustration FX engine
/// used for the ฿500 blazing fire emotion (eyes, body, screen edges) and the
/// ฿1,000+ rainbow wealth aura behind the 3D piggy bank.
///
/// Each element deliberately uses stepped low-FPS keyframes and asymmetric,
/// variable-thickness brush-pen ink contours so the 2D hand-drawn energy
/// contrasts playfully with the smooth 60–120fps 3D sculpted piggy bank.
abstract final class HandDrawnFx {
  /// Warm plum-espresso comic ink harmonizing with Pocket Pig's rosy palette.
  static const Color comicInk = Color(0xFF471429);

  /// Vibrant rainbow palette tuned to feel joyful and cohesive with Pocket Pig.
  static const List<Color> rainbowOuterPalette = <Color>[
    Color(0xFFFF4D8D), // Rose pink
    Color(0xFFFF8F2B), // Tangerine
    Color(0xFFFFDE3B), // Sunny gold
    Color(0xFF2FD180), // Banknote emerald
    Color(0xFF3CC6FF), // Sky cyan
    Color(0xFF9C6BFF), // Dreamy violet
    Color(0xFFF662C6), // Berry magenta
  ];

  static const List<Color> rainbowInnerPalette = <Color>[
    Color(0xFFFFB8D4),
    Color(0xFFFFCFA0),
    Color(0xFFFFF5A8),
    Color(0xFFA8F7CE),
    Color(0xFFB3ECFF),
    Color(0xFFD8C4FF),
    Color(0xFFFFBDF0),
  ];

  /// Quantizes continuous time [seconds] into crisp low-FPS illustration frames.
  static int steppedFrame(double seconds, {double fps = 9.0}) =>
      (seconds * fps).floor();

  /// Deterministic pseudo-random value in `[-1.0, 1.0]` for a stepped [frame]
  /// and [seed].
  static double noise(int frame, int seed) {
    final x = math.sin(frame * 12.9898 + seed * 78.233) * 43758.5453123;
    final frac = x - x.floorToDouble();
    return frac * 2.0 - 1.0;
  }

  /// Builds an organically hand-drawn flame tongue rising upward from `(0, 0)`
  /// to `(tipLean, -height)`, with independent left/right belly curvature and
  /// asymmetric expansion offsets so the outer ink outline has authentic
  /// thick-and-thin brush-pen weight (`ขอบหนาไม่เท่ากัน`).
  static Path _buildFlamePath({
    required double width,
    required double height,
    required double tipLean,
    required double midBend,
    required double leftExpand,
    required double rightExpand,
    required double topExpand,
    required double baseExpand,
    required double leftBellyY,
    required double rightBellyY,
  }) {
    final halfW = width * 0.5;
    final leftW = halfW + leftExpand;
    final rightW = halfW + rightExpand;
    final tipX = tipLean;
    final tipY = -height - topExpand;
    final baseY = baseExpand;

    return Path()
      ..moveTo(0, baseY)
      ..cubicTo(
        -leftW * 1.15,
        baseY - height * 0.06,
        -leftW * 1.08 + midBend * 0.55,
        -height * leftBellyY,
        tipX,
        tipY,
      )
      ..cubicTo(
        rightW * 1.06 + midBend * 0.65,
        -height * rightBellyY,
        rightW * 1.14,
        baseY - height * 0.04,
        0,
        baseY,
      )
      ..close();
  }

  /// Paints one hand-drawn low-FPS flame tongue with uneven thick comic ink
  /// outline, 3-band cel-shaded fire layers, and occasional detached inked
  /// ember droplets flicking off the tip.
  static void drawFlameTongue({
    required Canvas canvas,
    required Offset base,
    required double width,
    required double height,
    required int frame,
    required int seed,
    double angle = 0.0,
    double alpha = 1.0,
    double inkScale = 1.0,
    bool showEmber = true,
    Color inkColor = comicInk,
  }) {
    if (alpha <= 0.01 || height <= 1.0 || width <= 1.0) {
      return;
    }

    final n1 = noise(frame, seed * 13 + 1);
    final n2 = noise(frame, seed * 13 + 5);
    final n3 = noise(frame, seed * 13 + 9);
    final n4 = noise(frame, seed * 13 + 17);

    final h = height * (0.86 + (n1 + 1.0) * 0.16);
    final w = width * (0.90 + (n2 + 1.0) * 0.11);
    final tipLean = w * 0.42 * n3;
    final midBend = w * 0.28 * n4;

    // Deliberately uneven brush-pen line weight (thicker on one side & base, crisp thin tip)
    final baseInk = (w * 0.13 * inkScale).clamp(2.2, 7.2);
    final swapWeight = (frame + seed).isEven;
    final leftThick = baseInk * (swapWeight ? 1.55 : 0.65);
    final rightThick = baseInk * (swapWeight ? 0.62 : 1.50);
    final topThick = baseInk * 0.55;
    final baseThick = baseInk * 1.35;

    final leftBellyY = 0.46 + n2 * 0.09;
    final rightBellyY = 0.44 - n3 * 0.09;

    canvas.save();
    canvas.translate(base.dx, base.dy);
    if (angle != 0.0) {
      canvas.rotate(angle);
    }

    // 1. Thick uneven dark-plum hand-inked outer contour
    final inkPath = _buildFlamePath(
      width: w,
      height: h,
      tipLean: tipLean * 1.04,
      midBend: midBend,
      leftExpand: leftThick,
      rightExpand: rightThick,
      topExpand: topThick,
      baseExpand: baseThick,
      leftBellyY: leftBellyY,
      rightBellyY: rightBellyY,
    );
    canvas.drawPath(
      inkPath,
      Paint()..color = inkColor.withValues(alpha: alpha * 0.96),
    );

    // 2. Outer blazing vermilion-coral cel fill
    final outerPath = _buildFlamePath(
      width: w,
      height: h,
      tipLean: tipLean,
      midBend: midBend,
      leftExpand: 0,
      rightExpand: 0,
      topExpand: 0,
      baseExpand: 0,
      leftBellyY: leftBellyY,
      rightBellyY: rightBellyY,
    );
    canvas.drawPath(
      outerPath,
      Paint()
        ..color = (n1 > 0
                ? const Color(0xFFFF404E)
                : const Color(0xFFFF5338))
            .withValues(alpha: alpha),
    );

    // 3. Mid tangerine-amber cel tongue
    final midPath = _buildFlamePath(
      width: w * 0.72,
      height: h * 0.76,
      tipLean: tipLean * 0.68 - w * 0.04 * n2,
      midBend: midBend * 0.75,
      leftExpand: 0,
      rightExpand: 0,
      topExpand: 0,
      baseExpand: -baseInk * 0.15,
      leftBellyY: 0.42 + n3 * 0.06,
      rightBellyY: 0.46 - n2 * 0.06,
    );
    canvas.drawPath(
      midPath,
      Paint()..color = const Color(0xFFFF9F1C).withValues(alpha: alpha),
    );

    // 4. Inner hot butter-gold cel core
    final corePath = _buildFlamePath(
      width: w * 0.42,
      height: h * 0.46,
      tipLean: tipLean * 0.35,
      midBend: midBend * 0.45,
      leftExpand: 0,
      rightExpand: 0,
      topExpand: 0,
      baseExpand: -baseInk * 0.25,
      leftBellyY: 0.40,
      rightBellyY: 0.42,
    );
    canvas.drawPath(
      corePath,
      Paint()..color = const Color(0xFFFFF4A8).withValues(alpha: alpha),
    );

    // 5. Detached hand-inked crackling ember bead hopping above flame tip
    if (showEmber && n4 > -0.15) {
      final emberDist = h * (1.12 + (n4 + 0.2) * 0.26);
      final emberX = tipLean * 1.18 + w * 0.26 * n1;
      final emberR = (w * (0.11 + (n2 + 1.0) * 0.04)).clamp(2.4, 7.5);
      final emberCenter = Offset(emberX, -emberDist);

      // Uneven ink halo around floating spark
      canvas.drawOval(
        Rect.fromCenter(
          center: emberCenter.translate(n3 * 1.2, 0.8),
          width: emberR * 2.55,
          height: emberR * 2.95,
        ),
        Paint()..color = inkColor.withValues(alpha: alpha * 0.94),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: emberCenter,
          width: emberR * 1.65,
          height: emberR * 2.05,
        ),
        Paint()
          ..color = (n1 > 0
                  ? const Color(0xFFFFE566)
                  : const Color(0xFFFF7A29))
              .withValues(alpha: alpha),
      );
    }

    canvas.restore();
  }

  /// Paints a fiery hand-drawn blazing eye with twin/triple flame licks,
  /// fierce angled comic brow, uneven thick ink outline, and hot gold core.
  static void drawFireEye({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double sideSign,
    required int frame,
    required int seed,
    required double alpha,
  }) {
    if (alpha <= 0.01) return;

    final n1 = noise(frame, seed * 19 + 3);
    final n2 = noise(frame, seed * 19 + 11);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // Warm fiery glow halo cast on the 3D piggy face around the eye
    canvas.drawCircle(
      Offset(0, -radius * 0.18),
      radius * 1.55,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFF8F1F).withValues(alpha: 0.42 * alpha),
            const Color(0xFFFF4252).withValues(alpha: 0.16 * alpha),
            Colors.transparent,
          ],
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: Offset(0, -radius * 0.18),
            radius: radius * 1.55,
          ),
        ),
    );

    // Secondary outer flame lick shooting upward-outward from the eye corner
    drawFlameTongue(
      canvas: canvas,
      base: Offset(sideSign * radius * 0.44, radius * 0.28),
      width: radius * 0.98,
      height: radius * 1.85,
      frame: frame,
      seed: seed + 31,
      angle: sideSign * (0.42 + n1 * 0.08),
      alpha: alpha,
      inkScale: 1.05,
      showEmber: true,
    );

    // Primary towering blazing flame eye
    drawFlameTongue(
      canvas: canvas,
      base: Offset(0, radius * 0.62),
      width: radius * 1.65,
      height: radius * 2.55,
      frame: frame,
      seed: seed + 7,
      angle: sideSign * (0.14 + n2 * 0.06),
      alpha: alpha,
      inkScale: 1.12,
      showEmber: true,
    );

    // Blazing white-gold fierce inner spark pupil right at eye center
    final coreR = radius * (0.42 + n1 * 0.06);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sideSign * radius * 0.04, radius * 0.02),
        width: coreR * 1.15,
        height: coreR * 1.45,
      ),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.94 * alpha),
    );

    // Bold hand-drawn determined brow slash (uneven tapered brush stroke!)
    final browPath = Path()
      ..moveTo(-sideSign * radius * 0.72, -radius * 0.68 + n2 * 1.5)
      ..quadraticBezierTo(
        0,
        -radius * 0.98,
        sideSign * radius * 0.88,
        -radius * 1.18 + n1 * 1.8,
      )
      ..lineTo(sideSign * radius * 0.80, -radius * 0.94 + n1 * 1.4)
      ..quadraticBezierTo(
        -sideSign * radius * 0.04,
        -radius * 0.76,
        -sideSign * radius * 0.64,
        -radius * 0.44 + n2 * 1.2,
      )
      ..close();
    canvas.drawPath(
      browPath,
      Paint()..color = comicInk.withValues(alpha: 0.94 * alpha),
    );

    canvas.restore();
  }

  /// Paints a grand, multi-layered low-FPS (~9 FPS) hand-drawn rainbow aura
  /// radiating massively behind the 3D piggy during ≥฿1,000 deposits, using
  /// thick uneven comic ink & multi-band cel illustration matching the fire FX.
  static void drawRainbowAura({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required int frame,
    required double alpha,
    required double popScale,
  }) {
    if (alpha <= 0.01) return;

    final auraScale = popScale.clamp(0.15, 1.44);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(auraScale);

    // 1. Wide luminous prismatic back-bloom radiating far across the stage
    final bloomR = radius * 3.10;
    final glowRect = Rect.fromCircle(center: Offset.zero, radius: bloomR);
    canvas.drawCircle(
      Offset.zero,
      bloomR,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFF8C4).withValues(alpha: 0.62 * alpha),
            const Color(0xFFFF7DC2).withValues(alpha: 0.34 * alpha),
            const Color(0xFF56DCFF).withValues(alpha: 0.24 * alpha),
            const Color(0xFFA77BFF).withValues(alpha: 0.14 * alpha),
            Colors.transparent,
          ],
          stops: const <double>[0.0, 0.34, 0.62, 0.84, 1.0],
        ).createShader(glowRect),
    );

    // 2. Stepped hand-drawn comic prismatic speed-ring arcs pulsing outward
    final ringInk = (radius * 0.036).clamp(2.0, 4.8);
    for (var rIdx = 0; rIdx < 2; rIdx++) {
      final ringR = radius * (1.58 + rIdx * 0.46 + (frame % 3) * 0.08);
      final ringRect = Rect.fromCircle(center: Offset.zero, radius: ringR);
      for (var arc = 0; arc < 5; arc++) {
        final nArc = noise(frame, 800 + rIdx * 31 + arc * 13);
        final startA = (arc * math.pi * 2.0 / 5.0) +
            rIdx * 0.55 +
            frame * 0.18 +
            nArc * 0.16;
        final sweepA = 0.42 + (nArc + 1.0) * 0.16;
        final ringColor =
            rainbowOuterPalette[(arc + rIdx * 3 + frame) % rainbowOuterPalette.length];

        // Uneven outer comic ink stroke behind arc
        canvas.drawArc(
          ringRect,
          startA,
          sweepA,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = ringInk * (1.85 + nArc * 0.35)
            ..color = comicInk.withValues(alpha: 0.68 * alpha),
        );
        canvas.drawArc(
          ringRect,
          startA,
          sweepA,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = ringInk * 0.92
            ..color = ringColor.withValues(alpha: 0.90 * alpha),
        );
      }
    }

    // 3. Outer Grand Layer: 18 towering hand-drawn rainbow aura plumes fanning 360°
    const outerCount = 18;
    for (var i = 0; i < outerCount; i++) {
      final colorIdx = (i + (frame ~/ 2)) % rainbowOuterPalette.length;
      final outerColor = rainbowOuterPalette[colorIdx];
      final innerColor = rainbowInnerPalette[colorIdx];

      final n1 = noise(frame, i * 23 + 4);
      final n2 = noise(frame, i * 23 + 11);
      final n3 = noise(frame, i * 23 + 19);

      final theta = (i * math.pi * 2.0 / outerCount) + n2 * 0.055;
      final baseR = radius * 0.84;
      final isHeroRay = i % 2 == 0;
      final tongueW = radius * ((isHeroRay ? 0.62 : 0.48) + (n1 + 1.0) * 0.10);
      final tongueH =
          radius * ((isHeroRay ? 1.52 : 1.12) + n3 * 0.24);

      final baseInk = (radius * 0.052).clamp(2.8, 7.0);
      final swap = (frame + i).isEven;
      final leftThick = baseInk * (swap ? 1.65 : 0.62);
      final rightThick = baseInk * (swap ? 0.60 : 1.62);

      canvas.save();
      canvas.rotate(theta);
      canvas.translate(0, -baseR);

      // Thick uneven dark-plum comic ink contour
      final inkPath = _buildFlamePath(
        width: tongueW,
        height: tongueH,
        tipLean: tongueW * 0.28 * n1,
        midBend: tongueW * 0.24 * n2,
        leftExpand: leftThick,
        rightExpand: rightThick,
        topExpand: baseInk * 0.72,
        baseExpand: baseInk * 0.85,
        leftBellyY: 0.44 + n2 * 0.09,
        rightBellyY: 0.46 - n1 * 0.09,
      );
      canvas.drawPath(
        inkPath,
        Paint()..color = comicInk.withValues(alpha: 0.92 * alpha),
      );

      // Vivid rainbow cel fill
      final fillPath = _buildFlamePath(
        width: tongueW,
        height: tongueH,
        tipLean: tongueW * 0.25 * n1,
        midBend: tongueW * 0.22 * n2,
        leftExpand: 0,
        rightExpand: 0,
        topExpand: 0,
        baseExpand: 0,
        leftBellyY: 0.44 + n2 * 0.09,
        rightBellyY: 0.46 - n1 * 0.09,
      );
      canvas.drawPath(
        fillPath,
        Paint()..color = outerColor.withValues(alpha: 0.96 * alpha),
      );

      // Bright pastel cel mid-band
      final midPath = _buildFlamePath(
        width: tongueW * 0.64,
        height: tongueH * 0.74,
        tipLean: tongueW * 0.16 * n1,
        midBend: tongueW * 0.14 * n2,
        leftExpand: 0,
        rightExpand: 0,
        topExpand: 0,
        baseExpand: 0,
        leftBellyY: 0.42,
        rightBellyY: 0.44,
      );
      canvas.drawPath(
        midPath,
        Paint()..color = innerColor.withValues(alpha: 0.94 * alpha),
      );

      // Hot luminous cream-white inner streak for dazzling grandeur
      final hotCore = _buildFlamePath(
        width: tongueW * 0.32,
        height: tongueH * 0.44,
        tipLean: tongueW * 0.08 * n1,
        midBend: tongueW * 0.07 * n2,
        leftExpand: 0,
        rightExpand: 0,
        topExpand: 0,
        baseExpand: 0,
        leftBellyY: 0.40,
        rightBellyY: 0.42,
      );
      canvas.drawPath(
        hotCore,
        Paint()..color = const Color(0xFFFFFCE0).withValues(alpha: 0.90 * alpha),
      );

      // Bold hand-inked comic starbursts & rainbow spark droplets popping off outer tips
      if (isHeroRay || n3 > -0.10) {
        final starDist = tongueH * (1.06 + (n1 + 1.0) * 0.14);
        final starS = radius * ((isHeroRay ? 0.17 : 0.12) + (i % 3) * 0.025);
        canvas.save();
        canvas.translate(tongueW * 0.24 * n1, -starDist);
        canvas.rotate(n2 * 0.65);
        _drawInkedComicStar(
          canvas: canvas,
          size: starS,
          fillColor: i.isEven
              ? const Color(0xFFFFF49C).withValues(alpha: alpha)
              : innerColor.withValues(alpha: alpha),
          inkColor: comicInk.withValues(alpha: 0.94 * alpha),
        );
        canvas.restore();
      }

      canvas.restore();
    }

    // 4. Inner Dense Crown: 12 staggered blazing rainbow tongues hugging the piggy
    const innerCount = 12;
    for (var i = 0; i < innerCount; i++) {
      final colorIdx = (i * 2 + 3 + frame) % rainbowOuterPalette.length;
      final outerColor = rainbowOuterPalette[colorIdx];
      final innerColor = rainbowInnerPalette[colorIdx];

      final n1 = noise(frame, 400 + i * 17 + 2);
      final n2 = noise(frame, 400 + i * 17 + 9);

      final theta = ((i + 0.5) * math.pi * 2.0 / innerCount) + n1 * 0.06;
      final baseR = radius * 0.74;
      final tongueW = radius * (0.48 + (n2 + 1.0) * 0.08);
      final tongueH = radius * (0.82 + (i.isEven ? 0.24 : 0.08) + n1 * 0.14);

      final baseInk = (radius * 0.042).clamp(2.3, 5.4);
      final swap = (frame + i).isOdd;

      canvas.save();
      canvas.rotate(theta);
      canvas.translate(0, -baseR);

      final inkPath = _buildFlamePath(
        width: tongueW,
        height: tongueH,
        tipLean: tongueW * 0.24 * n2,
        midBend: tongueW * 0.20 * n1,
        leftExpand: baseInk * (swap ? 1.55 : 0.60),
        rightExpand: baseInk * (swap ? 0.60 : 1.55),
        topExpand: baseInk * 0.60,
        baseExpand: baseInk * 0.70,
        leftBellyY: 0.45,
        rightBellyY: 0.45,
      );
      canvas.drawPath(
        inkPath,
        Paint()..color = comicInk.withValues(alpha: 0.90 * alpha),
      );

      final fillPath = _buildFlamePath(
        width: tongueW,
        height: tongueH,
        tipLean: tongueW * 0.22 * n2,
        midBend: tongueW * 0.18 * n1,
        leftExpand: 0,
        rightExpand: 0,
        topExpand: 0,
        baseExpand: 0,
        leftBellyY: 0.45,
        rightBellyY: 0.45,
      );
      canvas.drawPath(
        fillPath,
        Paint()..color = outerColor.withValues(alpha: 0.95 * alpha),
      );

      final corePath = _buildFlamePath(
        width: tongueW * 0.52,
        height: tongueH * 0.64,
        tipLean: tongueW * 0.12 * n2,
        midBend: tongueW * 0.10 * n1,
        leftExpand: 0,
        rightExpand: 0,
        topExpand: 0,
        baseExpand: 0,
        leftBellyY: 0.42,
        rightBellyY: 0.44,
      );
      canvas.drawPath(
        corePath,
        Paint()..color = innerColor.withValues(alpha: 0.94 * alpha),
      );

      canvas.restore();
    }

    canvas.restore();
  }

  /// Paints hand-inked low-FPS foreground rainbow aura wisps and popping stars
  /// framing the piggy's outer cheeks/flanks during ≥฿1,000 shock.
  static void drawRainbowFrontSparkles({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required int frame,
    required double alpha,
    required double popScale,
  }) {
    if (alpha <= 0.04) return;
    final s = popScale.clamp(0.3, 1.3);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(s);

    final anchors = <Offset>[
      Offset(-radius * 1.12, -radius * 0.34),
      Offset(radius * 1.14, -radius * 0.30),
      Offset(-radius * 1.02, radius * 0.52),
      Offset(radius * 1.05, radius * 0.48),
      Offset(-radius * 0.58, -radius * 1.06),
      Offset(radius * 0.62, -radius * 1.04),
    ];

    for (var i = 0; i < anchors.length; i++) {
      final n1 = noise(frame, 600 + i * 19 + 1);
      final n2 = noise(frame, 600 + i * 19 + 7);
      final pos = anchors[i].translate(n1 * radius * 0.08, n2 * radius * 0.08);
      final colorIdx = (i * 2 + frame) % rainbowOuterPalette.length;
      final starSize = radius * (0.14 + (i.isEven ? 0.04 : 0.0) + n1 * 0.025);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(n2 * 0.55);
      _drawInkedComicStar(
        canvas: canvas,
        size: starSize,
        fillColor: i.isEven
            ? const Color(0xFFFFF5A0).withValues(alpha: alpha)
            : rainbowInnerPalette[colorIdx].withValues(alpha: alpha),
        inkColor: comicInk.withValues(alpha: 0.92 * alpha),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  static void _drawInkedComicStar({
    required Canvas canvas,
    required double size,
    required Color fillColor,
    required Color inkColor,
  }) {
    Path starPath(double r) {
      final inner = r * 0.34;
      return Path()
        ..moveTo(0, -r)
        ..quadraticBezierTo(inner * 0.42, -inner * 0.42, r, 0)
        ..quadraticBezierTo(inner * 0.42, inner * 0.42, 0, r)
        ..quadraticBezierTo(-inner * 0.42, inner * 0.42, -r, 0)
        ..quadraticBezierTo(-inner * 0.42, -inner * 0.42, 0, -r)
        ..close();
    }

    // Slightly offset uneven comic ink outline behind the star
    canvas.save();
    canvas.translate(0.9, 1.1);
    canvas.drawPath(starPath(size * 1.24), Paint()..color = inkColor);
    canvas.restore();

    canvas.drawPath(starPath(size * 0.94), Paint()..color = fillColor);
  }
}
