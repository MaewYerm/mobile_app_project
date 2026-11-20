import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

/// Atmospheric 3D-fluttering money rain rendered behind the piggy bank
/// whenever a large deposit (>= ฿1,000) triggers the shocked-rich reaction.
///
/// The shower drifts gently with parallax depth, 3D paper-flutter and coin-spin
/// foreshortening, then dissolves smoothly into the pink backdrop.
class MoneyRainBackdrop extends StatefulWidget {
  const MoneyRainBackdrop({super.key, required this.triggerVersion});

  final int triggerVersion;

  @override
  State<MoneyRainBackdrop> createState() => _MoneyRainBackdropState();
}

class _MoneyRainBackdropState extends State<MoneyRainBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_RainMoneyPiece> _pieces = <_RainMoneyPiece>[];
  int _seed = 1000;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5400),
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
    _pieces.clear();

    const totalPieces = 40;
    for (var i = 0; i < totalPieces; i++) {
      final isBanknote = i % 3 != 0; // ~67% banknotes, ~33% golden coins
      final depth = 0.48 + rng.nextDouble() * 0.58; // Parallax layer 0.48..1.06
      final laneX = (i + 0.5) / totalPieces;
      final jitterX = (rng.nextDouble() - 0.5) * 0.14;

      _pieces.add(
        _RainMoneyPiece(
          isBanknote: isBanknote,
          normalizedX: (laneX + jitterX).clamp(0.03, 0.97),
          spawnDelay: rng.nextDouble() * 0.34,
          fallSpeed: (0.72 + rng.nextDouble() * 0.48) * (0.72 + depth * 0.34),
          depth: depth,
          swayAmplitude: (14.0 + rng.nextDouble() * 26.0) * depth,
          swayFrequency: 1.4 + rng.nextDouble() * 1.9,
          phase: rng.nextDouble() * math.pi * 2.0,
          tumbleSpeed: 2.2 + rng.nextDouble() * 3.0,
          baseTilt: (rng.nextDouble() - 0.5) * 0.55,
          tiltWobble: 0.20 + rng.nextDouble() * 0.32,
          fadeOutStart: 0.54 + rng.nextDouble() * 0.14,
        ),
      );
    }

    // Sort back-to-front so nearer bills gently pass in front of distant ones.
    _pieces.sort(
      (_RainMoneyPiece a, _RainMoneyPiece b) => a.depth.compareTo(b.depth),
    );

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
    if (!_controller.isAnimating || _pieces.isEmpty) {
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
                pieces: _pieces,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RainMoneyPiece {
  const _RainMoneyPiece({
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

class _MoneyRainPainter extends CustomPainter {
  const _MoneyRainPainter({
    required this.progress,
    required this.pieces,
  });

  final double progress;
  final List<_RainMoneyPiece> pieces;

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) {
      return;
    }

    // Smooth global dissolve near the tail of the shower so rain melts away softly.
    final globalTailFade = 1.0 - _smoothstep(0.62, 1.0, progress);

    for (final p in pieces) {
      final localElapsed = progress - p.spawnDelay;
      if (localElapsed <= 0.0) {
        continue;
      }
      final lifeWindow = (1.0 - p.spawnDelay).clamp(0.25, 1.0);
      final localT = (localElapsed / lifeWindow).clamp(0.0, 1.0);

      // Gentle entrance from above top edge, smooth fall with air drag.
      final yNorm = -0.10 + localT * 1.24 * p.fallSpeed;
      if (yNorm > 1.12) {
        continue;
      }

      final fadeIn = _smoothstep(0.0, 0.12, localT);
      final pieceTailFade = 1.0 - _smoothstep(p.fadeOutStart, 0.98, localT);
      final bottomDissolve = 1.0 - _smoothstep(0.76, 1.06, yNorm);
      final depthAlpha = (0.36 + (p.depth - 0.48) * 0.72).clamp(0.32, 0.78);
      final alpha =
          (fadeIn * pieceTailFade * globalTailFade * bottomDissolve * depthAlpha)
              .clamp(0.0, 1.0);

      if (alpha <= 0.01) {
        continue;
      }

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
        _paintFallingBanknote(
          canvas: canvas,
          depth: p.depth,
          tumblePhase: tumblePhase,
          alpha: alpha,
        );
      } else {
        _paintFallingCoin(
          canvas: canvas,
          depth: p.depth,
          spinPhase: tumblePhase,
          alpha: alpha,
        );
      }

      canvas.restore();
    }
  }

  void _paintFallingBanknote({
    required Canvas canvas,
    required double depth,
    required double tumblePhase,
    required double alpha,
  }) {
    final w = 48.0 * depth;
    final h = 27.0 * depth;
    final flipCos = math.cos(tumblePhase);
    final scaleY = 0.26 + 0.74 * flipCos.abs();
    final isBackFace = flipCos < 0;

    canvas.scale(1.0, scaleY);

    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final rRect = RRect.fromRectAndRadius(rect, Radius.circular(6.0 * depth));

    // Soft floating shadow
    canvas.drawRRect(
      rRect.shift(Offset(0, 3.0 * depth)),
      Paint()
        ..color = PocketPigColors.moneyGreenDark.withValues(alpha: alpha * 0.16),
    );

    // 3D banknote surface gradient (slightly richer tint on reverse face)
    final topColor = isBackFace
        ? const Color(0xFF43BE83).withValues(alpha: alpha)
        : const Color(0xFF63D99D).withValues(alpha: alpha);
    final bottomColor = isBackFace
        ? const Color(0xFF17774B).withValues(alpha: alpha)
        : const Color(0xFF21965F).withValues(alpha: alpha);

    canvas.drawRRect(
      rRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[topColor, bottomColor],
        ).createShader(rect),
    );

    // Crisp cream inner border
    final innerRRect = RRect.fromRectAndRadius(
      rect.deflate(3.2 * depth),
      Radius.circular(3.8 * depth),
    );
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.1 * depth).clamp(0.8, 1.6)
        ..color = const Color(0xFFEBFBF2).withValues(alpha: alpha * 0.85),
    );

    // Center emblem oval + crisp dollar glyph
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.34, height: h * 0.64),
      Paint()..color = const Color(0xFFEBFBF2).withValues(alpha: alpha * 0.90),
    );

    _drawMiniDollarGlyph(
      canvas: canvas,
      scale: h * 0.22,
      color: PocketPigColors.moneyGreenDark.withValues(alpha: alpha),
      strokeWidth: (1.5 * depth).clamp(1.0, 2.2),
    );

    // Subtle specular sheen diagonally across bill
    canvas.drawLine(
      Offset(-w * 0.36, -h * 0.42),
      Offset(-w * 0.12, h * 0.42),
      Paint()
        ..strokeWidth = 3.2 * depth
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: alpha * 0.28),
    );
  }

  void _paintFallingCoin({
    required Canvas canvas,
    required double depth,
    required double spinPhase,
    required double alpha,
  }) {
    final r = 13.5 * depth;
    final spinCos = math.cos(spinPhase);
    final scaleX = 0.24 + 0.76 * spinCos.abs();

    // 3D coin thickness rim visible when spinning edge-on
    final rimShift = (1.0 - scaleX) * 3.8 * depth * (spinCos >= 0 ? 1.0 : -1.0);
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
        ..strokeWidth = (1.2 * depth).clamp(0.8, 1.8)
        ..color = const Color(0xFFFFF6D6).withValues(alpha: alpha * 0.85),
    );

    _drawMiniDollarGlyph(
      canvas: canvas,
      scale: r * 0.42,
      color: PocketPigColors.coinInk.withValues(alpha: alpha * 0.92),
      strokeWidth: (1.5 * depth).clamp(1.0, 2.1),
    );

    // Specular twinkle dot
    canvas.drawCircle(
      Offset(-r * 0.34, -r * 0.36),
      r * 0.16,
      Paint()..color = Colors.white.withValues(alpha: alpha * 0.72),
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

    // Vertical bar
    canvas.drawLine(Offset(0, -s * 1.18), Offset(0, s * 1.18), paint);

    // Crisp S curve
    final sPath = Path()
      ..moveTo(s * 0.56, -s * 0.52)
      ..cubicTo(s * 0.42, -s * 0.96, -s * 0.62, -s * 0.94, -s * 0.56, -s * 0.34)
      ..cubicTo(-s * 0.52, s * 0.08, s * 0.60, -s * 0.04, s * 0.56, s * 0.42)
      ..cubicTo(s * 0.52, s * 0.96, -s * 0.48, s * 0.96, -s * 0.60, s * 0.52);
    canvas.drawPath(sPath, paint);
  }

  @override
  bool shouldRepaint(covariant _MoneyRainPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.pieces != pieces;
}
