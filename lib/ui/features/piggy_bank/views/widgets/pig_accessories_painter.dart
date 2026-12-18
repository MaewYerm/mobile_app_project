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
/// the Pocket Pig 3D character.
///
/// Full-head hats split into [paintHeadwearBack] (drawn behind the piggy's
/// ears & head silhouette) and [paintHeadwearFront] (drawn over the forehead
/// with curved ambient-occlusion cast shadows) so every hat looks genuinely
/// worn around the 3D skull rather than pasted on top.
class PigAccessoriesPainter {
  const PigAccessoriesPainter._();

  /// Computes a gentle celebratory lift when the piggy jumps after catching
  /// money, giving worn hats natural physical follow-through.
  static double _hatHopOffset({
    required double shockBlend,
    required double celebrateT,
  }) {
    final shockLift = -shockBlend * 0.08;
    if (celebrateT <= 0.14 || celebrateT >= 0.72) return shockLift;
    final u = ((celebrateT - 0.14) / 0.58).clamp(0.0, 1.0);
    return shockLift - math.sin(u * math.pi) * 0.075;
  }

  /// Back layer of 3D headwear drawn BEHIND the piggy's ears & body so wide
  /// brims, rear crown rims, and headset backs wrap genuinely around the head.
  static void paintHeadwearBack({
    required Canvas canvas,
    required PigHeadwear headwear,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double shockBlend,
    required double celebrateT,
    required AccessoryProjector project,
  }) {
    final hop = _hatHopOffset(shockBlend: shockBlend, celebrateT: celebrateT);
    switch (headwear) {
      case PigHeadwear.strawberryBeret:
        _paintStrawberryBeretBack(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          hop: hop,
          project: project,
        );
      case PigHeadwear.bucketHat:
        _paintBucketHatBack(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          hop: hop,
          project: project,
        );
      case PigHeadwear.wizardHat:
        _paintWizardHatBack(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          hop: hop,
          project: project,
        );
      case PigHeadwear.crown:
        _paintCrownBack(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          hop: hop,
          project: project,
        );
      case PigHeadwear.catHeadset:
        _paintCatHeadsetBack(
          canvas: canvas,
          radius: radius,
          hop: hop,
          project: project,
        );
      case PigHeadwear.none:
      case PigHeadwear.flower:
      case PigHeadwear.sprout:
      case PigHeadwear.ribbon:
      case PigHeadwear.devilHorns:
      case PigHeadwear.angelHalo:
        return;
    }
  }

  /// Front layer of 3D headwear drawn OVER the piggy's head/forehead with
  /// grounded cast shadows, curved forehead fit, and rich 3D shading.
  static void paintHeadwearFront({
    required Canvas canvas,
    required PigHeadwear headwear,
    required double radius,
    required double yawAngle,
    required double earFlap,
    required double idlePhase,
    required double shockBlend,
    required double celebrateT,
    required AccessoryProjector project,
  }) {
    final hop = _hatHopOffset(shockBlend: shockBlend, celebrateT: celebrateT);
    switch (headwear) {
      case PigHeadwear.none:
        return;
      case PigHeadwear.flower:
        _paintFlower(
          canvas: canvas,
          radius: radius,
          earFlap: earFlap,
          hop: hop * 0.7,
          project: project,
        );
      case PigHeadwear.sprout:
        _paintSprout(
          canvas: canvas,
          radius: radius,
          idlePhase: idlePhase,
          hop: hop * 0.6,
          project: project,
        );
      case PigHeadwear.ribbon:
        _paintRibbon(
          canvas: canvas,
          radius: radius,
          earFlap: earFlap,
          hop: hop * 0.7,
          project: project,
        );
      case PigHeadwear.strawberryBeret:
        _paintStrawberryBeretFront(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          hop: hop,
          project: project,
        );
      case PigHeadwear.catHeadset:
        _paintCatHeadsetFront(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          hop: hop * 0.6,
          project: project,
        );
      case PigHeadwear.bucketHat:
        _paintBucketHatFront(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          hop: hop,
          project: project,
        );
      case PigHeadwear.crown:
        _paintCrownFront(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          shockBlend: shockBlend,
          hop: hop,
          project: project,
        );
      case PigHeadwear.wizardHat:
        _paintWizardHatFront(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          shockBlend: shockBlend,
          hop: hop,
          project: project,
        );
      case PigHeadwear.devilHorns:
        _paintDevilHorns(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          hop: hop * 0.5,
          project: project,
        );
      case PigHeadwear.angelHalo:
        _paintAngelHalo(
          canvas: canvas,
          radius: radius,
          yawAngle: yawAngle,
          idlePhase: idlePhase,
          hop: hop * 1.15,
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
  // 1. FLOWER (Tucked naturally behind/onto left ear base)
  // =========================================================================

  static void _paintFlower({
    required Canvas canvas,
    required double radius,
    required double earFlap,
    required double hop,
    required AccessoryProjector project,
  }) {
    final p = project(-0.50, -0.58 + hop, 0.36);
    final s = radius * 0.27 * p.scale;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(-0.28 - earFlap * 0.45);

    // Soft curved shadow hugging the ear & temple curve
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.08, s * 0.16),
        width: s * 2.15,
        height: s * 1.65,
      ),
      Paint()
        ..color = const Color(0x287D244D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Lush emerald tucked leaves wrapping around the ear base
    for (final spec in const <({double angle, double len, Color c})>[
      (angle: -1.05, len: 1.02, c: Color(0xFF2FA86C)),
      (angle: 0.72, len: 1.06, c: Color(0xFF42C47F)),
      (angle: 2.35, len: 0.86, c: Color(0xFF28965E)),
    ]) {
      canvas.save();
      canvas.rotate(spec.angle);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(s * 0.55 * spec.len, -s * 0.34, s * 1.18 * spec.len, 0)
        ..quadraticBezierTo(s * 0.55 * spec.len, s * 0.34, 0, 0)
        ..close();
      canvas.drawPath(leaf, Paint()..color = spec.c);
      canvas.drawLine(
        Offset(s * 0.18, 0),
        Offset(s * 0.88 * spec.len, 0),
        Paint()
          ..strokeWidth = 1.1
          ..color = const Color(0x88D9FFE8),
      );
      canvas.restore();
    }

    // Layered sakura blossom petals with soft 3D depth shading
    for (var i = 0; i < 5; i++) {
      final theta = (i * math.pi * 2 / 5) - math.pi / 2;
      canvas.save();
      canvas.rotate(theta);
      final petalRect = Rect.fromCenter(
        center: Offset(s * 0.52, 0),
        width: s * 0.92,
        height: s * 0.76,
      );
      canvas.drawOval(
        petalRect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.25),
            colors: <Color>[Color(0xFFFFFFFF), Color(0xFFFFD8EB), Color(0xFFFFA8CE)],
          ).createShader(petalRect),
      );
      canvas.restore();
    }

    // Golden honey center + tiny pollen dots
    final centerRect = Rect.fromCircle(center: Offset.zero, radius: s * 0.38);
    canvas.drawCircle(
      Offset.zero,
      s * 0.38,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: <Color>[Color(0xFFFFF8C9), Color(0xFFF6B932), Color(0xFFD48914)],
        ).createShader(centerRect),
    );
    canvas.drawCircle(
      Offset(-s * 0.11, -s * 0.11),
      s * 0.11,
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
    canvas.restore();
  }

  // =========================================================================
  // 2. SPROUT (Rooted into a tiny recessed dimple on the piggy's crown)
  // =========================================================================

  static void _paintSprout({
    required Canvas canvas,
    required double radius,
    required double idlePhase,
    required double hop,
    required AccessoryProjector project,
  }) {
    final root = project(0.24, -0.84 + hop, 0.16);
    final s = radius * 0.30 * root.scale;
    final sway = math.sin(idlePhase * math.pi * 2) * 0.14;

    canvas.save();
    canvas.translate(root.offset.dx, root.offset.dy);

    // Tiny grounded recessed root dimple on the ceramic crown
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, s * 0.06), width: s * 0.44, height: s * 0.16),
      Paint()..color = const Color(0x364A1530),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, s * 0.04), width: s * 0.28, height: s * 0.10),
      Paint()..color = const Color(0xFF1D6E3C),
    );

    canvas.rotate(0.08 + sway);

    // Plump tapered curved sprout stem
    final stemPath = Path()
      ..moveTo(-s * 0.07, s * 0.05)
      ..quadraticBezierTo(-s * 0.18, -s * 0.46, 0, -s * 0.90)
      ..quadraticBezierTo(s * 0.08, -s * 0.46, s * 0.08, s * 0.05)
      ..close();
    canvas.drawPath(
      stemPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[Color(0xFF218749), Color(0xFF4AD273), Color(0xFFA7F38E)],
        ).createShader(stemPath.getBounds()),
    );

    // Two sculpted 3D curled leaves
    for (final isLeft in const <bool>[true, false]) {
      final sign = isLeft ? -1.0 : 1.0;
      canvas.save();
      canvas.translate(0, -s * 0.84);
      canvas.rotate(sign * (isLeft ? 0.48 : 0.36) + sway * 0.35);

      final leafPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          sign * s * 0.40,
          -s * 0.62,
          sign * s * 1.24,
          -s * 0.42,
          sign * s * 1.28,
          -s * 0.02,
        )
        ..cubicTo(
          sign * s * 1.02,
          s * 0.36,
          sign * s * 0.38,
          s * 0.30,
          0,
          0,
        )
        ..close();

      canvas.drawPath(
        leafPath.shift(const Offset(0, 2.2)),
        Paint()..color = const Color(0x2813542C),
      );
      canvas.drawPath(
        leafPath,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(sign * 0.16, -0.35),
            colors: const <Color>[
              Color(0xFFE3FFAA),
              Color(0xFF56DB76),
              Color(0xFF1F8E49),
            ],
          ).createShader(leafPath.getBounds()),
      );
      canvas.drawLine(
        Offset(sign * s * 0.14, -s * 0.02),
        Offset(sign * s * 0.90, -s * 0.05),
        Paint()
          ..strokeWidth = (s * 0.065).clamp(1.1, 2.2)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xB8F5FFE0),
      );
      if (!isLeft) {
        canvas.drawCircle(
          Offset(s * 0.78, -s * 0.17),
          s * 0.11,
          Paint()..color = Colors.white.withValues(alpha: 0.88),
        );
      }
      canvas.restore();
    }

    canvas.restore();
  }

  // =========================================================================
  // 3. RIBBON (Plush satin bow clipped snugly onto right ear base)
  // =========================================================================

  static void _paintRibbon({
    required Canvas canvas,
    required double radius,
    required double earFlap,
    required double hop,
    required AccessoryProjector project,
  }) {
    final p = project(0.50, -0.58 + hop, 0.36);
    final s = radius * 0.28 * p.scale;

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(0.32 + earFlap * 0.45);

    // Soft cast shadow hugging the ear curve
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, s * 0.24), width: s * 2.20, height: s * 1.15),
      Paint()
        ..color = const Color(0x2C7A1B47)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Notched ribbon tails draping downward over the ear edge
    for (final sign in const <double>[-1.0, 1.0]) {
      final tail = Path()
        ..moveTo(0, s * 0.08)
        ..quadraticBezierTo(sign * s * 0.42, s * 0.56, sign * s * 0.64, s * 1.05)
        ..lineTo(sign * s * 0.38, s * 0.90)
        ..lineTo(sign * s * 0.20, s * 1.04)
        ..quadraticBezierTo(sign * s * 0.12, s * 0.54, 0, s * 0.14)
        ..close();
      canvas.drawPath(
        tail,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFFE03E80), Color(0xFFB52261)],
          ).createShader(tail.getBounds()),
      );
    }

    // Lush 3D pleated satin loops
    for (final sign in const <double>[-1.0, 1.0]) {
      final loopPath = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          sign * s * 0.66,
          -s * 0.92,
          sign * s * 1.54,
          -s * 0.48,
          sign * s * 1.24,
          s * 0.26,
        )
        ..cubicTo(
          sign * s * 1.00,
          s * 0.72,
          sign * s * 0.36,
          s * 0.38,
          0,
          s * 0.14,
        )
        ..close();
      canvas.drawPath(
        loopPath,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(sign * 0.22, -0.32),
            colors: const <Color>[
              Color(0xFFFFB8D6),
              Color(0xFFF65C9B),
              Color(0xFFC42A6B),
            ],
          ).createShader(loopPath.getBounds()),
      );
      // Inner fabric crease line
      canvas.drawLine(
        Offset(sign * s * 0.20, s * 0.02),
        Offset(sign * s * 0.76, -s * 0.04),
        Paint()
          ..strokeWidth = (s * 0.08).clamp(1.2, 2.2)
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x5596174B),
      );
      // Glossy satin highlight
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sign * s * 0.64, -s * 0.26),
          width: s * 0.44,
          height: s * 0.16,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.48),
      );
    }

    // Center wrapped satin knot
    final knotRect = Rect.fromCenter(
      center: Offset(0, s * 0.05),
      width: s * 0.56,
      height: s * 0.52,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(knotRect, Radius.circular(s * 0.22)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.30),
          colors: <Color>[Color(0xFFFFA5CA), Color(0xFFEA4688), Color(0xFFBD2262)],
        ).createShader(knotRect),
    );
    canvas.restore();
  }

  // =========================================================================
  // 4. STRAWBERRY BERET (Full-head plush draped French beret wrapping skull!)
  // =========================================================================

  static void _paintStrawberryBeretBack({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double hop,
    required AccessoryProjector project,
  }) {
    final center = project(-0.08, -0.78 + hop, -0.10);
    final s = radius * center.scale;

    canvas.save();
    canvas.translate(center.offset.dx, center.offset.dy);
    canvas.rotate(-0.13 - yawAngle * 0.08);

    // Back puffed underside of the beret visible behind the piggy's silhouette & ears
    final backPuff = Path()
      ..moveTo(-s * 1.18, s * 0.28)
      ..cubicTo(-s * 1.32, -s * 0.42, -s * 0.55, -s * 0.64, 0, -s * 0.60)
      ..cubicTo(s * 0.62, -s * 0.58, s * 1.18, -s * 0.34, s * 1.06, s * 0.28)
      ..quadraticBezierTo(0, s * 0.56, -s * 1.18, s * 0.28)
      ..close();
    canvas.drawPath(backPuff, Paint()..color = const Color(0xFF8C1036));
    canvas.restore();
  }

  static void _paintStrawberryBeretFront({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double hop,
    required AccessoryProjector project,
  }) {
    final leftRim = project(-0.88, -0.44 + hop, 0.40);
    final midRim = project(-0.04, -0.58 + hop, 0.62);
    final rightRim = project(0.84, -0.46 + hop, 0.38);
    final crownTop = project(-0.10, -1.16 + hop, 0.14);
    final s = radius * midRim.scale;

    // 1. Curved soft ambient-occlusion forehead shadow cast onto the piggy
    final shadowPath = Path()
      ..moveTo(leftRim.offset.dx + s * 0.06, leftRim.offset.dy + s * 0.04)
      ..quadraticBezierTo(
        midRim.offset.dx,
        midRim.offset.dy + s * 0.16,
        rightRim.offset.dx - s * 0.06,
        rightRim.offset.dy + s * 0.04,
      );
    canvas.drawPath(
      shadowPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.18
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x366B0E2D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    canvas.save();
    canvas.translate(midRim.offset.dx, midRim.offset.dy);
    canvas.rotate(-0.11 - yawAngle * 0.09 - shockBlend * 0.08);
    canvas.translate(-midRim.offset.dx, -midRim.offset.dy);

    // 2. Snug ribbed velvet beret headband hugging the curved forehead
    final bandPath = Path()
      ..moveTo(leftRim.offset.dx, leftRim.offset.dy)
      ..quadraticBezierTo(
        midRim.offset.dx,
        midRim.offset.dy + s * 0.07,
        rightRim.offset.dx,
        rightRim.offset.dy,
      )
      ..lineTo(rightRim.offset.dx - s * 0.04, rightRim.offset.dy - s * 0.14)
      ..quadraticBezierTo(
        midRim.offset.dx,
        midRim.offset.dy - s * 0.08,
        leftRim.offset.dx + s * 0.04,
        leftRim.offset.dy - s * 0.14,
      )
      ..close();
    canvas.drawPath(
      bandPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFC21D4E), Color(0xFF941139)],
        ).createShader(bandPath.getBounds()),
    );

    // 3. Full-head billowing plush strawberry beret dome draping stylishly left
    final lx = leftRim.offset.dx;
    final ly = leftRim.offset.dy;
    final rx = rightRim.offset.dx;
    final ry = rightRim.offset.dy;
    final mx = midRim.offset.dx;
    final my = midRim.offset.dy;
    final ty = crownTop.offset.dy;

    final domePath = Path()
      ..moveTo(lx - s * 0.04, ly - s * 0.08)
      ..cubicTo(
        lx - s * 0.42,
        ly - s * 0.56,
        mx - s * 0.72,
        ty - s * 0.06,
        mx - s * 0.06,
        ty,
      )
      ..cubicTo(
        mx + s * 0.66,
        ty + s * 0.02,
        rx + s * 0.34,
        ry - s * 0.48,
        rx + s * 0.02,
        ry - s * 0.08,
      )
      ..quadraticBezierTo(mx, my + s * 0.04, lx - s * 0.04, ly - s * 0.08)
      ..close();

    final domeRect = domePath.getBounds();
    canvas.drawPath(
      domePath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.28, -0.46),
          radius: 1.05,
          colors: <Color>[
            Color(0xFFFFA3B8),
            Color(0xFFF34A74),
            Color(0xFFC41F4F),
            Color(0xFF941139),
          ],
          stops: <double>[0.0, 0.38, 0.78, 1.0],
        ).createShader(domeRect),
    );

    // Subtle soft beret fabric fold crease on the draped left side
    final foldPath = Path()
      ..moveTo(lx - s * 0.14, ly - s * 0.24)
      ..quadraticBezierTo(mx - s * 0.42, my - s * 0.14, mx - s * 0.10, my - s * 0.18);
    canvas.drawPath(
      foldPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.045).clamp(1.6, 3.2)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x45800D30),
    );

    // Glossy plush top highlight
    canvas.save();
    canvas.translate(mx - s * 0.30, ty + s * 0.22);
    canvas.rotate(-0.20);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 0.56, height: s * 0.16),
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );
    canvas.restore();

    // Embroidered cream strawberry seeds following dome curvature
    final seedPaint = Paint()..color = const Color(0xFFFFF3C9);
    const seedCoords = <({double dx, double dy, double rot})>[
      (dx: -0.64, dy: -0.22, rot: 0.26),
      (dx: -0.34, dy: -0.14, rot: 0.12),
      (dx: 0.02, dy: -0.12, rot: 0.0),
      (dx: 0.36, dy: -0.15, rot: -0.12),
      (dx: 0.64, dy: -0.24, rot: -0.26),
      (dx: -0.46, dy: -0.36, rot: 0.18),
      (dx: -0.14, dy: -0.34, rot: 0.05),
      (dx: 0.22, dy: -0.35, rot: -0.08),
      (dx: 0.50, dy: -0.38, rot: -0.20),
    ];
    for (final sd in seedCoords) {
      canvas.save();
      canvas.translate(mx + sd.dx * s, my + sd.dy * s);
      canvas.rotate(sd.rot);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s * 0.065, height: s * 0.105),
        seedPaint,
      );
      canvas.restore();
    }

    // 4. Lush 5-leaf green strawberry calyx rosette + curved stem on the beret crown
    final calyxCenter = Offset(mx - s * 0.06, ty + s * 0.04);
    for (var i = 0; i < 5; i++) {
      final angle = (i * math.pi * 2 / 5) - math.pi / 2 + 0.18;
      canvas.save();
      canvas.translate(calyxCenter.dx, calyxCenter.dy);
      canvas.rotate(angle);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(s * 0.18, -s * 0.11, s * 0.36, 0)
        ..quadraticBezierTo(s * 0.18, s * 0.11, 0, 0)
        ..close();
      canvas.drawPath(
        leaf,
        Paint()
          ..color = i.isEven ? const Color(0xFF47CC7D) : const Color(0xFF2EA460),
      );
      canvas.restore();
    }
    final stalk = Path()
      ..moveTo(calyxCenter.dx, calyxCenter.dy)
      ..quadraticBezierTo(
        calyxCenter.dx + s * 0.06,
        calyxCenter.dy - s * 0.24,
        calyxCenter.dx + s * 0.18,
        calyxCenter.dy - s * 0.25,
      );
    canvas.drawPath(
      stalk,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.065).clamp(2.2, 4.2)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF288E53),
    );

    canvas.restore();
  }

  // =========================================================================
  // 5. GAMING CAT HEADSET (Snug padded over-ear headphones + boom mic + RGB)
  // =========================================================================

  static void _paintCatHeadsetBack({
    required Canvas canvas,
    required double radius,
    required double hop,
    required AccessoryProjector project,
  }) {
    final leftCup = project(-0.96, -0.02 + hop * 0.5, -0.04);
    final rightCup = project(0.96, -0.02 + hop * 0.5, -0.04);
    final topBand = project(0.0, -1.04 + hop, -0.10);
    final s = radius * ((leftCup.scale + rightCup.scale) * 0.5);

    // Subtle back-side headband thickness hugging behind the ears
    final rearBand = Path()
      ..moveTo(leftCup.offset.dx, leftCup.offset.dy)
      ..cubicTo(
        leftCup.offset.dx - s * 0.06,
        topBand.offset.dy + s * 0.16,
        rightCup.offset.dx + s * 0.06,
        topBand.offset.dy + s * 0.16,
        rightCup.offset.dx,
        rightCup.offset.dy,
      );
    canvas.drawPath(
      rearBand,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.18).clamp(6.0, 14.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF231133),
    );
  }

  static void _paintCatHeadsetFront({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double hop,
    required AccessoryProjector project,
  }) {
    final leftCup = project(-0.96, -0.02 + hop * 0.5, 0.24);
    final rightCup = project(0.96, -0.02 + hop * 0.5, 0.24);
    final leftMid = project(-0.84, -0.68 + hop * 0.8, 0.18);
    final rightMid = project(0.84, -0.68 + hop * 0.8, 0.18);
    final topArc = project(0.0, -1.02 + hop, 0.16);
    final leftCatEar = project(-0.46, -0.94 + hop, 0.18);
    final rightCatEar = project(0.46, -0.94 + hop, 0.18);

    final s = radius * ((leftCup.scale + rightCup.scale) * 0.5);
    final rgbHue = (idlePhase * 360.0) % 360.0;
    final rgbColor = HSVColor.fromAHSV(1.0, rgbHue, 0.74, 1.0).toColor();
    final rgbSecondary =
        HSVColor.fromAHSV(1.0, (rgbHue + 110.0) % 360.0, 0.72, 1.0).toColor();

    // 1. Thick plush over-head studio band closely contouring the piggy's skull
    final bandPath = Path()
      ..moveTo(leftCup.offset.dx, leftCup.offset.dy - s * 0.12)
      ..cubicTo(
        leftMid.offset.dx - s * 0.12,
        leftMid.offset.dy - s * 0.08,
        topArc.offset.dx - s * 0.44,
        topArc.offset.dy,
        topArc.offset.dx,
        topArc.offset.dy,
      )
      ..cubicTo(
        topArc.offset.dx + s * 0.44,
        topArc.offset.dy,
        rightMid.offset.dx + s * 0.12,
        rightMid.offset.dy - s * 0.08,
        rightCup.offset.dx,
        rightCup.offset.dy - s * 0.12,
      );

    // Contact shadow of headband onto crown
    canvas.drawPath(
      bandPath.shift(Offset(0, s * 0.045)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.18).clamp(6.0, 14.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x32210D33)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Soft pink underside memory-foam head cushion touching the crown
    canvas.drawPath(
      bandPath.shift(Offset(0, s * 0.032)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.11).clamp(3.6, 8.5)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFB8D6),
    );
    // Matte dark-violet sculpted outer headband shell
    canvas.drawPath(
      bandPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.15).clamp(5.4, 12.2)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3E2654),
    );
    // Sleek glossy specular ridge along top of headband
    canvas.drawPath(
      bandPath.shift(Offset(0, -s * 0.025)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.038).clamp(1.4, 3.0)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.42),
    );

    // 2. Sculpted 3D RGB Cat Ears clipped cleanly onto the headband
    for (final pair in <(AccessoryProjectedPoint, double)>[
      (leftCatEar, -1.0),
      (rightCatEar, 1.0),
    ]) {
      final ep = pair.$1;
      final sign = pair.$2;
      final es = radius * 0.25 * ep.scale;

      canvas.save();
      canvas.translate(ep.offset.dx, ep.offset.dy);
      canvas.rotate(sign * 0.36 - yawAngle * 0.10);

      final outerEar = Path()
        ..moveTo(-es * 0.72, es * 0.24)
        ..quadraticBezierTo(-es * 0.56, -es * 0.58, 0, -es * 0.98)
        ..quadraticBezierTo(es * 0.56, -es * 0.58, es * 0.72, es * 0.24)
        ..close();

      canvas.drawPath(
        outerEar,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF644382), Color(0xFF2B1740)],
          ).createShader(outerEar.getBounds()),
      );

      final innerEar = Path()
        ..moveTo(-es * 0.40, es * 0.08)
        ..lineTo(0, -es * 0.62)
        ..lineTo(es * 0.40, es * 0.08)
        ..close();

      canvas.drawPath(
        innerEar,
        Paint()
          ..color = rgbColor.withValues(alpha: 0.60)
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

    // 3. Plush Over-Ear Clamping Earcups hugging the sides of the piggy's head
    for (final pair in <(AccessoryProjectedPoint, double)>[
      (leftCup, -1.0),
      (rightCup, 1.0),
    ]) {
      final cp = pair.$1;
      final sign = pair.$2;
      final cs = radius * 0.31 * cp.scale;

      canvas.save();
      canvas.translate(cp.offset.dx, cp.offset.dy);
      canvas.rotate(sign * 0.08);

      // Soft cheek-clamping contact shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-sign * cs * 0.22, cs * 0.05),
          width: cs * 0.58,
          height: cs * 1.32,
        ),
        Paint()
          ..color = const Color(0x36200A30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      // Plush pastel-pink inner earpad cushion pressed snugly against head
      final padRect = Rect.fromCenter(
        center: Offset(-sign * cs * 0.14, 0),
        width: cs * 0.48,
        height: cs * 1.24,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(padRect, Radius.circular(cs * 0.24)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFFFFD1E5), Color(0xFFE68BB2)],
          ).createShader(padRect),
      );

      // Sleek matte-plum outer acoustic shell
      final cupRect = Rect.fromCenter(
        center: Offset(sign * cs * 0.08, 0),
        width: cs * 0.64,
        height: cs * 1.18,
      );
      final cupRRect = RRect.fromRectAndRadius(cupRect, Radius.circular(cs * 0.32));
      canvas.drawRRect(
        cupRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF6B488A), Color(0xFF311B47), Color(0xFF1E0E2E)],
          ).createShader(cupRect),
      );

      // Glowing RGB LED halo on earcup face
      final ringRect = Rect.fromCenter(
        center: Offset(sign * cs * 0.14, 0),
        width: cs * 0.30,
        height: cs * 0.70,
      );
      canvas.drawOval(
        ringRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cs * 0.12).clamp(2.0, 4.0)
          ..color = rgbColor.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawOval(
        ringRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cs * 0.09).clamp(1.8, 3.2)
          ..color = rgbColor,
      );
      canvas.restore();
    }

    // 4. Sleek curved boom microphone from left earcup toward piggy's cheek
    final micTip = project(-0.48, 0.34 + hop * 0.4, 0.68);
    final micStart = leftCup.offset.translate(s * 0.04, s * 0.22);
    final micCtrl = Offset(
      (micStart.dx + micTip.offset.dx) * 0.5 - s * 0.12,
      micTip.offset.dy + s * 0.08,
    );
    final micPath = Path()
      ..moveTo(micStart.dx, micStart.dy)
      ..quadraticBezierTo(micCtrl.dx, micCtrl.dy, micTip.offset.dx, micTip.offset.dy);
    canvas.drawPath(
      micPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.048).clamp(2.0, 3.8)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF341E4A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: micTip.offset, width: s * 0.15, height: s * 0.10),
      Paint()..color = const Color(0xFF28153B),
    );
    canvas.drawCircle(
      micTip.offset.translate(s * 0.03, 0),
      (s * 0.028).clamp(1.4, 2.6),
      Paint()..color = rgbColor,
    );
  }

  // =========================================================================
  // 6. STREETWEAR BUCKET HAT (Full-head fitted bucket hat wrapping 360°!)
  // =========================================================================

  static void _paintBucketHatBack({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double hop,
    required AccessoryProjector project,
  }) {
    final backCenter = project(0.0, -0.58 + hop, -0.18);
    final s = radius * backCenter.scale;

    canvas.save();
    canvas.translate(backCenter.offset.dx, backCenter.offset.dy);
    canvas.rotate(-yawAngle * 0.08);

    // Dark-denim back brim underside wrapping cleanly behind the ears & skull
    final backBrim = Rect.fromCenter(
      center: Offset(0, s * 0.12),
      width: s * 2.52,
      height: s * 0.86,
    );
    canvas.drawOval(
      backBrim,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF1F386E), Color(0xFF14264D)],
        ).createShader(backBrim),
    );
    canvas.restore();
  }

  static void _paintBucketHatFront({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double hop,
    required AccessoryProjector project,
  }) {
    final leftBrim = project(-1.18, -0.34 + hop, 0.34);
    final rightBrim = project(1.18, -0.34 + hop, 0.34);
    final midForehead = project(0.0, -0.46 + hop, 0.62);
    final leftCrownBase = project(-0.82, -0.58 + hop, 0.38);
    final rightCrownBase = project(0.82, -0.58 + hop, 0.38);
    final crownTop = project(0.0, -1.16 + hop, 0.16);
    final s = radius * midForehead.scale;

    // 1. Soft curved brim shadow cast directly onto the piggy's forehead above the eyes
    final browShadow = Path()
      ..moveTo(leftCrownBase.offset.dx, leftCrownBase.offset.dy + s * 0.18)
      ..quadraticBezierTo(
        midForehead.offset.dx,
        midForehead.offset.dy + s * 0.14,
        rightCrownBase.offset.dx,
        rightCrownBase.offset.dy + s * 0.18,
      );
    canvas.drawPath(
      browShadow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.22
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x3611244D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    canvas.save();
    canvas.translate(midForehead.offset.dx, midForehead.offset.dy);
    canvas.rotate(-yawAngle * 0.08 + shockBlend * 0.07);
    canvas.translate(-midForehead.offset.dx, -midForehead.offset.dy);

    final mx = midForehead.offset.dx;
    final my = midForehead.offset.dy;

    // 2. Wide downward-sloping front denim brim curving snugly around the brow
    final brimPath = Path()
      ..moveTo(leftBrim.offset.dx, leftBrim.offset.dy)
      ..quadraticBezierTo(
        leftCrownBase.offset.dx - s * 0.14,
        leftCrownBase.offset.dy + s * 0.02,
        leftCrownBase.offset.dx,
        leftCrownBase.offset.dy,
      )
      ..quadraticBezierTo(mx, my - s * 0.22, rightCrownBase.offset.dx, rightCrownBase.offset.dy)
      ..quadraticBezierTo(
        rightCrownBase.offset.dx + s * 0.14,
        rightCrownBase.offset.dy + s * 0.02,
        rightBrim.offset.dx,
        rightBrim.offset.dy,
      )
      ..quadraticBezierTo(mx, my + s * 0.20, leftBrim.offset.dx, leftBrim.offset.dy)
      ..close();

    canvas.drawPath(
      brimPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF7FAFF7), Color(0xFF4270CA), Color(0xFF234080)],
        ).createShader(brimPath.getBounds()),
    );

    // 3 concentric stitched bucket-hat brim ribs!
    for (final t in const <double>[0.32, 0.58, 0.82]) {
      final lx = leftCrownBase.offset.dx + (leftBrim.offset.dx - leftCrownBase.offset.dx) * t;
      final ly = leftCrownBase.offset.dy + (leftBrim.offset.dy - leftCrownBase.offset.dy) * t;
      final rx = rightCrownBase.offset.dx + (rightBrim.offset.dx - rightCrownBase.offset.dx) * t;
      final ry = rightCrownBase.offset.dy + (rightBrim.offset.dy - rightCrownBase.offset.dy) * t;
      final ctrlY = my - s * 0.16 + s * 0.30 * t;
      final rib = Path()
        ..moveTo(lx, ly)
        ..quadraticBezierTo(mx, ctrlY, rx, ry);
      canvas.drawPath(
        rib,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15
          ..color = Colors.white.withValues(alpha: 0.32),
      );
    }

    // 3. Full-width tapered denim bucket crown seated firmly over the skull
    final topY = crownTop.offset.dy;
    final crownPath = Path()
      ..moveTo(leftCrownBase.offset.dx, leftCrownBase.offset.dy + s * 0.02)
      ..lineTo(mx - s * 0.66, topY + s * 0.08)
      ..quadraticBezierTo(mx, topY - s * 0.06, mx + s * 0.66, topY + s * 0.08)
      ..lineTo(rightCrownBase.offset.dx, rightCrownBase.offset.dy + s * 0.02)
      ..quadraticBezierTo(mx, my - s * 0.08, leftCrownBase.offset.dx, leftCrownBase.offset.dy + s * 0.02)
      ..close();

    canvas.drawPath(
      crownPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFA8CEFF), Color(0xFF5686E0), Color(0xFF2B4D96)],
        ).createShader(crownPath.getBounds()),
    );

    // Subtle stitched brim-to-crown seam line
    final seam = Path()
      ..moveTo(leftCrownBase.offset.dx, leftCrownBase.offset.dy + s * 0.01)
      ..quadraticBezierTo(mx, my - s * 0.09, rightCrownBase.offset.dx, rightCrownBase.offset.dy + s * 0.01);
    canvas.drawPath(
      seam,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x66172B59),
    );

    // Flat stitched top oval sheen
    canvas.drawOval(
      Rect.fromCenter(center: Offset(mx - s * 0.08, topY + s * 0.06), width: s * 0.88, height: s * 0.14),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Tiny metal vent eyelets on the left & right sides of the crown
    for (final sign in const <double>[-1.0, 1.0]) {
      final eyelet = Offset(mx + sign * s * 0.50, (my + topY) * 0.5 - s * 0.02);
      canvas.drawCircle(eyelet, (s * 0.042).clamp(2.0, 3.8), Paint()..color = const Color(0xFF1A2F5C));
      canvas.drawCircle(
        eyelet,
        (s * 0.042).clamp(2.0, 3.8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFD6E6FF),
      );
    }

    // Adorable woven mini piggy-snout streetwear patch stitched on center front
    final patchCenter = Offset(mx, (my + topY) * 0.5 + s * 0.04);
    final patchRect = Rect.fromCenter(center: patchCenter, width: s * 0.36, height: s * 0.26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(patchRect, Radius.circular(s * 0.09)),
      Paint()..color = const Color(0xFFFFF8FA),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(patchRect, Radius.circular(s * 0.09)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFF284685),
    );
    canvas.drawOval(
      Rect.fromCenter(center: patchCenter, width: s * 0.20, height: s * 0.13),
      Paint()..color = PocketPigColors.pinkPrimary,
    );
    for (final dx in const <double>[-0.042, 0.042]) {
      canvas.drawCircle(
        patchCenter.translate(dx * s, 0),
        (s * 0.021).clamp(1.1, 2.0),
        Paint()..color = const Color(0xFF7D244D),
      );
    }

    canvas.restore();
  }

  // =========================================================================
  // 7. ROYAL CROWN (3D wraparound gold band + inner crimson velvet dome!)
  // =========================================================================

  static void _paintCrownBack({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double hop,
    required AccessoryProjector project,
  }) {
    final center = project(0.0, -0.84 + hop, -0.02);
    final s = radius * 0.54 * center.scale;

    canvas.save();
    canvas.translate(center.offset.dx, center.offset.dy);
    canvas.rotate(-yawAngle * 0.08);

    // Back dark-gold inner ring visible behind the velvet cushion
    final backBand = Path()
      ..moveTo(-s * 1.18, s * 0.28)
      ..lineTo(-s * 1.10, -s * 0.38)
      ..lineTo(-s * 0.55, -s * 0.18)
      ..lineTo(0, -s * 0.54)
      ..lineTo(s * 0.55, -s * 0.18)
      ..lineTo(s * 1.10, -s * 0.38)
      ..lineTo(s * 1.18, s * 0.28)
      ..close();
    canvas.drawPath(backBand, Paint()..color = const Color(0xFF995D08));

    // Plush royal crimson velvet dome nested inside the circular gold crown
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.08), width: s * 2.02, height: s * 1.04),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          colors: <Color>[Color(0xFFE6396E), Color(0xFFA81546), Color(0xFF630928)],
        ).createShader(Rect.fromCenter(center: Offset(0, -s * 0.08), width: s * 2.02, height: s * 1.04)),
    );

    canvas.restore();
  }

  static void _paintCrownFront({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double shockBlend,
    required double hop,
    required AccessoryProjector project,
  }) {
    final center = project(0.0, -0.80 + hop, 0.28);
    final s = radius * 0.56 * center.scale;

    canvas.save();
    canvas.translate(center.offset.dx, center.offset.dy);
    canvas.rotate(-yawAngle * 0.10 - shockBlend * 0.10);

    // Soft curved shadow seated right on the piggy's crown dome
    final seatShadow = Path()
      ..moveTo(-s * 1.16, s * 0.28)
      ..quadraticBezierTo(0, s * 0.60, s * 1.16, s * 0.28);
    canvas.drawPath(
      seatShadow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.20
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x38693604)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Sculpted 5-point wraparound golden front crown
    final crownPath = Path()
      ..moveTo(-s * 1.14, s * 0.24)
      ..lineTo(-s * 1.24, -s * 0.50)
      ..lineTo(-s * 0.72, -s * 0.10)
      ..lineTo(-s * 0.56, -s * 0.66)
      ..lineTo(-s * 0.24, -s * 0.12)
      ..lineTo(0, -s * 0.84)
      ..lineTo(s * 0.24, -s * 0.12)
      ..lineTo(s * 0.56, -s * 0.66)
      ..lineTo(s * 0.72, -s * 0.10)
      ..lineTo(s * 1.24, -s * 0.50)
      ..lineTo(s * 1.14, s * 0.24)
      ..quadraticBezierTo(0, s * 0.58, -s * 1.14, s * 0.24)
      ..close();

    canvas.drawPath(
      crownPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFFCE0),
            Color(0xFFFFD857),
            Color(0xFFEDA31A),
            Color(0xFFB56E08),
          ],
          stops: <double>[0.0, 0.35, 0.72, 1.0],
        ).createShader(crownPath.getBounds()),
    );
    canvas.drawPath(
      crownPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.72),
    );

    // Beveled golden lower headband ridge wrapping around the forehead
    final rimPath = Path()
      ..moveTo(-s * 1.12, s * 0.08)
      ..quadraticBezierTo(0, s * 0.40, s * 1.12, s * 0.08);
    canvas.drawPath(
      rimPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.08).clamp(1.6, 3.2)
        ..color = const Color(0x88FFF6BF),
    );

    // Luminous pearls atop all 5 crown tips
    for (final tip in <Offset>[
      Offset(-s * 1.24, -s * 0.54),
      Offset(-s * 0.56, -s * 0.70),
      Offset(0, -s * 0.89),
      Offset(s * 0.56, -s * 0.70),
      Offset(s * 1.24, -s * 0.54),
    ]) {
      canvas.drawCircle(tip, s * 0.11, Paint()..color = const Color(0xFFFFF4BD));
      canvas.drawCircle(
        tip.translate(-s * 0.03, -s * 0.03),
        s * 0.04,
        Paint()..color = Colors.white,
      );
    }

    // Center pink diamond gem + twin emerald side gems on the curved band
    _drawGem(canvas, Offset(0, s * 0.18), s * 0.16, PocketPigColors.pinkPrimary);
    _drawGem(canvas, Offset(-s * 0.56, s * 0.12), s * 0.11, const Color(0xFF2FC27B));
    _drawGem(canvas, Offset(s * 0.56, s * 0.12), s * 0.11, const Color(0xFF2FC27B));

    canvas.restore();
  }

  // =========================================================================
  // 8. CELESTIAL WIZARD HAT (Grand full-head fitted witch/wizard hat!)
  // =========================================================================

  static void _paintWizardHatBack({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double hop,
    required AccessoryProjector project,
  }) {
    final backBrimCenter = project(0.0, -0.58 + hop, -0.18);
    final s = radius * backBrimCenter.scale;

    canvas.save();
    canvas.translate(backBrimCenter.offset.dx, backBrimCenter.offset.dy);
    canvas.rotate(-yawAngle * 0.08);

    // Wide celestial back brim wrapping completely behind the piggy's ears & skull
    final backRect = Rect.fromCenter(
      center: Offset(0, s * 0.06),
      width: s * 2.86,
      height: s * 0.94,
    );
    canvas.drawOval(
      backRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF281563), Color(0xFF130836)],
        ).createShader(backRect),
    );
    canvas.drawOval(
      backRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x88FFD970),
    );
    canvas.restore();
  }

  static void _paintWizardHatFront({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double shockBlend,
    required double hop,
    required AccessoryProjector project,
  }) {
    final leftTip = project(-1.38, -0.36 + hop, 0.26);
    final rightTip = project(1.38, -0.36 + hop, 0.26);
    final midForehead = project(0.0, -0.46 + hop, 0.62);
    final leftBase = project(-0.80, -0.58 + hop, 0.36);
    final rightBase = project(0.80, -0.58 + hop, 0.36);
    final spireTop = project(0.08, -1.48 + hop, 0.14);
    final s = radius * midForehead.scale;
    final charmSwing = math.sin(idlePhase * math.pi * 2) * 0.20;

    // 1. Curved mystical forehead cast shadow right above the eyes
    final browShadow = Path()
      ..moveTo(leftBase.offset.dx, leftBase.offset.dy + s * 0.16)
      ..quadraticBezierTo(
        midForehead.offset.dx,
        midForehead.offset.dy + s * 0.15,
        rightBase.offset.dx,
        rightBase.offset.dy + s * 0.16,
      );
    canvas.drawPath(
      browShadow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.22
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x3B130638)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    canvas.save();
    canvas.translate(midForehead.offset.dx, midForehead.offset.dy);
    canvas.rotate(-yawAngle * 0.09 - shockBlend * 0.08);
    canvas.translate(-midForehead.offset.dx, -midForehead.offset.dy);

    final mx = midForehead.offset.dx;
    final my = midForehead.offset.dy;

    // 2. Wide, whimsically wavy front wizard brim curving around the brow
    final brimPath = Path()
      ..moveTo(leftTip.offset.dx, leftTip.offset.dy)
      ..cubicTo(
        leftBase.offset.dx - s * 0.24,
        leftBase.offset.dy + s * 0.02,
        leftBase.offset.dx,
        leftBase.offset.dy - s * 0.04,
        mx,
        my - s * 0.22,
      )
      ..cubicTo(
        rightBase.offset.dx,
        rightBase.offset.dy - s * 0.04,
        rightBase.offset.dx + s * 0.24,
        rightBase.offset.dy + s * 0.02,
        rightTip.offset.dx,
        rightTip.offset.dy,
      )
      ..cubicTo(
        mx + s * 0.56,
        my + s * 0.18,
        mx - s * 0.56,
        my + s * 0.18,
        leftTip.offset.dx,
        leftTip.offset.dy,
      )
      ..close();

    canvas.drawPath(
      brimPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF5D42B8), Color(0xFF2D1970), Color(0xFF170B3E)],
        ).createShader(brimPath.getBounds()),
    );
    // Golden embroidered brim trim
    final brimTrim = Path()
      ..moveTo(leftTip.offset.dx + s * 0.04, leftTip.offset.dy + s * 0.01)
      ..cubicTo(
        mx - s * 0.54,
        my + s * 0.17,
        mx + s * 0.54,
        my + s * 0.17,
        rightTip.offset.dx - s * 0.04,
        rightTip.offset.dy + s * 0.01,
      );
    canvas.drawPath(
      brimTrim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.036).clamp(1.6, 2.8)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFDF73),
    );

    // 3. Tall, softly bent celestial wizard cone seated full-width on the crown
    final tipX = spireTop.offset.dx;
    final tipY = spireTop.offset.dy;
    final bentTip = Offset(tipX + s * 0.56, tipY + s * 0.22);

    final conePath = Path()
      ..moveTo(leftBase.offset.dx, leftBase.offset.dy + s * 0.04)
      ..cubicTo(
        leftBase.offset.dx + s * 0.12,
        my - s * 0.62,
        tipX - s * 0.32,
        tipY - s * 0.04,
        tipX + s * 0.04,
        tipY,
      )
      ..quadraticBezierTo(tipX + s * 0.44, tipY - s * 0.06, bentTip.dx, bentTip.dy)
      ..quadraticBezierTo(tipX + s * 0.28, tipY + s * 0.22, tipX + s * 0.22, tipY + s * 0.44)
      ..cubicTo(
        rightBase.offset.dx - s * 0.10,
        my - s * 0.52,
        rightBase.offset.dx - s * 0.02,
        rightBase.offset.dy - s * 0.12,
        rightBase.offset.dx,
        rightBase.offset.dy + s * 0.04,
      )
      ..quadraticBezierTo(mx, my - s * 0.04, leftBase.offset.dx, leftBase.offset.dy + s * 0.04)
      ..close();

    canvas.drawPath(
      conePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF7456DF), Color(0xFF39218A), Color(0xFF1A0D47)],
        ).createShader(conePath.getBounds()),
    );

    // Subtle fabric crease shadow at the spire bend
    final crease = Path()
      ..moveTo(mx - s * 0.18, tipY + s * 0.42)
      ..quadraticBezierTo(mx + s * 0.06, tipY + s * 0.34, tipX + s * 0.20, tipY + s * 0.44);
    canvas.drawPath(
      crease,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.036).clamp(1.4, 2.6)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x66120636),
    );

    // 4. Curved golden satin ribbon hatband + 3D beveled gold buckle
    final bandPath = Path()
      ..moveTo(leftBase.offset.dx + s * 0.01, leftBase.offset.dy + s * 0.02)
      ..quadraticBezierTo(mx, my - s * 0.04, rightBase.offset.dx - s * 0.01, rightBase.offset.dy + s * 0.02)
      ..lineTo(rightBase.offset.dx - s * 0.05, rightBase.offset.dy - s * 0.14)
      ..quadraticBezierTo(mx, my - s * 0.20, leftBase.offset.dx + s * 0.05, leftBase.offset.dy - s * 0.14)
      ..close();
    canvas.drawPath(
      bandPath,
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[Color(0xFFFFF4B8), Color(0xFFFFC93C), Color(0xFFD68B11)],
        ).createShader(bandPath.getBounds()),
    );
    // Brass buckle centered on the hatband
    final buckleRect = Rect.fromCenter(
      center: Offset(mx, my - s * 0.11),
      width: s * 0.24,
      height: s * 0.20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(buckleRect, Radius.circular(s * 0.05)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.045).clamp(2.0, 3.6)
        ..color = const Color(0xFFFFF0A6),
    );

    // Embroidered starlight constellations on the midnight-indigo cone
    _drawFourPointStar(canvas, Offset(mx - s * 0.24, my - s * 0.44), s * 0.11, const Color(0xFFFFF5B8));
    _drawFourPointStar(canvas, Offset(mx + s * 0.20, my - s * 0.34), s * 0.085, const Color(0xFFE9D5FF));
    _drawFourPointStar(canvas, Offset(mx - s * 0.02, tipY + s * 0.28), s * 0.095, const Color(0xFFFFE580));

    // 5. Dangling swaying golden crescent moon charm from the bent wizard tip
    canvas.save();
    canvas.translate(bentTip.dx, bentTip.dy);
    canvas.rotate(charmSwing);
    canvas.drawLine(
      Offset.zero,
      Offset(0, s * 0.22),
      Paint()
        ..strokeWidth = 1.4
        ..color = const Color(0xFFFFDF73),
    );
    final moonCenter = Offset(0, s * 0.31);
    final moonPath = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moonCenter, radius: s * 0.115)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: moonCenter.translate(s * 0.058, -s * 0.026),
            radius: s * 0.095,
          ),
        ),
    );
    canvas.drawPath(moonPath, Paint()..color = const Color(0xFFFFE87C));
    canvas.restore();

    canvas.restore();
  }

  // =========================================================================
  // 9. DEVIL HORNS (Rooted organically into upper temples with 3D ridges!)
  // =========================================================================

  static void _paintDevilHorns({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double hop,
    required AccessoryProjector project,
  }) {
    for (final sign in const <double>[-1.0, 1.0]) {
      final p = project(sign * 0.50, -0.66 + hop, 0.36);
      final s = radius * 0.31 * p.scale;

      canvas.save();
      canvas.translate(p.offset.dx, p.offset.dy);
      canvas.rotate(sign * 0.24 - yawAngle * 0.10);

      // Recessed skin-socket ambient shadow so horns emerge organically from skull
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, s * 0.26), width: s * 0.88, height: s * 0.34),
        Paint()
          ..color = const Color(0x42470415)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );

      // Sculpted curved 3D horn silhouette
      final hornPath = Path()
        ..moveTo(-s * 0.38, s * 0.24)
        ..cubicTo(
          -s * 0.46,
          -s * 0.36,
          sign * s * 0.12,
          -s * 0.96,
          sign * s * 0.60,
          -s * 1.12,
        )
        ..cubicTo(
          sign * s * 0.48,
          -s * 0.52,
          s * 0.44,
          -s * 0.04,
          s * 0.38,
          s * 0.24,
        )
        ..quadraticBezierTo(0, s * 0.44, -s * 0.38, s * 0.24)
        ..close();

      canvas.drawPath(
        hornPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: <Color>[
              Color(0xFF3E0414),
              Color(0xFFBF1539),
              Color(0xFFFF687F),
            ],
          ).createShader(hornPath.getBounds()),
      );

      // Subtle 3D curved horn growth ridges clipped cleanly inside the horn
      canvas.save();
      canvas.clipPath(hornPath);
      for (final yFrac in const <double>[0.06, -0.22, -0.48]) {
        final ridge = Path()
          ..moveTo(-s * 0.50, s * yFrac)
          ..quadraticBezierTo(sign * s * 0.06, s * (yFrac + 0.14), s * 0.52, s * (yFrac - 0.04));
        canvas.drawPath(
          ridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (s * 0.07).clamp(1.2, 2.4)
            ..color = const Color(0x443B0210),
        );
      }
      canvas.restore();

      // Glossy ceramic rim highlight along inner horn curve
      final shine = Path()
        ..moveTo(-s * 0.14, s * 0.10)
        ..quadraticBezierTo(
          sign * s * 0.08,
          -s * 0.48,
          sign * s * 0.40,
          -s * 0.88,
        );
      canvas.drawPath(
        shine,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s * 0.10).clamp(1.5, 3.0)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.56),
      );
      canvas.restore();
    }
  }

  // =========================================================================
  // 10. ANGEL HALO (Floating 3D glowing gold torus + warm crown illumination!)
  // =========================================================================

  static void _paintAngelHalo({
    required Canvas canvas,
    required double radius,
    required double yawAngle,
    required double idlePhase,
    required double hop,
    required AccessoryProjector project,
  }) {
    final bob = math.sin(idlePhase * math.pi * 2) * 0.05;
    final crownGlow = project(0.0, -0.84, 0.14);
    final p = project(0.0, -1.10 + bob + hop, 0.08);
    final s = radius * 0.52 * p.scale;

    // Warm golden light pool cast onto the top of the piggy's head from above
    canvas.drawOval(
      Rect.fromCenter(
        center: crownGlow.offset,
        width: s * 1.45,
        height: s * 0.44,
      ),
      Paint()
        ..color = const Color(0x44FFE98A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    canvas.save();
    canvas.translate(p.offset.dx, p.offset.dy);
    canvas.rotate(yawAngle * 0.12);

    final haloRect = Rect.fromCenter(
      center: Offset.zero,
      width: s * 1.72,
      height: s * 0.52,
    );

    // Heavenly volumetric outer glow
    canvas.drawOval(
      haloRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.34).clamp(6.5, 15.0)
        ..color = const Color(0x88FFE47A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // 3D golden torus ring
    canvas.drawOval(
      haloRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.19).clamp(4.4, 8.6)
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

    // Crisp white-gold inner rim gleam
    canvas.drawOval(
      haloRect.deflate(1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.055).clamp(1.2, 2.4)
        ..color = Colors.white.withValues(alpha: 0.88),
    );

    final twinkle1 = 0.72 + math.sin(idlePhase * math.pi * 4) * 0.28;
    final twinkle2 = 0.72 + math.cos(idlePhase * math.pi * 4) * 0.28;
    _drawFourPointStar(
      canvas,
      Offset(-s * 1.00, -s * 0.10),
      s * 0.18 * twinkle1,
      const Color(0xFFFFF8CC),
    );
    _drawFourPointStar(
      canvas,
      Offset(s * 1.00, -s * 0.06),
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

    block(0, 0, 18, 1, darkPaint);
    block(1, 1, 7, 1, darkPaint);
    block(10, 1, 7, 1, darkPaint);
    block(2, 2, 5, 1, darkPaint);
    block(11, 2, 5, 1, darkPaint);
    block(3, 3, 3, 1, darkPaint);
    block(12, 3, 3, 1, darkPaint);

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

    canvas.drawPath(
      visorPath,
      Paint()
        ..color = const Color(0x6600F5FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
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
    canvas.drawLine(
      Offset(rect.left, midOffset.dy - visorH * 0.05),
      Offset(rect.right, midOffset.dy - visorH * 0.05),
      Paint()
        ..strokeWidth = 1.0
        ..color = const Color(0x66E0FFFF),
    );
    canvas.restore();

    canvas.drawPath(
      visorPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (radius * 0.028).clamp(2.2, 3.6)
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFBDFBFF),
    );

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

    canvas.drawLine(
      leftOffset.translate(-lensR * 1.48, -lensR * 0.06),
      rightOffset.translate(lensR * 1.48, -lensR * 0.06),
      Paint()
        ..strokeWidth = (lensR * 0.48).clamp(5.0, 10.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF5C3317),
    );

    canvas.drawLine(
      leftOffset.translate(lensR * 0.85, -lensR * 0.14),
      rightOffset.translate(-lensR * 0.85, -lensR * 0.14),
      Paint()
        ..strokeWidth = brassStroke * 0.55
        ..color = const Color(0xFFD99534),
    );

    final gearCenter = rightOffset.translate(lensR * 0.94, -lensR * 0.78);
    _drawMiniGear(
      canvas: canvas,
      center: gearCenter,
      outerR: lensR * 0.42,
      rotation: idlePhase * math.pi * 2,
    );

    for (final center in <Offset>[leftOffset, rightOffset]) {
      final lensRect = Rect.fromCircle(center: center, radius: lensR);

      canvas.drawCircle(
        center.translate(0, 2.5),
        lensR + brassStroke * 0.45,
        Paint()..color = const Color(0x33381B07),
      );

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

      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(-lensR * 0.30, -lensR * 0.34),
          width: lensR * 0.56,
          height: lensR * 0.30,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );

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
    canvas.drawCircle(
      chainEnd,
      (lensR * 0.13).clamp(2.2, 4.0),
      Paint()..color = PocketPigColors.pinkPrimary,
    );

    final lensRect = Rect.fromCircle(center: rightOffset, radius: lensR);
    canvas.drawCircle(
      rightOffset,
      lensR * 1.12,
      Paint()
        ..color = const Color(0x38B983FF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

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

  static void _drawGem(Canvas canvas, Offset center, double r, Color color) {
    final gem = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.85, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.85, center.dy)
      ..close();
    canvas.drawPath(gem, Paint()..color = color);
    canvas.drawPath(
      gem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      center.translate(-r * 0.22, -r * 0.26),
      r * 0.24,
      Paint()..color = Colors.white.withValues(alpha: 0.82),
    );
  }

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
