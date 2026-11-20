import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import 'floating_money_item.dart';

/// Data model for a single active coin, banknote, or cash check flying into
/// the 3D piggy slot. Deposits of `>= ฿1,000` trigger a cinematic slow-motion
/// foreground swoop flyby with shallow depth-of-field background blur.
class FlyingMoneyDrop {
  FlyingMoneyDrop({
    required this.id,
    required this.item,
    required this.start,
    required this.slotTarget,
    required this.width,
    required this.height,
    required this.stageSize,
    required this.controller,
  });

  final int id;
  final MoneyItem item;
  final Offset start;
  final Offset slotTarget;
  final double width;
  final double height;
  final Size stageSize;
  final AnimationController controller;

  bool get isCinematic => item.value >= 1000;
}

/// Overlay layer rendering all currently flying coins, banknotes, and cash
/// checks, including the cinematic shallow-DOF blur & swoop flyby for `>= ฿1,000`.
class FlyingMoneyOverlay extends StatelessWidget {
  const FlyingMoneyOverlay({super.key, required this.drops});

  final List<FlyingMoneyDrop> drops;

  @override
  Widget build(BuildContext context) {
    if (drops.isEmpty) {
      return const SizedBox.shrink();
    }

    final cinematicDrops = drops
        .where((FlyingMoneyDrop d) => d.isCinematic)
        .toList(growable: false);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: <Widget>[
          // Smooth depth-of-field background blur during cinematic >= ฿1,000 flybys
          if (cinematicDrops.isNotEmpty)
            Positioned.fill(
              child: _CinematicBlurBackdrop(drops: cinematicDrops),
            ),

          for (final drop in drops)
            drop.isCinematic
                ? _CinematicFlyingMoney(
                    key: ValueKey<int>(drop.id),
                    drop: drop,
                  )
                : _StandardFlyingMoney(
                    key: ValueKey<int>(drop.id),
                    drop: drop,
                  ),
        ],
      ),
    );
  }
}

class _CinematicBlurBackdrop extends StatelessWidget {
  const _CinematicBlurBackdrop({required this.drops});

  final List<FlyingMoneyDrop> drops;

  static double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  static double blurFactorFor(double t) {
    if (t <= 0.0 || t >= 0.84) return 0.0;
    final fadeIn = _smoothstep(0.0, 0.18, t);
    final fadeOut = 1.0 - _smoothstep(0.56, 0.82, t);
    return (fadeIn * fadeOut).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(
        drops.map((FlyingMoneyDrop d) => d.controller).toList(growable: false),
      ),
      builder: (BuildContext context, Widget? child) {
        var maxFactor = 0.0;
        for (final d in drops) {
          final f = blurFactorFor(d.controller.value);
          if (f > maxFactor) maxFactor = f;
        }
        final sigma = maxFactor * 7.8;
        if (sigma <= 0.08) {
          return const SizedBox.shrink();
        }

        return BackdropFilter(
          key: const Key('cinematic_drop_blur'),
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.08),
                radius: 1.05,
                colors: <Color>[
                  const Color(0xFFFFF8E6).withValues(alpha: 0.10 * maxFactor),
                  const Color(0xFF4A1830).withValues(alpha: 0.16 * maxFactor),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CinematicPose {
  const _CinematicPose({
    required this.position,
    required this.scale,
    required this.rotateX,
    required this.rotateY,
    required this.rotateZ,
    required this.opacity,
    required this.sheenProgress,
    required this.isPlunging,
  });

  final Offset position;
  final double scale;
  final double rotateX;
  final double rotateY;
  final double rotateZ;
  final double opacity;
  final double sheenProgress;
  final bool isPlunging;
}

class _CinematicFlyingMoney extends StatelessWidget {
  const _CinematicFlyingMoney({super.key, required this.drop});

  final FlyingMoneyDrop drop;

  static const double _flightEnd = 0.85;

  /// Smooth, strictly increasing C∞ time-warp curve creating natural cinema
  /// slow-motion (`s'(0.5) ≈ 0.26`) right during the close-up pass across center.
  static double _slowMoWarp(double u) {
    final clamped = u.clamp(0.0, 1.0);
    return (clamped + 0.118 * math.sin(2.0 * math.pi * clamped)).clamp(0.0, 1.0);
  }

  static Offset _cubicBezier(
    Offset p0,
    Offset c1,
    Offset c2,
    Offset p3,
    double t,
  ) {
    final inv = 1.0 - t;
    final inv2 = inv * inv;
    final t2 = t * t;
    return Offset(
      inv2 * inv * p0.dx +
          3.0 * inv2 * t * c1.dx +
          3.0 * inv * t2 * c2.dx +
          t2 * t * p3.dx,
      inv2 * inv * p0.dy +
          3.0 * inv2 * t * c1.dy +
          3.0 * inv * t2 * c2.dy +
          t2 * t * p3.dy,
    );
  }

  /// Evaluates the C¹-continuous two-segment aerial swoop path at warped
  /// arc parameter [s] in `[0, 1]`.
  static Offset _samplePath(double s, FlyingMoneyDrop drop) {
    final w = math.max(drop.stageSize.width, 320.0);
    final h = math.max(drop.stageSize.height, 500.0);
    final cx = w * 0.50;
    final heroCenter = Offset(cx, h * 0.43);
    final startSide = drop.start.dx >= cx ? 1.0 : -1.0;

    // Velocity tangent across the hero foreground flyby (sweeping toward opposite side)
    final heroTangent = Offset(-startSide * w * 0.34, -h * 0.055);
    final approach = drop.slotTarget.translate(0, -18);

    if (s <= 0.5) {
      final k = (s * 2.0).clamp(0.0, 1.0);
      final c1 = Offset(
        drop.start.dx + startSide * w * 0.06,
        math.max(drop.start.dy + h * 0.18, heroCenter.dy + h * 0.06),
      );
      final c2 = heroCenter - heroTangent * 0.56;
      return _cubicBezier(drop.start, c1, c2, heroCenter, k);
    } else {
      final k = ((s - 0.5) * 2.0).clamp(0.0, 1.0);
      // C¹-matched continuation out of the foreground pass into a graceful wide arc!
      final c3 = heroCenter + heroTangent * 0.56;
      final c4 = Offset(
        cx - startSide * w * 0.38,
        math.min(approach.dy - h * 0.25, h * 0.16),
      );
      return _cubicBezier(heroCenter, c3, c4, approach, k);
    }
  }

  static _CinematicPose _samplePose(double rawT, FlyingMoneyDrop drop) {
    final t = rawT.clamp(0.0, 1.0);
    final w = math.max(drop.stageSize.width, 320.0);
    final startSide = drop.start.dx >= w * 0.5 ? 1.0 : -1.0;

    if (t <= _flightEnd) {
      final u = t / _flightEnd;
      final s = _slowMoWarp(u);
      final pos = _samplePath(s, drop);

      // Compute smooth flight tangent for organic aerial banking
      final pPrev = _samplePath((s - 0.015).clamp(0.0, 1.0), drop);
      final pNext = _samplePath((s + 0.015).clamp(0.0, 1.0), drop);
      final delta = pNext - pPrev;
      final bankHint = (delta.dx / math.max(delta.distance, 1.0)).clamp(-1.0, 1.0);

      // Hero close-up scale: swells dramatically large right in front of the viewer
      final peakScale = (w * 0.58 / math.max(drop.width, 40.0)).clamp(2.25, 3.15);
      final double scale;
      if (u < 0.44) {
        final k = Curves.easeOutCubic.transform(u / 0.44);
        scale = 1.06 + (peakScale - 1.06) * k;
      } else {
        final k = Curves.easeInOutCubic.transform((u - 0.44) / 0.56);
        scale = peakScale + (0.78 - peakScale) * k;
      }

      // Smooth 3D rotation choreography:
      // - Sweeps & tilts luxuriously during slow-mo close-up
      // - Banks cleanly into vertical slot-dive orientation near u -> 1.0
      final diveAlign = Curves.easeInOutCubic.transform(
        ((u - 0.68) / 0.32).clamp(0.0, 1.0),
      );
      final heroRotateY =
          -startSide * 0.30 * math.cos(u * math.pi) + bankHint * 0.14;
      final rotateY = heroRotateY * (1.0 - diveAlign) + 0.48 * diveAlign;

      final heroRotateX =
          0.16 * math.sin(u * math.pi * 1.4) - 0.06 * math.cos(u * math.pi);
      final rotateX = heroRotateX * (1.0 - diveAlign);

      final heroTiltZ =
          -startSide * 0.22 * math.sin(u * math.pi * 1.35) + bankHint * 0.10;
      final rotateZ =
          heroTiltZ * (1.0 - diveAlign) + (math.pi * 0.5 * 0.86) * diveAlign;

      // Specular light sheen sweeps across the giant banknote face during slow-mo
      final sheenProgress = ((u - 0.18) / 0.52).clamp(0.0, 1.0);

      return _CinematicPose(
        position: pos,
        scale: scale,
        rotateX: rotateX,
        rotateY: rotateY,
        rotateZ: rotateZ,
        opacity: 1.0,
        sheenProgress: sheenProgress,
        isPlunging: false,
      );
    }

    // Act 4: Crisp plunge straight down INSIDE the piggy's clipped top coin slot
    final v = Curves.easeInCubic.transform(
      (t - _flightEnd) / (1.0 - _flightEnd),
    );
    return _CinematicPose(
      position: Offset(
        drop.slotTarget.dx,
        drop.slotTarget.dy - 18 + v * (drop.height * 0.95 + 16),
      ),
      scale: 0.78 - v * 0.16,
      rotateX: 0.0,
      rotateY: 0.48,
      rotateZ: math.pi * 0.5 * 0.86,
      opacity: (1.0 - math.max(0.0, (v - 0.55) / 0.45)).clamp(0.0, 1.0),
      sheenProgress: 1.0,
      isPlunging: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slotLipY = drop.slotTarget.dy + 5.0;

    return AnimatedBuilder(
      animation: drop.controller,
      builder: (BuildContext context, Widget? child) {
        final rawT = drop.controller.value.clamp(0.0, 1.0);
        final pose = _samplePose(rawT, drop);

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0020)
          ..rotateX(pose.rotateX)
          ..rotateY(pose.rotateY)
          ..rotateZ(pose.rotateZ);

        // Glowing golden-emerald specular sheen overlay gliding across the giant bill
        final sheenStrength = pose.isPlunging
            ? 0.0
            : math.sin(pose.sheenProgress * math.pi);

        final flyingBill = Positioned(
          left: pose.position.dx - drop.width / 2,
          top: pose.position.dy - drop.height / 2,
          child: Opacity(
            opacity: pose.opacity,
            child: Transform.scale(
              scale: pose.scale,
              child: Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    // Soft radiant emerald-gold halo behind the hero close-up bill
                    if (!pose.isPlunging && pose.scale > 1.35)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: PocketPigColors.coinYellow.withValues(
                                  alpha: 0.36 * sheenStrength.clamp(0.25, 1.0),
                                ),
                                blurRadius: 24,
                                spreadRadius: 2,
                              ),
                              BoxShadow(
                                color: PocketPigColors.moneyGreen.withValues(
                                  alpha: 0.34,
                                ),
                                blurRadius: 32,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    child!,
                    // Silky animated diagonal light sweep across the giant banknote face
                    if (sheenStrength > 0.02)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: CustomPaint(
                            painter: _SpecularSweepPainter(
                              sweepT: pose.sheenProgress,
                              strength: sheenStrength,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

        final trailWidget = (!pose.isPlunging && rawT > 0.02)
            ? Positioned.fill(
                child: CustomPaint(
                  painter: _CinematicTrailPainter(
                    rawT: rawT,
                    flightEnd: _flightEnd,
                    drop: drop,
                  ),
                ),
              )
            : const SizedBox.shrink();

        // Only clip at the slot lip once plunging into the pig so the foreground
        // close-up swoop can soar freely anywhere across the full viewport!
        if (pose.isPlunging) {
          return ClipRect(
            clipper: _SlotLipClipper(maxY: slotLipY),
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: <Widget>[flyingBill],
            ),
          );
        }

        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: <Widget>[trailWidget, flyingBill],
        );
      },
      child: MoneyVisual(
        item: drop.item,
        width: drop.width,
        height: drop.height,
        isHovered: true,
      ),
    );
  }
}

class _SpecularSweepPainter extends CustomPainter {
  const _SpecularSweepPainter({required this.sweepT, required this.strength});

  final double sweepT;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final x = -size.width * 0.45 + sweepT * size.width * 1.9;
    final bandW = size.width * 0.28;
    final path = Path()
      ..moveTo(x - bandW * 0.5, 0)
      ..lineTo(x + bandW * 0.5, 0)
      ..lineTo(x + bandW * 0.1, size.height)
      ..lineTo(x - bandW * 0.9, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.0),
            const Color(0xFFFFF8D1).withValues(alpha: 0.62 * strength),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(x - bandW, 0, bandW * 2.0, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant _SpecularSweepPainter oldDelegate) =>
      oldDelegate.sweepT != sweepT || oldDelegate.strength != strength;
}

class _CinematicTrailPainter extends CustomPainter {
  const _CinematicTrailPainter({
    required this.rawT,
    required this.flightEnd,
    required this.drop,
  });

  final double rawT;
  final double flightEnd;
  final FlyingMoneyDrop drop;

  @override
  void paint(Canvas canvas, Size size) {
    final uNow = (rawT / flightEnd).clamp(0.0, 1.0);
    const sampleCount = 18;
    const trailSpan = 0.20;

    final points = <Offset>[];
    for (var i = 0; i < sampleCount; i++) {
      final frac = i / (sampleCount - 1);
      final uSample = (uNow - frac * trailSpan).clamp(0.0, 1.0);
      final sSample = _CinematicFlyingMoney._slowMoWarp(uSample);
      points.add(_CinematicFlyingMoney._samplePath(sSample, drop));
    }

    if (points.length < 2) return;

    // Fade ribbon smoothly near slot arrival
    final arrivalFade =
        1.0 - ((uNow - 0.84) / 0.16).clamp(0.0, 1.0);

    for (var i = 0; i < points.length - 1; i++) {
      final frac = i / (points.length - 1); // 0 = head near bill .. 1 = tail
      final segAlpha = ((1.0 - frac) * (1.0 - frac) * 0.52 * arrivalFade).clamp(
        0.0,
        1.0,
      );
      if (segAlpha <= 0.01) continue;

      final width = (1.0 - frac) * 20.0 + 2.0;
      final color = Color.lerp(
        const Color(0xFFFFE77A),
        PocketPigColors.moneyGreen,
        frac,
      )!;

      canvas.drawLine(
        points[i],
        points[i + 1],
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: segAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
      );
    }

    // Crisp luminous golden star motes sparkling in the aerodynamic wake
    for (var i = 2; i < points.length; i += 3) {
      final frac = i / (points.length - 1);
      final starAlpha = ((1.0 - frac) * 0.85 * arrivalFade).clamp(0.0, 1.0);
      if (starAlpha <= 0.02) continue;
      final sideOffset = Offset(
        math.sin(i * 2.1 + rawT * 14.0) * 18.0 * (1.0 - frac * 0.4),
        math.cos(i * 1.7 + rawT * 12.0) * 14.0 * (1.0 - frac * 0.4),
      );
      final c = points[i] + sideOffset;
      final r = (7.5 * (1.0 - frac * 0.55)).clamp(2.5, 8.0);
      final inner = r * 0.30;
      final star = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx + inner * 0.4, c.dy - inner * 0.4, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx + inner * 0.4, c.dy + inner * 0.4, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx - inner * 0.4, c.dy + inner * 0.4, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx - inner * 0.4, c.dy - inner * 0.4, c.dx, c.dy - r)
        ..close();
      canvas.drawPath(
        star,
        Paint()
          ..color = (i.isEven ? const Color(0xFFFFF6C2) : const Color(0xFF9DF7C8))
              .withValues(alpha: starAlpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CinematicTrailPainter oldDelegate) =>
      oldDelegate.rawT != rawT;
}

class _StandardFlyingMoney extends StatelessWidget {
  const _StandardFlyingMoney({super.key, required this.drop});

  final FlyingMoneyDrop drop;

  @override
  Widget build(BuildContext context) {
    final slotLipY = drop.slotTarget.dy + 5.0;

    return AnimatedBuilder(
      animation: drop.controller,
      builder: (BuildContext context, Widget? child) {
        final rawT = drop.controller.value.clamp(0.0, 1.0);
        const arcEnd = 0.72;

        final Offset pos;
        final double scale;
        final double spinY;
        final double tiltZ;
        final double opacity;

        if (rawT <= arcEnd) {
          final u = Curves.easeInOutCubic.transform(rawT / arcEnd);
          final approach = drop.slotTarget.translate(0, -18);
          final control = Offset(
            (drop.start.dx + approach.dx) / 2,
            math.min(drop.start.dy, approach.dy) - 48,
          );
          final inv = 1.0 - u;
          pos = Offset(
            inv * inv * drop.start.dx +
                2 * inv * u * control.dx +
                u * u * approach.dx,
            inv * inv * drop.start.dy +
                2 * inv * u * control.dy +
                u * u * approach.dy,
          );
          scale = 1.18 - u * 0.42;
          spinY = drop.item.isCoin ? u * math.pi * 2.0 : u * 0.55;
          tiltZ = drop.item.isCoin
              ? (drop.slotTarget.dx - drop.start.dx).sign * u * 0.25
              : u * (math.pi / 2) * 0.85;
          opacity = 1.0;
        } else {
          // Plunge cleanly inside the top coin slot lip.
          final v = Curves.easeInCubic.transform(
            (rawT - arcEnd) / (1.0 - arcEnd),
          );
          pos = Offset(
            drop.slotTarget.dx,
            drop.slotTarget.dy - 18 + v * (drop.height * 0.95 + 16),
          );
          scale = 0.76 - v * 0.16;
          spinY = drop.item.isCoin ? math.pi * 2.0 : 0.55;
          tiltZ = drop.item.isCoin
              ? (drop.slotTarget.dx - drop.start.dx).sign * 0.25
              : (math.pi / 2) * 0.85;
          opacity = (1.0 - math.max(0.0, (v - 0.55) / 0.45)).clamp(0.0, 1.0);
        }

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0022)
          ..rotateY(spinY)
          ..rotateZ(tiltZ);

        // Clip at the slot lip so the money physically disappears INSIDE the pig.
        return ClipRect(
          clipper: _SlotLipClipper(maxY: slotLipY),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned(
                left: pos.dx - drop.width / 2,
                top: pos.dy - drop.height / 2,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: matrix,
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: MoneyVisual(
        item: drop.item,
        width: drop.width,
        height: drop.height,
        isHovered: true,
      ),
    );
  }
}

class _SlotLipClipper extends CustomClipper<Rect> {
  const _SlotLipClipper({required this.maxY});

  final double maxY;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width, maxY);

  @override
  bool shouldReclip(covariant _SlotLipClipper oldClipper) =>
      oldClipper.maxY != maxY;
}
