import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/pig_customization.dart';
import '../../../../core/theme/pocket_pig_theme.dart';

/// Projected 3D point returned by the piggy bank's perspective camera.
typedef AccessoryProjectedPoint = ({Offset offset, double z, double scale});

/// Callback projecting normalized 3D coordinates `(x, y, z)` on the piggy into
/// 2D canvas coordinates with perspective scale.
typedef AccessoryProjector = AccessoryProjectedPoint Function(
  double x,
  double y,
  double z,
);

/// Handcrafted 3D Canvas painters for all 10 Headwear and 10 Eyewear items on
/// the Pocket Pig 3D character. Each accessory shares the piggy's 3D
/// perspective projection, specular lighting, and subtle live animations.
class PigAccessoriesPainter {
  const PigAccessoriesPainter._();

  static void paintHeadwear({
    required Canvas canvas,
    required PigHeadwear headwear,
    required double radius,
    required double yawAngle,
    required double earFlap,
    required double idlePhase,
    required double shockBlend,
    required AccessoryProjector project,
  }) {
    final shockHop = -shockBlend * 0.08;
    switch (headwear) {
      case PigHeadwear.none:
        return;
      case PigHeadwear.flower:
        _paintFlower(
          canvas: canvas,
          radius: radius,
          earFlap: earFlap,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.sprout:
        _paintSprout(
          canvas: canvas,
          radius: radius,
          idlePhase: idlePhase,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.ribbon:
        _paintRibbon(
          canvas: canvas,
          radius: radius,
          earFlap: earFlap,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.strawberryBeret:
        _paintStrawberryBeret(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.catHeadset:
        _paintCatHeadset(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.bucketHat:
        _paintBucketHat(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.crown:
        _paintCrown(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.wizardHat:
        _paintWizardHat(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          shockBlend: shockBlend,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.devilHorns:
        _paintDevilHorns(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockHop: shockHop,
          project: project,
        );
      case PigHeadwear.angelHalo:
        _paintAngelHalo(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          shockHop: shockHop,
          project: project,
        );
    }
  }

  static void paintEyewear({
    required Canvas canvas,
    required PigEyewear eyewear,
    required PigSkin skin,
    required double radius,
    required double idlePhase,
    required double shockBlend,
    required double shockClock,
    required double fireBlend,
    required double heartBlend,
    required AccessoryProjector project,
  }) {
    if (eyewear == PigEyewear.none) return;

    // Surreal cartoon eyewear reactions:
    // - In shockedRich: glasses pop UP onto the forehead & tilt in disbelief!
    // - In fireBlaze: glasses lift slightly so the blazing fire eyes roar clear!
    // - In heartEyes (dark shades): slide slightly down so piggy peeks over!
    final slidesDownForHearts = eyewear == PigEyewear.sunglasses ||
        eyewear == PigEyewear.pixelShades ||
        eyewear == PigEyewear.aviatorShades ||
        eyewear == PigEyewear.cyberVisor;
    final yOffset = -0.32 * shockBlend -
        0.18 * fireBlend +
        (slidesDownForHearts ? 0.15 * heartBlend : 0.0);
    final tiltAngle =
        shockBlend * (0.12 + math.sin(shockClock * 20.0) * 0.05) +
        fireBlend * 0.05 -
        heartBlend * 0.04;

    final leftP = project(-0.36, -0.15 + yOffset, 0.77);
    final rightP = project(0.36, -0.15 + yOffset, 0.77);
    final midOffset = Offset(
      (leftP.offset.dx + rightP.offset.dx) / 2,
      (leftP.offset.dy + rightP.offset.dy) / 2,
    );
    final avgScale = (leftP.scale + rightP.scale) / 2;

    canvas.save();
    canvas.translate(midOffset.dx, midOffset.dy);
    canvas.rotate(tiltAngle);
    canvas.translate(-midOffset.dx, -midOffset.dy);

    switch (eyewear) {
      case PigEyewear.none:
        break;
      case PigEyewear.cuteGlasses:
        _paintCuteGlasses(
          canvas: canvas,
          skin: skin,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.heartGlasses:
        _paintHeartGlasses(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.sunglasses:
        _paintSunglasses(
          canvas: canvas,
          skin: skin,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          avgScale: avgScale,
        );
      case PigEyewear.starShades:
        _paintStarShades(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.pixelShades:
        _paintPixelShades(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.catEyeGlasses:
        _paintCatEyeGlasses(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.aviatorShades:
        _paintAviatorShades(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
        );
      case PigEyewear.cyberVisor:
        _paintCyberVisor(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
          idlePhase: idlePhase,
        );
      case PigEyewear.steampunkGoggles:
        _paintSteampunkGoggles(
          canvas: canvas,
          radius: radius,
          leftOffset: leftP.offset,
          rightOffset: rightP.offset,
          midOffset: midOffset,
          avgScale: avgScale,
          idlePhase: idlePhase,
        );
      case PigEyewear.royalMonocle:
        _paintRoyalMonocle(
          canvas: canvas,
          radius: radius,
          rightOffset: rightP.offset,
          avgScale: avgScale,
          idlePhase: idlePhase,
        );
    }

    canvas.restore();
  }

  // =========================================================================
  // HEADWEAR PAINTERS (10 items)
  // =========================================================================

  static void _paintFlower({
    required Canvas canvas,
    required double radius,
    required double earFlap,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(-0.46, -0.58 + shockHop, 0.38);
    final s = radius * 0.24 * p.scale;
    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(-0.26 - earFlap * 0.45);

    for (final angle in const <double>[-0.8, 0.95]) {
      canvas.save();
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * 0.85, 0),
          width: s * 0.92,
          height: s * 0.44,
        ),
        Paint()..color = const Color(0xFF3DBD7E),
      );
      canvas.restore();
    }

    canvas.drawCircle(
      const Offset(0, 2.5),
      s * 0.95,
      Paint()..color = const Color(0x227D244D),
    );

    for (var i = 0; i < 5; i++) {
      final theta = (i * math.pi * 2 / 5) - math.pi / 2;
      final petalCenter = Offset(
        math.cos(theta) * s * 0.56,
        math.sin(theta) * s * 0.56,
      );
      final petalRect = Rect.fromCircle(center: petalCenter, radius: s * 0.48);
      canvas.drawCircle(
        petalCenter,
        s * 0.48,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.2, -0.2),
            colors: <Color>[Color(0xFFFFFFFF), Color(0xFFFFD3E6)],
          ).createShader(petalRect),
      );
    }

    final centerRect = Rect.fromCircle(center: Offset.zero, radius: s * 0.42);
    canvas.drawCircle(
      Offset.zero,
      s * 0.42,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: <Color>[Color(0xFFFFF6C2), Color(0xFFF3B834)],
        ).createShader(centerRect),
    );
    canvas.drawCircle(
      Offset(-s * 0.12, -s * 0.12),
      s * 0.12,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
    canvas.restore();
  }

  static void _paintSprout({
    required Canvas canvas,
    required double radius,
    required double idlePhase,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(0.32, -0.76 + shockHop, 0.24);
    final s = radius * 0.26 * p.scale;
    final sway = math.sin(idlePhase * math.pi * 2) * 0.14;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(0.14 + sway);

    // Grounded contact shadow on the pig's crown
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, s * 0.20),
        width: s * 0.70,
        height: s * 0.24,
      ),
      Paint()..color = const Color(0x28206139),
    );

    // Curved bouncy green stem
    final stemPath = Path()
      ..moveTo(0, s * 0.20)
      ..quadraticBezierTo(-s * 0.14, -s * 0.36, s * 0.04, -s * 0.84);
    canvas.drawPath(
      stemPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.20).clamp(2.6, 5.2)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2FA85F),
    );
    canvas.drawPath(
      stemPath.shift(const Offset(-0.8, -0.8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.07).clamp(1.0, 2.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFBDF7A4),
    );

    // Left & right plump glossy leaves
    for (final isLeft in const <bool>[true, false]) {
      final sign = isLeft ? -1.0 : 1.0;
      canvas.save();
      canvas.translate(s * 0.04, -s * 0.76);
      canvas.rotate(sign * (isLeft ? 0.52 : 0.42) + sway * 0.35);

      final leafPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          sign * s * 0.42,
          -s * 0.56,
          sign * s * 1.15,
          -s * 0.38,
          sign * s * 1.18,
          -s * 0.02,
        )
        ..cubicTo(
          sign * s * 0.96,
          s * 0.32,
          sign * s * 0.36,
          s * 0.28,
          0,
          0,
        )
        ..close();

      canvas.drawPath(
        leafPath.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x24155A32),
      );
      canvas.drawPath(
        leafPath,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(sign * 0.15, -0.35),
            colors: const <Color>[
              Color(0xFFD9FF9E),
              Color(0xFF56D977),
              Color(0xFF23964E),
            ],
          ).createShader(leafPath.getBounds()),
      );
      // Leaf center vein highlight
      canvas.drawLine(
        Offset(sign * s * 0.14, -s * 0.02),
        Offset(sign * s * 0.84, -s * 0.06),
        Paint()
          ..strokeWidth = (s * 0.07).clamp(1.0, 2.0)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xA6F2FFDC),
      );
      // Sparkling dewdrop on right leaf
      if (!isLeft) {
        canvas.drawCircle(
          Offset(s * 0.74, -s * 0.16),
          s * 0.11,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      }
      canvas.restore();
    }

    canvas.restore();
  }

  static void _paintRibbon({
    required Canvas canvas,
    required double radius,
    required double earFlap,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(0.46, -0.58 + shockHop, 0.38);
    final s = radius * 0.25 * p.scale;
    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(0.32 + earFlap * 0.45);

    for (final sign in const <double>[-1.0, 1.0]) {
      final tail = Path()
        ..moveTo(0, s * 0.1)
        ..quadraticBezierTo(
          sign * s * 0.35,
          s * 0.55,
          sign * s * 0.55,
          s * 0.95,
        )
        ..lineTo(sign * s * 0.22, s * 0.85)
        ..close();
      canvas.drawPath(tail, Paint()..color = const Color(0xFFD63E7D));
    }

    for (final sign in const <double>[-1.0, 1.0]) {
      final loopPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          sign * s * 0.65,
          -s * 0.85,
          sign * s * 1.45,
          -s * 0.45,
          sign * s * 1.15,
          s * 0.25,
        )
        ..cubicTo(
          sign * s * 0.95,
          s * 0.68,
          sign * s * 0.35,
          s * 0.35,
          0,
          s * 0.12,
        )
        ..close();
      canvas.drawPath(
        loopPath,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(sign * 0.2, -0.3),
            colors: const <Color>[Color(0xFFFFA5CA), Color(0xFFE04584)],
          ).createShader(loopPath.getBounds()),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sign * s * 0.62, -s * 0.22),
          width: s * 0.40,
          height: s * 0.16,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.46),
      );
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, s * 0.05),
        width: s * 0.54,
        height: s * 0.48,
      ),
      Paint()..color = const Color(0xFFF25C99),
    );
    canvas.drawCircle(
      Offset(-s * 0.08, -s * 0.05),
      s * 0.10,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  static void _paintStrawberryBeret({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(-0.34, -0.72 + shockHop * 1.25, 0.26);
    final s = radius * 0.29 * p.scale;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(-0.24 - yawAngle * 0.10 - shockBlend * 0.14);

    // Soft cast shadow beneath beret
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, s * 0.44),
        width: s * 2.25,
        height: s * 0.52,
      ),
      Paint()..color = const Color(0x2E731233),
    );

    // Darker berry underside band
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, s * 0.30),
        width: s * 2.02,
        height: s * 0.56,
      ),
      Paint()..color = const Color(0xFF9F143F),
    );

    // Plump velvety strawberry beret dome
    final domePath = Path()
      ..moveTo(-s * 1.15, s * 0.22)
      ..cubicTo(-s * 1.28, -s * 0.58, -s * 0.52, -s * 0.92, 0, -s * 0.88)
      ..cubicTo(s * 0.58, -s * 0.90, s * 1.28, -s * 0.52, s * 1.14, s * 0.22)
      ..quadraticBezierTo(0, s * 0.52, -s * 1.15, s * 0.22)
      ..close();

    canvas.drawPath(
      domePath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.34, -0.45),
          radius: 1.05,
          colors: <Color>[
            Color(0xFFFF9DB4),
            Color(0xFFF24670),
            Color(0xFFB51B48),
          ],
        ).createShader(domePath.getBounds()),
    );

    // Glossy beret highlight crescent
    canvas.save();
    canvas.translate(-s * 0.42, -s * 0.44);
    canvas.rotate(-0.32);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 0.68, height: s * 0.24),
      Paint()..color = Colors.white.withValues(alpha: 0.36),
    );
    canvas.restore();

    // Cute cream strawberry seeds
    const seeds = <Offset>[
      Offset(-0.62, -0.02),
      Offset(-0.24, 0.14),
      Offset(0.24, 0.12),
      Offset(0.64, -0.04),
      Offset(-0.44, -0.34),
      Offset(0.02, -0.18),
      Offset(0.46, -0.32),
    ];
    final seedPaint = Paint()..color = const Color(0xFFFFF3C9);
    for (final pt in seeds) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(pt.dx * s, pt.dy * s),
          width: s * 0.11,
          height: s * 0.16,
        ),
        seedPaint,
      );
    }

    // Green calyx leaf crown on top
    for (var i = 0; i < 5; i++) {
      final angle = (i * math.pi * 2 / 5) - math.pi / 2;
      canvas.save();
      canvas.translate(0, -s * 0.80);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s * 0.28, 0),
          width: s * 0.56,
          height: s * 0.24,
        ),
        Paint()..color = i.isEven ? const Color(0xFF42C478) : const Color(0xFF2EA662),
      );
      canvas.restore();
    }

    // Little curved green stalk
    final stalk = Path()
      ..moveTo(0, -s * 0.80)
      ..quadraticBezierTo(s * 0.08, -s * 1.16, s * 0.26, -s * 1.18);
    canvas.drawPath(
      stalk,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.13).clamp(2.0, 3.6)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2B9456),
    );

    canvas.restore();
  }

  static void _paintCatHeadset({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final leftCup = project(-0.84, -0.10 + shockHop * 0.6, 0.22);
    final rightCup = project(0.84, -0.10 + shockHop * 0.6, 0.22);
    final topArc = project(0.0, -1.04 + shockHop, 0.08);
    final leftEarBase = project(-0.46, -0.84 + shockHop, 0.18);
    final rightEarBase = project(0.46, -0.84 + shockHop, 0.18);

    final s = radius * 0.26 * ((leftCup.scale + rightCup.scale) * 0.5);
    // Smooth pastel RGB color cycling
    final rgbHue = (idlePhase * 360.0) % 360.0;
    final rgbColor = HSVColor.fromAHSV(1.0, rgbHue, 0.72, 1.0).toColor();
    final rgbSecondary =
        HSVColor.fromAHSV(1.0, (rgbHue + 115.0) % 360.0, 0.70, 1.0).toColor();

    // 1. Sleek headband arching smoothly over the crown
    final bandPath = Path()
      ..moveTo(leftCup.offset.dx, leftCup.offset.dy - s * 0.20)
      ..quadraticBezierTo(
        topArc.offset.dx,
        topArc.offset.dy - s * 0.34,
        rightCup.offset.dx,
        rightCup.offset.dy - s * 0.20,
      );

    canvas.drawPath(
      bandPath.shift(const Offset(0, 2.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.40).clamp(5.0, 10.5)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x28221036),
    );
    canvas.drawPath(
      bandPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.36).clamp(4.8, 9.6)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A244D),
    );
    canvas.drawPath(
      bandPath.shift(const Offset(0, -1.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.11).clamp(1.4, 3.0)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.34),
    );

    // 2. Glowing RGB Cat Ears mounted on headband
    for (final pair in <(AccessoryProjectedPoint, double)>[
      (leftEarBase, -1.0),
      (rightEarBase, 1.0),
    ]) {
      final ep = pair.$1;
      final sign = pair.$2;
      final es = radius * 0.21 * ep.scale;

      canvas.save();
      canvas.translate(ep.offset.dx, ep.offset.dy);
      canvas.rotate(sign * 0.38 - yawAngle * 0.12);

      final outerEar = Path()
        ..moveTo(-es * 0.68, es * 0.26)
        ..quadraticBezierTo(-es * 0.56, -es * 0.56, 0, -es * 0.96)
        ..quadraticBezierTo(es * 0.56, -es * 0.56, es * 0.68, es * 0.26)
        ..close();

      canvas.drawPath(
        outerEar,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF563770), Color(0xFF28163B)],
          ).createShader(outerEar.getBounds()),
      );

      final innerEar = Path()
        ..moveTo(-es * 0.38, es * 0.08)
        ..lineTo(0, -es * 0.58)
        ..lineTo(es * 0.38, es * 0.08)
        ..close();

      // Soft RGB glow inside cat ear
      canvas.drawPath(
        innerEar,
        Paint()
          ..color = rgbColor.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawPath(
        innerEar,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.white, rgbColor, rgbSecondary],
          ).createShader(innerEar.getBounds()),
      );
      canvas.restore();
    }

    // 3. Cushioned Gaming Earcups with glowing RGB LED rings
    for (final pair in <(AccessoryProjectedPoint, double)>[
      (leftCup, -1.0),
      (rightCup, 1.0),
    ]) {
      final cp = pair.$1;
      final sign = pair.$2;
      final cs = radius * 0.24 * cp.scale;

      canvas.save();
      canvas.translate(cp.offset.dx, cp.offset.dy);
      canvas.rotate(sign * 0.12);

      final cupRect = Rect.fromCenter(
        center: Offset.zero,
        width: cs * 0.72,
        height: cs * 1.18,
      );
      final cupRRect = RRect.fromRectAndRadius(cupRect, Radius.circular(cs * 0.36));

      canvas.drawRRect(
        cupRRect.shift(const Offset(0, 2.5)),
        Paint()..color = const Color(0x301B0C2B),
      );
      canvas.drawRRect(
        cupRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF5A3B75), Color(0xFF271538)],
          ).createShader(cupRect),
      );

      // Glowing RGB accent ring on outer cup
      final ringRect = Rect.fromCenter(
        center: Offset(sign * cs * 0.06, 0),
        width: cs * 0.34,
        height: cs * 0.72,
      );
      canvas.drawOval(
        ringRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cs * 0.11).clamp(1.8, 3.4)
          ..color = rgbColor,
      );
      canvas.restore();
    }
  }

  static void _paintBucketHat({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(0.32, -0.73 + shockHop * 1.25, 0.26);
    final s = radius * 0.29 * p.scale;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(0.24 - yawAngle * 0.10 + shockBlend * 0.14);

    // Shadow under brim
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, s * 0.42),
        width: s * 2.45,
        height: s * 0.62,
      ),
      Paint()..color = const Color(0x2813264F),
    );

    // Wide downward-sloping street brim
    final brimPath = Path()
      ..moveTo(-s * 1.32, s * 0.36)
      ..quadraticBezierTo(-s * 1.10, -s * 0.04, -s * 0.78, -s * 0.06)
      ..lineTo(s * 0.78, -s * 0.06)
      ..quadraticBezierTo(s * 1.10, -s * 0.04, s * 1.32, s * 0.36)
      ..quadraticBezierTo(0, s * 0.72, -s * 1.32, s * 0.36)
      ..close();

    canvas.drawPath(
      brimPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF7FAFF7), Color(0xFF3E6AC2), Color(0xFF244282)],
        ).createShader(brimPath.getBounds()),
    );

    // Crisp stitch accent curve on brim
    final stitchPath = Path()
      ..moveTo(-s * 1.06, s * 0.28)
      ..quadraticBezierTo(0, s * 0.56, s * 1.06, s * 0.28);
    canvas.drawPath(
      stitchPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Colors.white.withValues(alpha: 0.52),
    );

    // Tapered bucket crown
    final crownPath = Path()
      ..moveTo(-s * 0.80, s * 0.02)
      ..lineTo(-s * 0.64, -s * 0.74)
      ..quadraticBezierTo(0, -s * 0.90, s * 0.64, -s * 0.74)
      ..lineTo(s * 0.80, s * 0.02)
      ..quadraticBezierTo(0, s * 0.22, -s * 0.80, s * 0.02)
      ..close();

    canvas.drawPath(
      crownPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFA2C9FF), Color(0xFF5383DC), Color(0xFF2D4F96)],
        ).createShader(crownPath.getBounds()),
    );

    // Crown top highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-s * 0.14, -s * 0.73),
        width: s * 0.82,
        height: s * 0.18,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );

    // Cute mini woven piggy-patch badge on front of bucket hat
    final patchRect = Rect.fromCenter(
      center: Offset(0, -s * 0.28),
      width: s * 0.46,
      height: s * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(patchRect, Radius.circular(s * 0.14)),
      Paint()..color = const Color(0xFFFFF8FA),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -s * 0.28),
        width: s * 0.26,
        height: s * 0.17,
      ),
      Paint()..color = PocketPigColors.pinkPrimary,
    );
    for (final dx in const <double>[-0.055, 0.055]) {
      canvas.drawCircle(
        Offset(dx * s, -s * 0.28),
        s * 0.028,
        Paint()..color = const Color(0xFF7D244D),
      );
    }

    canvas.restore();
  }

  static void _paintCrown({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(-0.36, -0.74 + shockHop * 1.3, 0.30);
    final s = radius * 0.25 * p.scale;
    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(-0.26 - yawAngle * 0.12 - shockBlend * 0.16);

    final crownPath = Path()
      ..moveTo(-s * 0.92, s * 0.42)
      ..lineTo(-s * 1.08, -s * 0.46)
      ..lineTo(-s * 0.40, -s * 0.04)
      ..lineTo(0, -s * 0.72)
      ..lineTo(s * 0.40, -s * 0.04)
      ..lineTo(s * 1.08, -s * 0.46)
      ..lineTo(s * 0.92, s * 0.42)
      ..quadraticBezierTo(0, s * 0.62, -s * 0.92, s * 0.42)
      ..close();

    canvas.drawPath(
      crownPath.shift(const Offset(0, 2.5)),
      Paint()..color = const Color(0x2A7A4204),
    );
    canvas.drawPath(
      crownPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFF8C4),
            Color(0xFFFFD14D),
            Color(0xFFD68D12),
          ],
        ).createShader(crownPath.getBounds()),
    );
    canvas.drawPath(
      crownPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.65),
    );

    for (final tip in <Offset>[
      Offset(-s * 1.08, -s * 0.50),
      Offset(0, -s * 0.78),
      Offset(s * 1.08, -s * 0.50),
    ]) {
      canvas.drawCircle(
        tip,
        s * 0.16,
        Paint()..color = const Color(0xFFFFF2AD),
      );
      canvas.drawCircle(
        tip.translate(-s * 0.04, -s * 0.04),
        s * 0.06,
        Paint()..color = Colors.white,
      );
    }

    canvas.drawCircle(
      Offset(0, s * 0.18),
      s * 0.18,
      Paint()..color = PocketPigColors.pinkPrimary,
    );
    canvas.drawCircle(
      Offset(-s * 0.05, s * 0.12),
      s * 0.06,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
  }

  static void _paintWizardHat({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double shockBlend,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final p = project(-0.26, -0.78 + shockHop * 1.35, 0.24);
    final s = radius * 0.30 * p.scale;
    final charmSwing = math.sin(idlePhase * math.pi * 2) * 0.22;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(-0.20 - yawAngle * 0.12 - shockBlend * 0.15);

    // Wide mystical oval brim
    final brimRect = Rect.fromCenter(
      center: Offset(0, s * 0.26),
      width: s * 2.55,
      height: s * 0.72,
    );
    canvas.drawOval(
      brimRect.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x3016093A),
    );
    canvas.drawOval(
      brimRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF5D42B8), Color(0xFF2B1869), Color(0xFF170B3D)],
        ).createShader(brimRect),
    );
    canvas.drawOval(
      brimRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x99C4B5FD),
    );

    // Bent pointed celestial wizard spire
    final conePath = Path()
      ..moveTo(-s * 0.74, s * 0.22)
      ..quadraticBezierTo(-s * 0.56, -s * 0.68, s * 0.04, -s * 1.48)
      ..quadraticBezierTo(s * 0.56, -s * 1.66, s * 0.78, -s * 1.24)
      ..quadraticBezierTo(s * 0.42, -s * 1.26, s * 0.24, -s * 0.92)
      ..quadraticBezierTo(s * 0.56, -s * 0.44, s * 0.74, s * 0.22)
      ..quadraticBezierTo(0, s * 0.44, -s * 0.74, s * 0.22)
      ..close();

    canvas.drawPath(
      conePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF6B4FD1), Color(0xFF331E7D), Color(0xFF1A0D45)],
        ).createShader(conePath.getBounds()),
    );

    // Golden celestial ribbon hatband
    final bandPath = Path()
      ..moveTo(-s * 0.73, s * 0.16)
      ..quadraticBezierTo(0, s * 0.38, s * 0.73, s * 0.16)
      ..lineTo(s * 0.68, -s * 0.04)
      ..quadraticBezierTo(0, s * 0.18, -s * 0.68, -s * 0.04)
      ..close();
    canvas.drawPath(
      bandPath,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[Color(0xFFFFF4B8), Color(0xFFFFC93C), Color(0xFFD68B11)],
        ).createShader(bandPath.getBounds()),
    );

    // Embroidered constellation sparkles on cone
    _drawFourPointStar(canvas, Offset(-s * 0.18, -s * 0.58), s * 0.19, const Color(0xFFFFF5B8));
    _drawFourPointStar(canvas, Offset(s * 0.20, -s * 0.34), s * 0.13, const Color(0xFFE9D5FF));
    _drawFourPointStar(canvas, Offset(s * 0.06, -s * 1.02), s * 0.14, const Color(0xFFFFE580));

    // Dangling swaying golden crescent moon charm at the bent tip
    canvas.save();
    canvas.translate(s * 0.76, -s * 1.22);
    canvas.rotate(charmSwing);
    canvas.drawLine(
      Offset.zero,
      Offset(0, s * 0.34),
      Paint()
        ..strokeWidth = 1.4
        ..color = const Color(0xFFFFDF73),
    );
    // Crescent moon via two offset circles
    final moonCenter = Offset(0, s * 0.48);
    final moonPath = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moonCenter, radius: s * 0.18)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: moonCenter.translate(s * 0.09, -s * 0.04),
            radius: s * 0.15,
          ),
        ),
    );
    canvas.drawPath(moonPath, Paint()..color = const Color(0xFFFFE87C));
    canvas.restore();

    canvas.restore();
  }

  static void _paintDevilHorns({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    for (final sign in const <double>[-1.0, 1.0]) {
      final p = project(sign * 0.44, -0.68 + shockHop * 1.2, 0.34);
      final s = radius * 0.25 * p.scale;

      canvas.save();
      canvas.translate(p.offset.dx, p.offset.dy);
      canvas.rotate(sign * 0.24 - yawAngle * 0.10);

      // Contact shadow ring at base
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, s * 0.28),
          width: s * 0.76,
          height: s * 0.28,
        ),
        Paint()..color = const Color(0x36470415),
      );

      // Sculpted curved chibi devil horn
      final hornPath = Path()
        ..moveTo(-s * 0.34, s * 0.26)
        ..cubicTo(
          -s * 0.44,
          -s * 0.34,
          sign * s * 0.12,
          -s * 0.92,
          sign * s * 0.56,
          -s * 1.04,
        )
        ..cubicTo(
          sign * s * 0.44,
          -s * 0.50,
          s * 0.42,
          -s * 0.04,
          s * 0.34,
          s * 0.26,
        )
        ..quadraticBezierTo(0, s * 0.42, -s * 0.34, s * 0.26)
        ..close();

      canvas.drawPath(
        hornPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: const <Color>[
              Color(0xFF4F071A),
              Color(0xFFC9183E),
              Color(0xFFFF6B81),
            ],
          ).createShader(hornPath.getBounds()),
      );

      // Glossy rim highlight running along horn curve
      final shine = Path()
        ..moveTo(-s * 0.12, s * 0.08)
        ..quadraticBezierTo(
          sign * s * 0.08,
          -s * 0.48,
          sign * s * 0.38,
          -s * 0.84,
        );
      canvas.drawPath(
        shine,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s * 0.11).clamp(1.4, 2.8)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.52),
      );
      canvas.restore();
    }
  }

  static void _paintAngelHalo({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double shockHop,
    required AccessoryProjector project,
  }) {
    final bob = math.sin(idlePhase * math.pi * 2) * 0.055;
    final p = project(0.0, -1.04 + bob + shockHop * 1.4, 0.08);
    final s = radius * 0.46 * p.scale;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(yawAngle * 0.12);

    final haloRect = Rect.fromCenter(
      center: Offset.zero,
      width: s * 1.65,
      height: s * 0.50,
    );

    // Heavenly golden glow behind the floating halo
    canvas.drawOval(
      haloRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.32).clamp(6.0, 14.0)
        ..color = const Color(0x88FFE47A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Rich 3D golden torus ring
    canvas.drawOval(
      haloRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.18).clamp(4.0, 8.2)
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFFCE0),
            Color(0xFFFFD84D),
            Color(0xFFE69A15),
            Color(0xFFFFF4B8),
          ],
        ).createShader(haloRect),
    );

    // Bright specular inner rim shine
    canvas.drawOval(
      haloRect.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.05).clamp(1.2, 2.2)
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    // Gently pulsing mini twinkling stars around the halo
    final twinkle1 = 0.72 + math.sin(idlePhase * math.pi * 4) * 0.28;
    final twinkle2 = 0.72 + math.cos(idlePhase * math.pi * 4) * 0.28;
    _drawFourPointStar(
      canvas,
      Offset(-s * 0.96, -s * 0.12),
      s * 0.18 * twinkle1,
      const Color(0xFFFFF8CC),
    );
    _drawFourPointStar(
      canvas,
      Offset(s * 0.96, -s * 0.08),
      s * 0.15 * twinkle2,
      Colors.white,
    );
    _drawFourPointStar(
      canvas,
      Offset(s * 0.42, -s * 0.38),
      s * 0.12 * twinkle1,
      const Color(0xFFFFE680),
    );

    canvas.restore();
  }

  // =========================================================================
  // EYEWEAR PAINTERS (10 items)
  // =========================================================================

  static void _paintCuteGlasses({
    required Canvas canvas,
    required PigSkin skin,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final lensR = radius * 0.22 * avgScale;
    final frameColor = skin == PigSkin.gold
        ? const Color(0xFF6B3C08)
        : const Color(0xFF8C365C);
    final frameStroke = (radius * 0.032).clamp(2.4, 3.8);

    final bridge = Path()
      ..moveTo(leftOffset.dx + lensR * 0.92, leftOffset.dy - lensR * 0.06)
      ..quadraticBezierTo(
        midOffset.dx,
        midOffset.dy - lensR * 0.36,
        rightOffset.dx - lensR * 0.92,
        rightOffset.dy - lensR * 0.06,
      );
    canvas.drawPath(
      bridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );

    canvas.drawLine(
      leftOffset.translate(-lensR * 0.96, -lensR * 0.08),
      leftOffset.translate(-lensR * 1.42, -lensR * 0.18),
      Paint()
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );
    canvas.drawLine(
      rightOffset.translate(lensR * 0.96, -lensR * 0.08),
      rightOffset.translate(lensR * 1.42, -lensR * 0.18),
      Paint()
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final lensRect = Rect.fromCircle(center: center, radius: lensR);
      canvas.drawCircle(
        center,
        lensR,
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );

      canvas.save();
      canvas.clipPath(Path()..addOval(lensRect));
      canvas.drawLine(
        center.translate(-lensR * 0.58, -lensR * 0.65),
        center.translate(lensR * 0.15, lensR * 0.72),
        Paint()
          ..strokeWidth = lensR * 0.24
          ..color = Colors.white.withValues(alpha: 0.42),
      );
      canvas.restore();

      canvas.drawCircle(
        center,
        lensR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..color = frameColor,
      );
      canvas.drawCircle(
        center,
        lensR - frameStroke * 0.42,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  static void _paintHeartGlasses({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final s = radius * 0.26 * avgScale;
    final frameStroke = (radius * 0.036).clamp(2.6, 4.4);
    const frameColor = Color(0xFFFF4D94);

    // Rose-gold curved bridge & side arms
    final bridge = Path()
      ..moveTo(leftOffset.dx + s * 0.84, leftOffset.dy - s * 0.18)
      ..quadraticBezierTo(
        midOffset.dx,
        midOffset.dy - s * 0.42,
        rightOffset.dx - s * 0.84,
        rightOffset.dy - s * 0.18,
      );
    canvas.drawPath(
      bridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );
    canvas.drawLine(
      leftOffset.translate(-s * 0.90, -s * 0.20),
      leftOffset.translate(-s * 1.32, -s * 0.30),
      Paint()
        ..strokeWidth = frameStroke * 0.85
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );
    canvas.drawLine(
      rightOffset.translate(s * 0.90, -s * 0.20),
      rightOffset.translate(s * 1.32, -s * 0.30),
      Paint()
        ..strokeWidth = frameStroke * 0.85
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final heart = _buildHeartPath(center, s * 1.06);

      canvas.drawPath(
        heart.shift(const Offset(0, 2.2)),
        Paint()..color = const Color(0x28A61B58),
      );
      canvas.drawPath(
        heart,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0x99FF94C2), Color(0x88FF4D8E)],
          ).createShader(heart.getBounds()),
      );

      canvas.save();
      canvas.clipPath(heart);
      canvas.drawLine(
        center.translate(-s * 0.55, -s * 0.72),
        center.translate(s * 0.10, s * 0.82),
        Paint()
          ..strokeWidth = s * 0.24
          ..color = Colors.white.withValues(alpha: 0.42),
      );
      canvas.restore();

      canvas.drawPath(
        heart,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..strokeJoin = StrokeJoin.round
          ..color = frameColor,
      );
      // Tiny glossy white dot on top-left lobe
      canvas.drawCircle(
        center.translate(-s * 0.38, -s * 0.38),
        s * 0.11,
        Paint()..color = Colors.white.withValues(alpha: 0.78),
      );
    }
  }

  static void _paintSunglasses({
    required Canvas canvas,
    required PigSkin skin,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required double avgScale,
  }) {
    final lensW = radius * 0.48 * avgScale;
    final lensH = radius * 0.36 * avgScale;
    final frameStroke = (radius * 0.038).clamp(3.0, 4.6);
    final frameColor = skin == PigSkin.gold
        ? const Color(0xFF472504)
        : const Color(0xFF4F1D36);

    canvas.drawLine(
      leftOffset.translate(lensW * 0.42, -lensH * 0.24),
      rightOffset.translate(-lensW * 0.42, -lensH * 0.24),
      Paint()
        ..strokeWidth = frameStroke * 1.05
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );
    canvas.drawLine(
      leftOffset.translate(-lensW * 0.46, -lensH * 0.22),
      leftOffset.translate(-lensW * 0.74, -lensH * 0.30),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );
    canvas.drawLine(
      rightOffset.translate(lensW * 0.46, -lensH * 0.22),
      rightOffset.translate(lensW * 0.74, -lensH * 0.30),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final rect = Rect.fromCenter(center: center, width: lensW, height: lensH);
      final rRect = RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(lensH * 0.34),
        topRight: Radius.circular(lensH * 0.34),
        bottomLeft: Radius.circular(lensH * 0.56),
        bottomRight: Radius.circular(lensH * 0.56),
      );

      canvas.drawRRect(
        rRect.shift(const Offset(0, 2.5)),
        Paint()..color = const Color(0x28361023),
      );
      canvas.drawRRect(
        rRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF4B253A), Color(0xFF1F0C17)],
          ).createShader(rect),
      );

      canvas.save();
      canvas.clipRRect(rRect);
      canvas.drawLine(
        center.translate(-lensW * 0.32, -lensH * 0.55),
        center.translate(-lensW * 0.04, lensH * 0.55),
        Paint()
          ..strokeWidth = lensW * 0.14
          ..color = Colors.white.withValues(alpha: 0.36),
      );
      canvas.drawLine(
        center.translate(-lensW * 0.06, -lensH * 0.55),
        center.translate(lensW * 0.16, lensH * 0.55),
        Paint()
          ..strokeWidth = lensW * 0.06
          ..color = Colors.white.withValues(alpha: 0.28),
      );
      canvas.restore();

      canvas.drawRRect(
        rRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..color = frameColor,
      );
    }
  }

  static void _paintStarShades({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final s = radius * 0.28 * avgScale;
    final frameStroke = (radius * 0.036).clamp(2.6, 4.4);
    const frameColor = Color(0xFFFFB703);
    const frameRim = Color(0xFFCC7A00);

    // Golden bridge & side arms
    canvas.drawLine(
      leftOffset.translate(s * 0.65, -s * 0.16),
      rightOffset.translate(-s * 0.65, -s * 0.16),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = frameRim,
    );
    canvas.drawLine(
      leftOffset.translate(-s * 0.88, -s * 0.22),
      leftOffset.translate(-s * 1.28, -s * 0.30),
      Paint()
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameRim,
    );
    canvas.drawLine(
      rightOffset.translate(s * 0.88, -s * 0.22),
      rightOffset.translate(s * 1.28, -s * 0.30),
      Paint()
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameRim,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final star = _buildStarPath(center, outerR: s * 1.06, innerR: s * 0.52);

      canvas.drawPath(
        star.shift(const Offset(0, 2.4)),
        Paint()..color = const Color(0x288C4A00),
      );
      canvas.drawPath(
        star,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xCCFFE380), Color(0xCCFF8C42)],
          ).createShader(star.getBounds()),
      );

      canvas.save();
      canvas.clipPath(star);
      canvas.drawLine(
        center.translate(-s * 0.52, -s * 0.85),
        center.translate(s * 0.12, s * 0.85),
        Paint()
          ..strokeWidth = s * 0.22
          ..color = Colors.white.withValues(alpha: 0.48),
      );
      canvas.restore();

      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..strokeJoin = StrokeJoin.round
          ..color = frameColor,
      );
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white.withValues(alpha: 0.72),
      );
    }
  }

  static void _paintPixelShades({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final totalW = (rightOffset.dx - leftOffset.dx) * 1.92;
    final px = (totalW / 18.0).clamp(2.2, 10.0);
    final topY = midOffset.dy - px * 2.2;
    final leftX = midOffset.dx - px * 9.0;

    final darkPaint = Paint()..color = const Color(0xFF15131E);
    final shadowPaint = Paint()..color = const Color(0x2B15131E);
    final glintPaint = Paint()..color = Colors.white;

    void block(int gx, int gy, int gw, int gh, Paint paint) {
      final rect = Rect.fromLTWH(
        leftX + gx * px,
        topY + gy * px,
        gw * px + 0.35,
        gh * px + 0.35,
      );
      canvas.drawRect(rect, paint);
    }

    // Subtle pixel drop shadow
    canvas.save();
    canvas.translate(0, px * 0.45);
    block(0, 0, 18, 1, shadowPaint);
    block(1, 1, 7, 1, shadowPaint);
    block(10, 1, 7, 1, shadowPaint);
    block(2, 2, 5, 1, shadowPaint);
    block(11, 2, 5, 1, shadowPaint);
    block(3, 3, 3, 1, shadowPaint);
    block(12, 3, 3, 1, shadowPaint);
    canvas.restore();

    // Crisp 8-bit "Deal With It" pixel shades silhouette
    block(0, 0, 18, 1, darkPaint);
    block(1, 1, 7, 1, darkPaint);
    block(10, 1, 7, 1, darkPaint);
    block(2, 2, 5, 1, darkPaint);
    block(11, 2, 5, 1, darkPaint);
    block(3, 3, 3, 1, darkPaint);
    block(12, 3, 3, 1, darkPaint);

    // Classic diagonal white pixel glint bars on both lenses
    for (final baseCol in const <int>[2, 11]) {
      block(baseCol, 1, 1, 1, glintPaint);
      block(baseCol + 1, 2, 1, 1, glintPaint);
      block(baseCol + 2, 1, 1, 1, glintPaint);
      block(baseCol + 3, 2, 1, 1, glintPaint);
    }
  }

  static void _paintCatEyeGlasses({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final w = radius * 0.48 * avgScale;
    final h = radius * 0.33 * avgScale;
    final frameStroke = (radius * 0.036).clamp(2.6, 4.4);
    const frameColor = Color(0xFF8338EC);

    final bridge = Path()
      ..moveTo(leftOffset.dx + w * 0.42, leftOffset.dy - h * 0.16)
      ..quadraticBezierTo(
        midOffset.dx,
        midOffset.dy - h * 0.44,
        rightOffset.dx - w * 0.42,
        rightOffset.dy - h * 0.16,
      );
    canvas.drawPath(
      bridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameStroke * 0.9
        ..strokeCap = StrokeCap.round
        ..color = frameColor,
    );

    for (final pair in <(Offset, double)>[
      (leftOffset, -1.0),
      (rightOffset, 1.0),
    ]) {
      final c = pair.$1;
      final sign = pair.$2;

      final catPath = Path()
        ..moveTo(c.dx - sign * w * 0.44, c.dy - h * 0.16)
        ..quadraticBezierTo(
          c.dx,
          c.dy - h * 0.34,
          c.dx + sign * w * 0.62,
          c.dy - h * 0.56,
        )
        ..cubicTo(
          c.dx + sign * w * 0.56,
          c.dy + h * 0.36,
          c.dx + sign * w * 0.14,
          c.dy + h * 0.56,
          c.dx - sign * w * 0.14,
          c.dy + h * 0.48,
        )
        ..cubicTo(
          c.dx - sign * w * 0.44,
          c.dy + h * 0.38,
          c.dx - sign * w * 0.50,
          c.dy + h * 0.04,
          c.dx - sign * w * 0.44,
          c.dy - h * 0.16,
        )
        ..close();

      canvas.drawPath(
        catPath.shift(const Offset(0, 2.2)),
        Paint()..color = const Color(0x2843147A),
      );
      canvas.drawPath(
        catPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0x66E4C1F9), Color(0x55FF99C8)],
          ).createShader(catPath.getBounds()),
      );

      canvas.save();
      canvas.clipPath(catPath);
      canvas.drawLine(
        c.translate(-w * 0.25, -h * 0.65),
        c.translate(w * 0.10, h * 0.65),
        Paint()
          ..strokeWidth = w * 0.14
          ..color = Colors.white.withValues(alpha: 0.42),
      );
      canvas.restore();

      canvas.drawPath(
        catPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..strokeJoin = StrokeJoin.round
          ..color = frameColor,
      );

      // Tiny pearl stud on the upswept wing tip
      final wingTip = Offset(c.dx + sign * w * 0.54, c.dy - h * 0.48);
      canvas.drawCircle(wingTip, h * 0.14, Paint()..color = Colors.white);
      canvas.drawCircle(
        wingTip,
        h * 0.14,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0xFFD6A8FF),
      );
    }
  }

  static void _paintAviatorShades({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
  }) {
    final w = radius * 0.48 * avgScale;
    final h = radius * 0.40 * avgScale;
    final frameStroke = (radius * 0.028).clamp(2.2, 3.6);
    const goldFrame = Color(0xFFE6AA22);

    // Classic aviator double brow bar + nose bridge
    canvas.drawLine(
      leftOffset.translate(w * 0.34, -h * 0.44),
      rightOffset.translate(-w * 0.34, -h * 0.44),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = goldFrame,
    );
    canvas.drawLine(
      leftOffset.translate(w * 0.42, -h * 0.22),
      rightOffset.translate(-w * 0.42, -h * 0.22),
      Paint()
        ..strokeWidth = frameStroke * 0.85
        ..strokeCap = StrokeCap.round
        ..color = goldFrame,
    );
    canvas.drawLine(
      leftOffset.translate(-w * 0.48, -h * 0.34),
      leftOffset.translate(-w * 0.76, -h * 0.40),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = goldFrame,
    );
    canvas.drawLine(
      rightOffset.translate(w * 0.48, -h * 0.34),
      rightOffset.translate(w * 0.76, -h * 0.40),
      Paint()
        ..strokeWidth = frameStroke
        ..strokeCap = StrokeCap.round
        ..color = goldFrame,
    );

    for (final pair in <(Offset, double)>[
      (leftOffset, -1.0),
      (rightOffset, 1.0),
    ]) {
      final c = pair.$1;
      final sign = pair.$2;

      // Iconic teardrop aviator silhouette
      final lensPath = Path()
        ..moveTo(c.dx - sign * w * 0.44, c.dy - h * 0.38)
        ..quadraticBezierTo(
          c.dx,
          c.dy - h * 0.48,
          c.dx + sign * w * 0.48,
          c.dy - h * 0.34,
        )
        ..cubicTo(
          c.dx + sign * w * 0.56,
          c.dy + h * 0.16,
          c.dx + sign * w * 0.34,
          c.dy + h * 0.58,
          c.dx + sign * w * 0.04,
          c.dy + h * 0.56,
        )
        ..cubicTo(
          c.dx - sign * w * 0.34,
          c.dy + h * 0.52,
          c.dx - sign * w * 0.52,
          c.dy + h * 0.02,
          c.dx - sign * w * 0.44,
          c.dy - h * 0.38,
        )
        ..close();

      canvas.drawPath(
        lensPath.shift(const Offset(0, 2.4)),
        Paint()..color = const Color(0x28062B30),
      );
      canvas.drawPath(
        lensPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF4AF2C5),
              Color(0xFF108587),
              Color(0xFF0A2E4D),
            ],
          ).createShader(lensPath.getBounds()),
      );

      canvas.save();
      canvas.clipPath(lensPath);
      canvas.drawLine(
        c.translate(-w * 0.34, -h * 0.55),
        c.translate(-w * 0.02, h * 0.62),
        Paint()
          ..strokeWidth = w * 0.16
          ..color = Colors.white.withValues(alpha: 0.40),
      );
      canvas.restore();

      canvas.drawPath(
        lensPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameStroke
          ..color = goldFrame,
      );
    }
  }

  static void _paintCyberVisor({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
    required double idlePhase,
  }) {
    final visorW = (rightOffset.dx - leftOffset.dx) + radius * 0.56 * avgScale;
    final visorH = radius * 0.36 * avgScale;
    final rect = Rect.fromCenter(center: midOffset, width: visorW, height: visorH);

    // Sleek wraparound cyberpunk shield with nose notch
    final visorPath = Path()
      ..moveTo(rect.left + visorW * 0.08, rect.top + visorH * 0.08)
      ..quadraticBezierTo(midOffset.dx, rect.top - visorH * 0.16, rect.right - visorW * 0.08, rect.top + visorH * 0.08)
      ..lineTo(rect.right, rect.top + visorH * 0.38)
      ..quadraticBezierTo(rect.right - visorW * 0.04, rect.bottom, rect.right - visorW * 0.22, rect.bottom)
      ..lineTo(midOffset.dx + visorW * 0.09, rect.bottom - visorH * 0.06)
      ..quadraticBezierTo(midOffset.dx, rect.bottom - visorH * 0.36, midOffset.dx - visorW * 0.09, rect.bottom - visorH * 0.06)
      ..lineTo(rect.left + visorW * 0.22, rect.bottom)
      ..quadraticBezierTo(rect.left + visorW * 0.04, rect.bottom, rect.left, rect.top + visorH * 0.38)
      ..close();

    // Neon cyan outer glow
    canvas.drawPath(
      visorPath,
      Paint()
        ..color = const Color(0x6600F5FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // Holographic cyan -> violet -> magenta translucent fill
    canvas.drawPath(
      visorPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xD600E5FF),
            Color(0xD66C5CE7),
            Color(0xD6FF3CAC),
          ],
        ).createShader(rect),
    );

    // Animated scanning laser beam + subtle HUD scanlines clipped inside visor
    canvas.save();
    canvas.clipPath(visorPath);
    final scanX = rect.left + ((idlePhase * 1.4) % 1.0) * (visorW + visorH) - visorH * 0.5;
    canvas.drawLine(
      Offset(scanX, rect.top - 6),
      Offset(scanX - visorH * 0.45, rect.bottom + 6),
      Paint()
        ..strokeWidth = visorH * 0.26
        ..color = Colors.white.withValues(alpha: 0.44),
    );
    // Subtle HUD horizontal reticle line
    canvas.drawLine(
      Offset(rect.left, midOffset.dy - visorH * 0.05),
      Offset(rect.right, midOffset.dy - visorH * 0.05),
      Paint()
        ..strokeWidth = 1.0
        ..color = const Color(0x66E0FFFF),
    );
    canvas.restore();

    // Crisp luminous neon rim
    canvas.drawPath(
      visorPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (radius * 0.028).clamp(2.2, 3.6)
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFBDFBFF),
    );

    // Metallic cyber side ear-mounts
    for (final sign in const <double>[-1.0, 1.0]) {
      final mountCenter = Offset(
        midOffset.dx + sign * (visorW * 0.50),
        midOffset.dy - visorH * 0.04,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: mountCenter, width: visorH * 0.24, height: visorH * 0.46),
          Radius.circular(visorH * 0.08),
        ),
        Paint()..color = const Color(0xFF282046),
      );
    }
  }

  static void _paintSteampunkGoggles({
    required Canvas canvas,
    required double radius,
    required Offset leftOffset,
    required Offset rightOffset,
    required Offset midOffset,
    required double avgScale,
    required double idlePhase,
  }) {
    final lensR = radius * 0.23 * avgScale;
    final brassStroke = (radius * 0.056).clamp(4.0, 7.2);

    // Vintage chocolate leather strap
    canvas.drawLine(
      leftOffset.translate(-lensR * 1.48, -lensR * 0.06),
      rightOffset.translate(lensR * 1.48, -lensR * 0.06),
      Paint()
        ..strokeWidth = (lensR * 0.48).clamp(5.0, 10.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF5C3317),
    );

    // Double brass nose bridge
    canvas.drawLine(
      leftOffset.translate(lensR * 0.85, -lensR * 0.14),
      rightOffset.translate(-lensR * 0.85, -lensR * 0.14),
      Paint()
        ..strokeWidth = brassStroke * 0.55
        ..color = const Color(0xFFD99534),
    );

    // Slowly rotating decorative miniature brass cogwheel on right goggle
    final gearCenter = rightOffset.translate(lensR * 0.94, -lensR * 0.78);
    _drawMiniGear(
      canvas: canvas,
      center: gearCenter,
      outerR: lensR * 0.42,
      rotation: idlePhase * math.pi * 2,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final lensRect = Rect.fromCircle(center: center, radius: lensR);

      // Drop shadow
      canvas.drawCircle(
        center.translate(0, 2.5),
        lensR + brassStroke * 0.45,
        Paint()..color = const Color(0x33381B07),
      );

      // Luminous turquoise domed glass lens
      canvas.drawCircle(
        center,
        lensR,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.35),
            colors: <Color>[
              Color(0xCCF2FFFF),
              Color(0xCC5CE1E6),
              Color(0xCC197B8C),
            ],
          ).createShader(lensRect),
      );

      // Domed bubble reflection
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(-lensR * 0.30, -lensR * 0.34),
          width: lensR * 0.56,
          height: lensR * 0.30,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );

      // Thick riveted brass-copper goggle housing ring
      canvas.drawCircle(
        center,
        lensR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = brassStroke
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFFFE59E),
              Color(0xFFC9822B),
              Color(0xFF6E3B0E),
            ],
          ).createShader(lensRect.inflate(brassStroke)),
      );

      // 4 miniature rivets around brass housing
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + math.pi / 4;
        canvas.drawCircle(
          center.translate(math.cos(a) * lensR, math.sin(a) * lensR),
          (brassStroke * 0.24).clamp(1.2, 2.2),
          Paint()..color = const Color(0xFFFFF1C2),
        );
      }
    }
  }

  static void _paintRoyalMonocle({
    required Canvas canvas,
    required double radius,
    required Offset rightOffset,
    required double avgScale,
    required double idlePhase,
  }) {
    final lensR = radius * 0.24 * avgScale;
    final frameStroke = (radius * 0.036).clamp(2.6, 4.4);

    // Gracefully draped golden beaded chain to the right cheek
    final chainStart = rightOffset.translate(lensR * 0.96, lensR * 0.16);
    final chainEnd = rightOffset.translate(lensR * 1.46, lensR * 1.65);
    final chainCtrl = rightOffset.translate(lensR * 1.05, lensR * 1.32);

    final chainPath = Path()
      ..moveTo(chainStart.dx, chainStart.dy)
      ..quadraticBezierTo(chainCtrl.dx, chainCtrl.dy, chainEnd.dx, chainEnd.dy);
    canvas.drawPath(
      chainPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFE8AE25),
    );
    // Tiny golden beads along the chain
    for (var i = 1; i <= 5; i++) {
      final t = i / 6.0;
      final inv = 1.0 - t;
      final bx = inv * inv * chainStart.dx + 2 * inv * t * chainCtrl.dx + t * t * chainEnd.dx;
      final by = inv * inv * chainStart.dy + 2 * inv * t * chainCtrl.dy + t * t * chainEnd.dy;
      canvas.drawCircle(
        Offset(bx, by),
        (lensR * 0.075).clamp(1.3, 2.4),
        Paint()..color = const Color(0xFFFFE78C),
      );
    }
    // Tiny ruby clasp charm at chain end
    canvas.drawCircle(
      chainEnd,
      (lensR * 0.13).clamp(2.2, 4.0),
      Paint()..color = PocketPigColors.pinkPrimary,
    );

    // Subtle arcane violet aura glow behind lens
    final lensRect = Rect.fromCircle(center: rightOffset, radius: lensR);
    canvas.drawCircle(
      rightOffset,
      lensR * 1.12,
      Paint()
        ..color = const Color(0x38B983FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Translucent arcane-amethyst crystal lens
    canvas.drawCircle(
      rightOffset,
      lensR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: <Color>[
            Color(0x55FFFFFF),
            Color(0x55D8B4FE),
            Color(0x668B5CF6),
          ],
        ).createShader(lensRect),
    );

    // Ornate double-beveled golden filigree rim
    canvas.drawCircle(
      rightOffset,
      lensR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameStroke
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFF6BD),
            Color(0xFFF4B92E),
            Color(0xFFB06F08),
          ],
        ).createShader(lensRect.inflate(frameStroke)),
    );
    canvas.drawCircle(
      rightOffset,
      lensR - frameStroke * 0.55,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.72),
    );

    // Twinkling arcane star glint on the monocle rim
    final pulse = 0.74 + math.sin(idlePhase * math.pi * 4) * 0.26;
    _drawFourPointStar(
      canvas,
      rightOffset.translate(-lensR * 0.55, -lensR * 0.55),
      lensR * 0.34 * pulse,
      const Color(0xFFFFF8CC),
    );
  }

  // =========================================================================
  // SHARED GEOMETRY HELPERS
  // =========================================================================

  static Path _buildHeartPath(Offset center, double s) {
    return Path()
      ..moveTo(center.dx, center.dy + s * 0.72)
      ..cubicTo(
        center.dx - s * 1.05,
        center.dy + s * 0.16,
        center.dx - s * 0.96,
        center.dy - s * 0.76,
        center.dx - s * 0.38,
        center.dy - s * 0.68,
      )
      ..cubicTo(
        center.dx - s * 0.12,
        center.dy - s * 0.64,
        center.dx,
        center.dy - s * 0.34,
        center.dx,
        center.dy - s * 0.34,
      )
      ..cubicTo(
        center.dx,
        center.dy - s * 0.34,
        center.dx + s * 0.12,
        center.dy - s * 0.64,
        center.dx + s * 0.38,
        center.dy - s * 0.68,
      )
      ..cubicTo(
        center.dx + s * 0.96,
        center.dy - s * 0.76,
        center.dx + s * 1.05,
        center.dy + s * 0.16,
        center.dx,
        center.dy + s * 0.72,
      )
      ..close();
  }

  static Path _buildStarPath(
    Offset center, {
    required double outerR,
    required double innerR,
  }) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = (i * math.pi / 5) - math.pi / 2;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  static void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
  ) {
    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + size, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + size)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - size, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - size)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  static void _drawMiniGear({
    required Canvas canvas,
    required Offset center,
    required double outerR,
    required double rotation,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    const teeth = 8;
    final path = Path();
    final innerR = outerR * 0.72;
    for (var i = 0; i < teeth * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = (i * math.pi) / teeth;
      final pt = Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFD6902E));
    canvas.drawCircle(
      Offset.zero,
      outerR * 0.34,
      Paint()..color = const Color(0xFF5C3317),
    );
    canvas.restore();
  }
}
