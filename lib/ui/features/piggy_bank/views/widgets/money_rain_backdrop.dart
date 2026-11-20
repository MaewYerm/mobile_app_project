import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

/// Grand atmospheric 3D-fluttering money rain & accumulating floor cash pile
/// rendered behind the piggy bank whenever a large deposit (>= ฿1,000) lands.
///
/// Features:
/// - Multi-depth parallax sky shower of fluttering emerald banknotes, spinning
///   golden coins, and golden glitter sparkles.
/// - Dedicated floor-landing bills & coins that physically pile up across the
///   bottom of the screen with soft impact settle, linger as a rich mound of
///   cash, and then gradually dissolve away smoothly.
class MoneyRainBackdrop extends StatefulWidget {
  const MoneyRainBackdrop({super.key, required this.triggerVersion});

  final int triggerVersion;

  @override
  State<MoneyRainBackdrop> createState() => _MoneyRainBackdropState();
}

class _MoneyRainBackdropState extends State<MoneyRainBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_SkyMoneyPiece> _skyPieces = <_SkyMoneyPiece>[];
  final List<_FloorPilePiece> _floorPieces = <_FloorPilePiece>[];
  final List<_GlitterSpark> _glitterSparks = <_GlitterSpark>[];
  int _seed = 1000;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7800),
    )..addStatusListener(_handleStatusChanged);

    if (widget.triggerVersion > 0) {
      _startShower();
    }
  }

  @override
  void didUpdateWidget(covariant MoneyRainBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerVersion != oldWidget.triggerVersion &&
        widget.triggerVersion > 0) {
      _startShower();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {});
    }
  }

  void _startShower() {
    _seed += 97;
    final rng = math.Random(_seed);
    _skyPieces.clear();
    _floorPieces.clear();
    _glitterSparks.clear();

    // 1. Ambient parallax sky shower (48 bills & coins fluttering across depth layers)
    const skyCount = 48;
    for (var i = 0; i < skyCount; i++) {
      final isBanknote = i % 3 != 0;
      final depth = 0.48 + rng.nextDouble() * 0.64;
      final laneX = (i + 0.5) / skyCount;
      final jitterX = (rng.nextDouble() - 0.5) * 0.14;

      _skyPieces.add(
        _SkyMoneyPiece(
          isBanknote: isBanknote,
          normalizedX: (laneX + jitterX).clamp(0.02, 0.98),
          spawnDelay: rng.nextDouble() * 0.42,
          fallSpeed: (0.78 + rng.nextDouble() * 0.52) * (0.72 + depth * 0.34),
          depth: depth,
          swayAmplitude: (16.0 + rng.nextDouble() * 30.0) * depth,
          swayFrequency: 1.4 + rng.nextDouble() * 2.1,
          phase: rng.nextDouble() * math.pi * 2.0,
          tumbleSpeed: 2.2 + rng.nextDouble() * 3.4,
          baseTilt: (rng.nextDouble() - 0.5) * 0.62,
          tiltWobble: 0.22 + rng.nextDouble() * 0.34,
          fadeOutStart: 0.56 + rng.nextDouble() * 0.14,
        ),
      );
    }
    _skyPieces.sort(
      (_SkyMoneyPiece a, _SkyMoneyPiece b) => a.depth.compareTo(b.depth),
    );

    // 2. Floor-piling banknotes & gleaming coins (56 pieces landing & stacking into a lush mound!)
    const floorCount = 56;
    for (var i = 0; i < floorCount; i++) {
      final isBanknote = i % 4 != 3; // ~75% lush bills, ~25% resting gold coins
      final layerProgress = i / (floorCount - 1); // 0 = bottom of mound .. 1 = top of mound
      final normalizedX = (0.04 + rng.nextDouble() * 0.92);
      // Organic dual-peak + center mound silhouette along the bottom edge
      final edgeBias = 0.72 +
          0.28 * math.cos((normalizedX - 0.5) * math.pi * 2.4).abs();
      final stackHeightPx =
          (8.0 + layerProgress * 76.0 * edgeBias + rng.nextDouble() * 14.0);

      // Earlier pieces land sooner to build the base; upper pieces land smoothly on top
      final spawnT = (layerProgress * 0.28 + rng.nextDouble() * 0.08).clamp(0.0, 0.36);
      final flightDuration = 0.20 + rng.nextDouble() * 0.11;
      final landT = (spawnT + flightDuration).clamp(0.18, 0.54);

      _floorPieces.add(
        _FloorPilePiece(
          isBanknote: isBanknote,
          normalizedX: normalizedX,
          stackHeightPx: stackHeightPx,
          spawnT: spawnT,
          landT: landT,
          scale: 0.88 + rng.nextDouble() * 0.34,
          swayAmplitude: 14.0 + rng.nextDouble() * 22.0,
          phase: rng.nextDouble() * math.pi * 2.0,
          landingAngle: (rng.nextDouble() - 0.5) * 0.74,
          tumbleSpeed: 2.6 + rng.nextDouble() * 2.4,
          glintPhase: rng.nextDouble() * math.pi * 2.0,
          isGoldAccented: rng.nextDouble() < 0.45,
        ),
      );
    }

    // 3. Ambient shimmering golden sparkle dust drifting across the rain
    const sparkCount = 26;
    for (var i = 0; i < sparkCount; i++) {
      _glitterSparks.add(
        _GlitterSpark(
          normalizedX: rng.nextDouble(),
          startY: -0.05 + rng.nextDouble() * 0.65,
          fallDist: 0.35 + rng.nextDouble() * 0.48,
          size: 3.5 + rng.nextDouble() * 5.0,
          phase: rng.nextDouble() * math.pi * 2.0,
          twinkleSpeed: 3.5 + rng.nextDouble() * 4.5,
          isMint: i % 3 == 0,
        ),
      );
    }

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
    if (!_controller.isAnimating ||
        (_skyPieces.isEmpty && _floorPieces.isEmpty)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      key: const Key('money_rain_backdrop_active'),
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              size: Size.infinite,
              painter: _MoneyRainPainter(
                progress: _controller.value,
                skyPieces: _skyPieces,
                floorPieces: _floorPieces,
                glitterSparks: _glitterSparks,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SkyMoneyPiece {
  const _SkyMoneyPiece({
    required this.isBanknote,
    required this.normalizedX,
    required this.spawnDelay,
    required this.fallSpeed,
    required this.depth,
    required this.swayAmplitude,
    required this.swayFrequency,
    required this.phase,
    required this.tumbleSpeed,
    required this.baseTilt,
    required this.tiltWobble,
    required this.fadeOutStart,
  });

  final bool isBanknote;
  final double normalizedX;
  final double spawnDelay;
  final double fallSpeed;
  final double depth;
  final double swayAmplitude;
  final double swayFrequency;
  final double phase;
  final double tumbleSpeed;
  final double baseTilt;
  final double tiltWobble;
  final double fadeOutStart;
}

class _FloorPilePiece {
  const _FloorPilePiece({
    required this.isBanknote,
    required this.normalizedX,
    required this.stackHeightPx,
    required this.spawnT,
    required this.landT,
    required this.scale,
    required this.swayAmplitude,
    required this.phase,
    required this.landingAngle,
    required this.tumbleSpeed,
    required this.glintPhase,
    required this.isGoldAccented,
  });

  final bool isBanknote;
  final double normalizedX;
  final double stackHeightPx;
  final double spawnT;
  final double landT;
  final double scale;
  final double swayAmplitude;
  final double phase;
  final double landingAngle;
  final double tumbleSpeed;
  final double glintPhase;
  final bool isGoldAccented;
}

class _GlitterSpark {
  const _GlitterSpark({
    required this.normalizedX,
    required this.startY,
    required this.fallDist,
    required this.size,
    required this.phase,
    required this.twinkleSpeed,
    required this.isMint,
  });

  final double normalizedX;
  final double startY;
  final double fallDist;
  final double size;
  final double phase;
  final double twinkleSpeed;
  final bool isMint;
}

class _MoneyRainPainter extends CustomPainter {
  const _MoneyRainPainter({
    required this.progress,
    required this.skyPieces,
    required this.floorPieces,
    required this.glitterSparks,
  });

  final double progress;
  final List<_SkyMoneyPiece> skyPieces;
  final List<_FloorPilePiece> floorPieces;
  final List<_GlitterSpark> glitterSparks;

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) {
      return;
    }

    // 1. Subtle luminous golden-emerald wealth wash in the sky during peak rain
    final skyWashAlpha =
        _smoothstep(0.0, 0.12, progress) * (1.0 - _smoothstep(0.62, 0.96, progress));
    if (skyWashAlpha > 0.01) {
      final skyRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
      canvas.drawRect(
        skyRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFFFFF4C2).withValues(alpha: 0.28 * skyWashAlpha),
              const Color(0xFFD6F9E8).withValues(alpha: 0.14 * skyWashAlpha),
              Colors.transparent,
            ],
          ).createShader(skyRect),
      );
    }

    // 2. Ambient shimmering golden & mint sparkle dust
    final sparkFade =
        _smoothstep(0.0, 0.10, progress) * (1.0 - _smoothstep(0.72, 1.0, progress));
    if (sparkFade > 0.01) {
      for (final sp in glitterSparks) {
        final twinkle =
            (math.sin(progress * math.pi * 2.0 * sp.twinkleSpeed + sp.phase) +
                1.0) *
            0.5;
        final x = sp.normalizedX * size.width +
            math.sin(progress * 6.0 + sp.phase) * 14.0;
        final y = (sp.startY + progress * sp.fallDist) * size.height;
        if (y < -10 || y > size.height + 10) continue;
        final s = sp.size * (0.65 + twinkle * 0.55);
        final color = sp.isMint
            ? const Color(0xFF8EF0BE)
            : const Color(0xFFFFE57A);
        _drawSparkle(
          canvas,
          Offset(x, y),
          s,
          Paint()..color = color.withValues(alpha: (0.25 + twinkle * 0.65) * sparkFade),
        );
      }
    }

    // 3. Ambient parallax sky money rain (gradually dissolves near the end)
    final skyTailFade = 1.0 - _smoothstep(0.64, 0.94, progress);
    if (skyTailFade > 0.01) {
      for (final p in skyPieces) {
        final localElapsed = progress - p.spawnDelay;
        if (localElapsed <= 0.0) continue;
        final lifeWindow = (0.94 - p.spawnDelay).clamp(0.25, 1.0);
        final localT = (localElapsed / lifeWindow).clamp(0.0, 1.0);

        final yNorm = -0.10 + localT * 1.24 * p.fallSpeed;
        if (yNorm > 1.12) continue;

        final fadeIn = _smoothstep(0.0, 0.10, localT);
        final pieceTailFade = 1.0 - _smoothstep(p.fadeOutStart, 0.98, localT);
        final bottomDissolve = 1.0 - _smoothstep(0.80, 1.08, yNorm);
        final depthAlpha = (0.38 + (p.depth - 0.48) * 0.72).clamp(0.34, 0.84);
        final alpha =
            (fadeIn * pieceTailFade * skyTailFade * bottomDissolve * depthAlpha)
                .clamp(0.0, 1.0);
        if (alpha <= 0.01) continue;

        final sway = math.sin(
              localT * math.pi * 2.0 * p.swayFrequency + p.phase,
            ) *
            p.swayAmplitude;
        final cx = p.normalizedX * size.width + sway;
        final cy = yNorm * size.height;

        final tilt = p.baseTilt +
            math.cos(localT * math.pi * 2.0 * p.swayFrequency + p.phase) *
                p.tiltWobble;
        final tumblePhase = localT * math.pi * 2.0 * p.tumbleSpeed + p.phase;

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(tilt);

        if (p.isBanknote) {
          _paintBanknote(
            canvas: canvas,
            scale: p.depth,
            tumbleCos: math.cos(tumblePhase),
            alpha: alpha,
            goldTrim: p.depth > 0.82,
          );
        } else {
          _paintCoin(
            canvas: canvas,
            scale: p.depth,
            spinCos: math.cos(tumblePhase),
            alpha: alpha,
          );
        }
        canvas.restore();
      }
    }

    // 4. Accumulating Floor Cash Pile — bills & coins land, stack into a rich mound,
    //    rest on the floor for ~1.8s–3s, then smoothly dissolve away!
    final pileDissolve = 1.0 - _smoothstep(0.76, 1.0, progress);
    if (pileDissolve <= 0.01) return;

    // Soft grounded carpet shadow beneath the growing cash mound
    final moundBuild = _smoothstep(0.16, 0.48, progress);
    if (moundBuild > 0.01) {
      final floorShadowRect = Rect.fromLTWH(
        -size.width * 0.08,
        size.height - 92.0,
        size.width * 1.16,
        112.0,
      );
      canvas.drawOval(
        floorShadowRect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, 0.45),
            radius: 0.92,
            colors: <Color>[
              PocketPigColors.moneyGreenDark.withValues(
                alpha: 0.22 * moundBuild * pileDissolve,
              ),
              Colors.transparent,
            ],
          ).createShader(floorShadowRect),
      );
    }

    final compactFactor = size.width < 560 ? 0.82 : 1.05;
    for (final fp in floorPieces) {
      if (progress < fp.spawnT) continue;

      final targetX = fp.normalizedX * size.width;
      final targetY = size.height - fp.stackHeightPx * compactFactor;

      double cx;
      double cy;
      double tilt;
      double tumbleCos;
      double pieceAlpha;

      if (progress < fp.landT) {
        // Falling gracefully from sky toward its pile spot on the floor
        final fallU = ((progress - fp.spawnT) / (fp.landT - fp.spawnT)).clamp(
          0.0,
          1.0,
        );
        final easedY = Curves.easeInQuad.transform(fallU);
        final startY = -42.0;
        cy = startY + (targetY - startY) * easedY;
        final swayDecay = 1.0 - fallU;
        cx = targetX +
            math.sin(fallU * math.pi * 2.2 + fp.phase) *
                fp.swayAmplitude *
                swayDecay;
        tilt = fp.landingAngle * fallU +
            math.cos(fallU * math.pi * 2.2 + fp.phase) * 0.35 * swayDecay;
        tumbleCos = math.cos(fallU * math.pi * 2.0 * fp.tumbleSpeed + fp.phase);
        // Settle face-up smoothly right before landing
        tumbleCos = tumbleCos * (1.0 - fallU * 0.75) + (fallU * 0.75);
        pieceAlpha = _smoothstep(0.0, 0.14, fallU) * pileDissolve * 0.92;
      } else {
        // Landed & resting on the cash pile with subtle soft bounce settle on impact!
        final sinceLand = progress - fp.landT;
        final settleBounce = sinceLand < 0.06
            ? -math.sin((sinceLand / 0.06) * math.pi) * 5.0 * (1.0 - sinceLand / 0.06)
            : 0.0;
        // Subtle gentle upward mist lift as the pile dissolves at the very end
        final dissolveFloat =
            (1.0 - pileDissolve) * (fp.isBanknote ? -10.0 : -6.0);
        cx = targetX;
        cy = targetY + settleBounce + dissolveFloat;
        tilt = fp.landingAngle;
        tumbleCos = 0.92; // Resting crisply visible on the floor heap
        pieceAlpha = pileDissolve * 0.94;
      }

      if (pieceAlpha <= 0.01) continue;

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(tilt);

      if (fp.isBanknote) {
        _paintBanknote(
          canvas: canvas,
          scale: fp.scale * compactFactor,
          tumbleCos: tumbleCos,
          alpha: pieceAlpha,
          goldTrim: fp.isGoldAccented,
        );
      } else {
        _paintCoin(
          canvas: canvas,
          scale: fp.scale * compactFactor * 1.05,
          spinCos: tumbleCos,
          alpha: pieceAlpha,
        );
      }

      // Twinkling golden sparkle glint on landed floor pile pieces while resting
      if (progress >= fp.landT && fp.isGoldAccented) {
        final twinkle = math.sin(progress * 28.0 + fp.glintPhase);
        if (twinkle > 0.65) {
          final sparkAlpha = ((twinkle - 0.65) / 0.35) * pieceAlpha;
          _drawSparkle(
            canvas,
            Offset(10.0 * fp.scale, -6.0 * fp.scale),
            6.0 * fp.scale,
            Paint()..color = const Color(0xFFFFF7C2).withValues(alpha: sparkAlpha),
          );
        }
      }

      canvas.restore();
    }
  }

  void _paintBanknote({
    required Canvas canvas,
    required double scale,
    required double tumbleCos,
    required double alpha,
    required bool goldTrim,
  }) {
    final w = 52.0 * scale;
    final h = 29.0 * scale;
    final scaleY = 0.28 + 0.72 * tumbleCos.abs();
    final isBackFace = tumbleCos < 0;

    canvas.scale(1.0, scaleY);

    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final rRect = RRect.fromRectAndRadius(rect, Radius.circular(6.5 * scale));

    // Soft stacked drop shadow
    canvas.drawRRect(
      rRect.shift(Offset(0, 3.2 * scale)),
      Paint()
        ..color = PocketPigColors.moneyGreenDark.withValues(alpha: alpha * 0.22),
    );

    final topColor = isBackFace
        ? const Color(0xFF3EBA80).withValues(alpha: alpha)
        : (goldTrim
              ? const Color(0xFF42CA8A).withValues(alpha: alpha)
              : const Color(0xFF63D99D).withValues(alpha: alpha));
    final bottomColor = isBackFace
        ? const Color(0xFF156E46).withValues(alpha: alpha)
        : (goldTrim
              ? const Color(0xFF0E6446).withValues(alpha: alpha)
              : const Color(0xFF21965F).withValues(alpha: alpha));

    canvas.drawRRect(
      rRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[topColor, bottomColor],
        ).createShader(rect),
    );

    final trimColor = goldTrim
        ? const Color(0xFFFFF0B2)
        : const Color(0xFFEBFBF2);

    final innerRRect = RRect.fromRectAndRadius(
      rect.deflate(3.2 * scale),
      Radius.circular(3.8 * scale),
    );
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.15 * scale).clamp(0.8, 1.8)
        ..color = trimColor.withValues(alpha: alpha * 0.88),
    );

    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.34, height: h * 0.64),
      Paint()..color = trimColor.withValues(alpha: alpha * 0.90),
    );

    _drawMiniDollarGlyph(
      canvas: canvas,
      scale: h * 0.22,
      color: PocketPigColors.moneyGreenDark.withValues(alpha: alpha),
      strokeWidth: (1.55 * scale).clamp(1.0, 2.3),
    );

    canvas.drawLine(
      Offset(-w * 0.36, -h * 0.42),
      Offset(-w * 0.12, h * 0.42),
      Paint()
        ..strokeWidth = 3.2 * scale
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: alpha * 0.30),
    );
  }

  void _paintCoin({
    required Canvas canvas,
    required double scale,
    required double spinCos,
    required double alpha,
  }) {
    final r = 13.8 * scale;
    final scaleX = 0.24 + 0.76 * spinCos.abs();

    final rimShift = (1.0 - scaleX) * 3.8 * scale * (spinCos >= 0 ? 1.0 : -1.0);
    if (rimShift.abs() > 0.3) {
      canvas.save();
      canvas.translate(rimShift, 0);
      canvas.scale(scaleX, 1.0);
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()..color = const Color(0xFFC27F10).withValues(alpha: alpha),
      );
      canvas.restore();
    }

    canvas.scale(scaleX, 1.0);

    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawCircle(
      Offset(0, 2.2 * scale),
      r,
      Paint()..color = const Color(0xFF8C5304).withValues(alpha: alpha * 0.22),
    );
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.35),
          colors: <Color>[
            const Color(0xFFFFF8CA).withValues(alpha: alpha),
            const Color(0xFFFFD354).withValues(alpha: alpha),
            const Color(0xFFD98F16).withValues(alpha: alpha),
          ],
          stops: const <double>[0.0, 0.56, 1.0],
        ).createShader(rect),
    );

    canvas.drawCircle(
      Offset.zero,
      r * 0.74,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.2 * scale).clamp(0.8, 1.8)
        ..color = const Color(0xFFFFF6D6).withValues(alpha: alpha * 0.85),
    );

    _drawMiniDollarGlyph(
      canvas: canvas,
      scale: r * 0.42,
      color: PocketPigColors.coinInk.withValues(alpha: alpha * 0.92),
      strokeWidth: (1.5 * scale).clamp(1.0, 2.1),
    );

    canvas.drawCircle(
      Offset(-r * 0.34, -r * 0.36),
      r * 0.16,
      Paint()..color = Colors.white.withValues(alpha: alpha * 0.75),
    );
  }

  void _drawMiniDollarGlyph({
    required Canvas canvas,
    required double scale,
    required Color color,
    required double strokeWidth,
  }) {
    final s = scale;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    canvas.drawLine(Offset(0, -s * 1.18), Offset(0, s * 1.18), paint);
    final sPath = Path()
      ..moveTo(s * 0.56, -s * 0.52)
      ..cubicTo(s * 0.42, -s * 0.96, -s * 0.62, -s * 0.94, -s * 0.56, -s * 0.34)
      ..cubicTo(-s * 0.52, s * 0.08, s * 0.60, -s * 0.04, s * 0.56, s * 0.42)
      ..cubicTo(s * 0.52, s * 0.96, -s * 0.48, s * 0.96, -s * 0.60, s * 0.52);
    canvas.drawPath(sPath, paint);
  }

  void _drawSparkle(Canvas canvas, Offset center, double s, Paint paint) {
    final r = s * 0.62;
    final inner = r * 0.28;
    final path = Path()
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
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MoneyRainPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.skyPieces != skyPieces ||
      oldDelegate.floorPieces != floorPieces;
}
