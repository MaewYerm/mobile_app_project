import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'hand_drawn_fx.dart';

/// Full-screen blazing hand-drawn border flames triggered when depositing ฿500.
///
/// Renders low-framerate (~9.5 FPS) hand-inked flames with thick, uneven comic
/// outlines rising along the bottom and curving up the left and right edges of
/// the screen while keeping the center piggy bank and controls unobstructed.
class FireEdgeOverlay extends StatefulWidget {
  const FireEdgeOverlay({super.key, required this.triggerVersion});

  final int triggerVersion;

  @override
  State<FireEdgeOverlay> createState() => _FireEdgeOverlayState();
}

class _FireEdgeOverlayState extends State<FireEdgeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..addStatusListener(_handleStatusChanged);

    if (widget.triggerVersion > 0) {
      _startBlaze();
    }
  }

  @override
  void didUpdateWidget(covariant FireEdgeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerVersion != oldWidget.triggerVersion &&
        widget.triggerVersion > 0) {
      _startBlaze();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {});
    }
  }

  void _startBlaze() {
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
      key: const Key('fire_edge_overlay_active'),
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              size: Size.infinite,
              painter: _FireEdgePainter(progress: _controller.value),
            );
          },
        ),
      ),
    );
  }
}

class _FireEdgePainter extends CustomPainter {
  const _FireEdgePainter({required this.progress});

  final double progress;

  double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    // Fast fiery surge-in, roaring steady hold, smooth shrink & dissolve out
    final surgeIn = Curves.easeOutBack.transform(
      (progress / 0.13).clamp(0.0, 1.0),
    );
    final fadeOut = 1.0 - _smoothstep(0.74, 1.0, progress);
    final scaleEnv = (surgeIn * (0.25 + 0.75 * fadeOut)).clamp(0.0, 1.15);
    final alpha = (_smoothstep(0.0, 0.08, progress) * fadeOut).clamp(0.0, 1.0);
    if (alpha <= 0.01) return;

    // Crisp ~9.5 FPS hand-drawn illustration frame stepping
    final frame = HandDrawnFx.steppedFrame(progress * 3.5, fps: 9.5);
    final isCompact = size.width < 560;

    // 1. Warm fiery screen-edge vignette glow framing the entire viewport
    final edgeGlow = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      edgeGlow,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.96,
          colors: <Color>[
            Colors.transparent,
            const Color(0xFFFF7A26).withValues(alpha: 0.10 * alpha),
            const Color(0xFFFF3A44).withValues(alpha: 0.30 * alpha),
          ],
          stops: const <double>[0.58, 0.84, 1.0],
        ).createShader(edgeGlow),
    );

    // 2. Left & Right screen-edge climbing hand-drawn flames
    final sideCount = (size.height / (isCompact ? 96 : 112)).round().clamp(5, 9);
    for (final isLeft in const <bool>[true, false]) {
      final sign = isLeft ? 1.0 : -1.0;
      final edgeX = isLeft ? -4.0 : size.width + 4.0;
      for (var i = 0; i < sideCount; i++) {
        final frac = (i + 0.35) / sideCount;
        // Taller near bottom corners, tapering gracefully toward top corners
        final cornerBoost = 0.58 + frac * 0.72;
        final y = size.height * (0.12 + frac * 0.86);
        final w = (isCompact ? 34.0 : 44.0) * cornerBoost * scaleEnv;
        final h = (isCompact ? 54.0 : 74.0) * cornerBoost * scaleEnv;

        HandDrawnFx.drawFlameTongue(
          canvas: canvas,
          base: Offset(edgeX, y),
          width: w,
          height: h,
          frame: frame,
          seed: (isLeft ? 100 : 200) + i * 7,
          angle: sign * (math.pi * 0.34 - frac * 0.14),
          alpha: alpha * (0.82 + frac * 0.18),
          inkScale: 1.05,
          showEmber: i.isEven,
        );
      }
    }

    // 3. Bottom edge roaring hand-drawn flame row (back row + punchy foreground tongues)
    final bottomCount = (size.width / (isCompact ? 42 : 58)).round().clamp(8, 22);
    for (var i = 0; i <= bottomCount; i++) {
      final frac = i / bottomCount;
      // Keep center bottom slightly lower so the goal pill stays super readable,
      // while corners roar higher!
      final distFromCenter = (frac - 0.5).abs() * 2.0; // 0 center .. 1 edge
      final heightBoost = 0.62 + distFromCenter * 0.78;
      final x = frac * size.width;
      final w = (size.width / bottomCount) * 1.48 * scaleEnv;
      final h = (isCompact ? 68.0 : 88.0) * heightBoost * scaleEnv;

      HandDrawnFx.drawFlameTongue(
        canvas: canvas,
        base: Offset(x, size.height + 10.0),
        width: w,
        height: h,
        frame: frame,
        seed: 300 + i * 11,
        angle: (0.5 - frac) * 0.24,
        alpha: alpha,
        inkScale: 1.10,
        showEmber: i % 2 == 0,
      );
    }

    // 4. Subtle top-corner flickering flame accents for full-screen heat feel
    for (final isLeft in const <bool>[true, false]) {
      final sign = isLeft ? 1.0 : -1.0;
      HandDrawnFx.drawFlameTongue(
        canvas: canvas,
        base: Offset(isLeft ? -4.0 : size.width + 4.0, -4.0),
        width: (isCompact ? 46.0 : 62.0) * scaleEnv,
        height: (isCompact ? 66.0 : 86.0) * scaleEnv,
        frame: frame,
        seed: isLeft ? 501 : 509,
        angle: isLeft ? math.pi * 0.74 : -math.pi * 0.74,
        alpha: alpha * 0.85,
        inkScale: 1.0,
        showEmber: false,
      );
      HandDrawnFx.drawFlameTongue(
        canvas: canvas,
        base: Offset(
          isLeft ? size.width * 0.08 : size.width * 0.92,
          -6.0,
        ),
        width: (isCompact ? 34.0 : 46.0) * scaleEnv,
        height: (isCompact ? 44.0 : 58.0) * scaleEnv,
        frame: frame,
        seed: isLeft ? 521 : 529,
        angle: math.pi - sign * 0.22,
        alpha: alpha * 0.72,
        inkScale: 0.95,
        showEmber: false,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FireEdgePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
