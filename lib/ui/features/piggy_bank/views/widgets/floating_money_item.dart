import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';

/// Reusable 3D-styled minimalist visual for a coin, banknote, or cash check.
/// Shared by floating items, flying drop animations, and deposit history.
class MoneyVisual extends StatelessWidget {
  const MoneyVisual({
    super.key,
    required this.item,
    required this.width,
    required this.height,
    this.isHovered = false,
  });

  final MoneyItem item;
  final double width;
  final double height;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final glowColor = item.isCoin
        ? PocketPigColors.coinYellow.withValues(alpha: isHovered ? 0.50 : 0.24)
        : PocketPigColors.moneyGreen.withValues(alpha: isHovered ? 0.44 : 0.22);

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: item.isCoin ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: item.isCoin ? null : BorderRadius.circular(18),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: glowColor,
            blurRadius: isHovered ? 24 : 14,
            spreadRadius: isHovered ? 3 : 0,
            offset: Offset(0, isHovered ? 12 : 8),
          ),
          BoxShadow(
            color: PocketPigColors.pinkShadow.withValues(
              alpha: isHovered ? 0.16 : 0.10,
            ),
            blurRadius: isHovered ? 18 : 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: switch (item.kind) {
            MoneyKind.coin => _CoinPainter(item: item, isHovered: isHovered),
            MoneyKind.banknote =>
              _BanknotePainter(item: item, isHovered: isHovered),
            MoneyKind.cashCheck =>
              _CashCheckPainter(item: item, isHovered: isHovered),
          },
        ),
      ),
    );
  }
}

/// Interactive floating coin, banknote, or cash check hovering above the 3D
/// piggy bank. Gently bobs in place, scales up smoothly on mouse hover, and
/// launches a deposit or custom check flow when clicked or tapped.
class FloatingMoneyItem extends StatefulWidget {
  const FloatingMoneyItem({
    super.key,
    required this.item,
    required this.floatAnimation,
    required this.width,
    required this.height,
    required this.onHoverChanged,
    required this.onTap,
  });

  final MoneyItem item;
  final Animation<double> floatAnimation;
  final double width;
  final double height;
  final ValueChanged<bool> onHoverChanged;
  final void Function(MoneyItem item, Offset globalCenter) onTap;

  @override
  State<FloatingMoneyItem> createState() => _FloatingMoneyItemState();
}

class _FloatingMoneyItemState extends State<FloatingMoneyItem> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setHovered(bool hovered) {
    if (_isHovered == hovered) {
      return;
    }
    setState(() => _isHovered = hovered);
    widget.onHoverChanged(hovered);
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    final renderBox = context.findRenderObject() as RenderBox?;
    final globalCenter = renderBox != null
        ? renderBox.localToGlobal(renderBox.size.center(Offset.zero))
        : Offset.zero;
    widget.onTap(widget.item, globalCenter);
  }

  @override
  Widget build(BuildContext context) {
    final targetScale = _isPressed ? 0.92 : (_isHovered ? 1.24 : 1.0);
    final semanticLabel = switch (widget.item.kind) {
      MoneyKind.coin => 'หยอดเหรียญ ${widget.item.value} บาท',
      MoneyKind.banknote => 'หยอดแบงค์ ${widget.item.value} บาท',
      MoneyKind.cashCheck => 'เขียนเช็คเงินสดเพื่อกำหนดจำนวนเงินออมเอง',
    };

    return Semantics(
      button: true,
      label: semanticLabel,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _setHovered(true),
        onExit: (_) => _setHovered(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: _handleTap,
          child: AnimatedBuilder(
            animation: widget.floatAnimation,
            builder: (BuildContext context, Widget? child) {
              final angle =
                  widget.floatAnimation.value * math.pi * 2 +
                  widget.item.phaseOffset;
              final bobY = math.sin(angle) * (widget.item.isCoin ? 6.5 : 5.5);
              final subtleTilt =
                  widget.item.restingTilt + math.cos(angle * 0.85) * 0.030;
              final effectiveTilt = _isHovered ? subtleTilt * 0.22 : subtleTilt;
              final hoverLift = _isHovered ? -8.0 : 0.0;

              return Transform.translate(
                offset: Offset(0, bobY + hoverLift),
                child: Transform.rotate(
                  angle: effectiveTilt,
                  child: child,
                ),
              );
            },
            child: AnimatedScale(
              scale: targetScale,
              duration: const Duration(milliseconds: 210),
              curve: _isPressed ? Curves.easeOut : Curves.easeOutBack,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: MoneyVisual(
                  item: widget.item,
                  width: widget.width,
                  height: widget.height,
                  isHovered: _isHovered,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter({required this.item, required this.isHovered});

  final MoneyItem item;
  final bool isHovered;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 2;
    final center = Offset(size.width / 2, size.height / 2 - 1.5);
    final rimCenter = center.translate(0, 3.8);

    // 3D coin thickness rim
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Color.lerp(item.secondaryColor, const Color(0xFFB57210), 0.35)!,
          item.secondaryColor,
          Color.lerp(item.secondaryColor, const Color(0xFFAA680B), 0.42)!,
        ],
      ).createShader(Rect.fromCircle(center: rimCenter, radius: radius));
    canvas.drawCircle(rimCenter, radius, rimPaint);

    // Main outer coin disc with warm spherical metallic gradient
    final faceRect = Rect.fromCircle(center: center, radius: radius);
    final facePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.38),
        radius: 1.05,
        colors: <Color>[
          item.accentColor,
          item.primaryColor,
          item.secondaryColor,
        ],
        stops: const <double>[0.0, 0.56, 1.0],
      ).createShader(faceRect);
    canvas.drawCircle(center, radius, facePaint);

    // Soft bevel rim outline
    final outerStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: isHovered ? 0.85 : 0.65);
    canvas.drawCircle(center, radius - 0.8, outerStroke);

    // Bimetallic inner core for ฿10 or engraved inner ring for other coins
    if (item.isBimetallic) {
      final innerRadius = radius * 0.68;
      final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
      final innerPaint = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          radius: 1.0,
          colors: <Color>[
            Color(0xFFFFFCF0),
            Color(0xFFFFF0C2),
            Color(0xFFF3D37A),
          ],
        ).createShader(innerRect);
      canvas.drawCircle(center, innerRadius, innerPaint);

      final seamPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = item.secondaryColor.withValues(alpha: 0.65);
      canvas.drawCircle(center, innerRadius, seamPaint);
    } else {
      final innerRing = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Colors.white.withValues(alpha: 0.48);
      canvas.drawCircle(center, radius * 0.77, innerRing);
    }

    // Glossy crescent specular highlight on upper-left
    canvas.save();
    canvas.clipPath(Path()..addOval(faceRect));
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Colors.white.withValues(alpha: isHovered ? 0.62 : 0.45),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromLTWH(
          center.dx - radius,
          center.dy - radius,
          radius * 1.4,
          radius * 1.05,
        ),
      );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(-radius * 0.24, -radius * 0.42),
        width: radius * 1.15,
        height: radius * 0.56,
      ),
      sheenPaint,
    );
    canvas.restore();

    // Crisp embossed coin denomination text
    final fontSize = (radius * 0.66).clamp(13.0, 20.0);
    final shadowPainter = TextPainter(
      text: TextSpan(
        text: item.label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: Colors.white.withValues(alpha: 0.65),
          letterSpacing: -0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final textPainter = TextPainter(
      text: TextSpan(
        text: item.label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: PocketPigColors.coinInk,
          letterSpacing: -0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final textOffset = Offset(
      center.dx - textPainter.width / 2,
      center.dy - textPainter.height / 2,
    );
    shadowPainter.paint(canvas, textOffset.translate(0, 1.0));
    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(covariant _CoinPainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.isHovered != isHovered;
}

class _BanknotePainter extends CustomPainter {
  const _BanknotePainter({required this.item, required this.isHovered});

  final MoneyItem item;
  final bool isHovered;

  @override
  void paint(Canvas canvas, Size size) {
    const cornerRadius = Radius.circular(16);
    final bodyRect = Rect.fromLTWH(0, 0, size.width, size.height - 3.5);
    final rimRect = Rect.fromLTWH(0, 3.5, size.width, size.height - 3.5);

    // 3D stacked-paper thickness edge
    final rimPaint = Paint()
      ..color = Color.lerp(item.secondaryColor, const Color(0xFF0A4D33), 0.35)!;
    canvas.drawRRect(RRect.fromRectAndRadius(rimRect, cornerRadius), rimPaint);

    // Main banknote body with crisp mint-emerald gradient
    final bodyRRect = RRect.fromRectAndRadius(bodyRect, cornerRadius);
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[item.primaryColor, item.secondaryColor],
      ).createShader(bodyRect);
    canvas.drawRRect(bodyRRect, bodyPaint);

    // Decorative soft botanical wave inside clipped body
    canvas.save();
    canvas.clipRRect(bodyRRect);

    final wavePaint = Paint()..color = Colors.white.withValues(alpha: 0.14);
    canvas.drawCircle(
      Offset(bodyRect.width * 0.18, bodyRect.height * 0.85),
      bodyRect.height * 0.72,
      wavePaint,
    );
    canvas.drawCircle(
      Offset(bodyRect.width * 0.90, bodyRect.height * 0.15),
      bodyRect.height * 0.54,
      wavePaint,
    );

    // Diagonal silky top sheen
    final sheenPath = Path()
      ..moveTo(0, 0)
      ..lineTo(bodyRect.width * 0.62, 0)
      ..lineTo(bodyRect.width * 0.32, bodyRect.height)
      ..lineTo(0, bodyRect.height)
      ..close();
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Colors.white.withValues(alpha: isHovered ? 0.28 : 0.19),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(bodyRect);
    canvas.drawPath(sheenPath, sheenPaint);
    canvas.restore();

    // Minimalist rounded inner border frame (extra luminous gold trim for ฿1,000+)
    final isGrandNote = item.value >= 1000;
    final innerFrame = RRect.fromRectAndRadius(
      bodyRect.deflate(5),
      const Radius.circular(11.5),
    );
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isGrandNote ? 1.55 : 1.25
      ..color = item.accentColor.withValues(alpha: isGrandNote ? 0.85 : 0.65);
    canvas.drawRRect(innerFrame, framePaint);

    // Cute miniature piggy-coin seal medallion on the left side
    final emblemCenter = Offset(bodyRect.width * 0.22, bodyRect.height * 0.50);
    final emblemRadius = bodyRect.height * 0.23;
    canvas.drawCircle(
      emblemCenter,
      emblemRadius,
      Paint()..color = item.accentColor.withValues(alpha: isGrandNote ? 0.34 : 0.24),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: emblemCenter,
        width: emblemRadius * 1.15,
        height: emblemRadius * 0.82,
      ),
      Paint()..color = item.accentColor.withValues(alpha: isGrandNote ? 0.94 : 0.85),
    );
    final nostrilPaint = Paint()..color = item.secondaryColor;
    canvas.drawOval(
      Rect.fromCenter(
        center: emblemCenter.translate(-emblemRadius * 0.20, 0),
        width: emblemRadius * 0.20,
        height: emblemRadius * 0.34,
      ),
      nostrilPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: emblemCenter.translate(emblemRadius * 0.20, 0),
        width: emblemRadius * 0.20,
        height: emblemRadius * 0.34,
      ),
      nostrilPaint,
    );

    // Outer subtle white/gold highlight stroke
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect.deflate(0.6), cornerRadius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isGrandNote ? 1.45 : 1.2
        ..color = (isGrandNote ? item.accentColor : Colors.white).withValues(
          alpha: isHovered ? 0.82 : 0.52,
        ),
    );

    // Crisp denomination text auto-fitted cleanly inside the right panel
    final baseFontSize = (bodyRect.height * 0.38).clamp(11.5, 20.0);
    final maxTextWidth = bodyRect.width * 0.56;
    TextPainter buildTextPainter(double size) {
      return TextPainter(
        text: TextSpan(
          text: item.label,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: isGrandNote ? const Color(0xFFFFFCEB) : Colors.white,
            letterSpacing: item.label.length >= 6 ? -0.6 : -0.4,
            shadows: const <Shadow>[
              Shadow(
                color: Color(0x420A4229),
                offset: Offset(0, 1.5),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
    }

    var textPainter = buildTextPainter(baseFontSize);
    if (textPainter.width > maxTextWidth && textPainter.width > 0) {
      final fittedSize =
          (baseFontSize * (maxTextWidth / textPainter.width)).clamp(9.5, baseFontSize);
      textPainter = buildTextPainter(fittedSize);
    }

    final textOffset = Offset(
      bodyRect.width * 0.64 - textPainter.width / 2,
      bodyRect.height * 0.50 - textPainter.height / 2,
    );
    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(covariant _BanknotePainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.isHovered != isHovered;
}

/// Cute minimalist 3D cashier's check card for custom-amount deposits.
class _CashCheckPainter extends CustomPainter {
  const _CashCheckPainter({required this.item, required this.isHovered});

  final MoneyItem item;
  final bool isHovered;

  @override
  void paint(Canvas canvas, Size size) {
    const cornerRadius = Radius.circular(15);
    final bodyRect = Rect.fromLTWH(0, 0, size.width, size.height - 3.5);
    final rimRect = Rect.fromLTWH(0, 3.5, size.width, size.height - 3.5);

    // 3D mint-emerald stacked paper bottom edge
    canvas.drawRRect(
      RRect.fromRectAndRadius(rimRect, cornerRadius),
      Paint()..color = const Color(0xFF1A8454),
    );

    // Soft mint-ivory check paper body
    final bodyRRect = RRect.fromRectAndRadius(bodyRect, cornerRadius);
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFBFFFD), Color(0xFFE0F8EC)],
        ).createShader(bodyRect),
    );

    canvas.save();
    canvas.clipRRect(bodyRRect);

    // Crisp green check header stripe at top
    final stripeH = (bodyRect.height * 0.27).clamp(10.0, 15.0);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, bodyRect.width, stripeH),
      Paint()
        ..shader = const LinearGradient(
          colors: <Color>[Color(0xFF39BA7E), Color(0xFF1F915D)],
        ).createShader(Rect.fromLTWH(0, 0, bodyRect.width, stripeH)),
    );

    // Tiny decorative header dots inside green stripe
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    canvas.drawCircle(Offset(10, stripeH / 2), 2.1, dotPaint);
    canvas.drawCircle(Offset(17, stripeH / 2), 2.1, dotPaint);

    // Tiny "CHECK" micro label in top right of stripe
    if (bodyRect.width >= 74) {
      final headerPainter = TextPainter(
        text: TextSpan(
          text: 'CHECK',
          style: TextStyle(
            fontSize: (stripeH * 0.62).clamp(6.5, 9.0),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      headerPainter.paint(
        canvas,
        Offset(
          bodyRect.width - headerPainter.width - 9,
          (stripeH - headerPainter.height) / 2,
        ),
      );
    }

    // Subtle soft diagonal gloss sheen
    final sheenPath = Path()
      ..moveTo(0, stripeH)
      ..lineTo(bodyRect.width * 0.45, stripeH)
      ..lineTo(bodyRect.width * 0.20, bodyRect.height)
      ..lineTo(0, bodyRect.height)
      ..close();
    canvas.drawPath(
      sheenPath,
      Paint()..color = Colors.white.withValues(alpha: isHovered ? 0.42 : 0.25),
    );
    canvas.restore();

    // Crisp green rounded outline around check card
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect.deflate(0.9), cornerRadius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = PocketPigColors.moneyGreen.withValues(
          alpha: isHovered ? 0.95 : 0.75,
        ),
    );

    // Lower body content: mini check lines + golden stamp + amount/check pill
    final contentTop = (bodyRect.height * 0.27).clamp(10.0, 15.0);
    final contentH = bodyRect.height - contentTop;
    final midY = contentTop + contentH * 0.50;

    // Tiny warm-gold wax seal / coin accent on left
    final sealCenter = Offset(bodyRect.width * 0.16, midY);
    final sealR = (contentH * 0.27).clamp(5.5, 9.5);
    canvas.drawCircle(
      sealCenter,
      sealR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: <Color>[Color(0xFFFFF3C4), Color(0xFFF3BA38)],
        ).createShader(Rect.fromCircle(center: sealCenter, radius: sealR)),
    );
    canvas.drawCircle(
      sealCenter,
      sealR * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.7),
    );

    // Cute check signature lines beneath text if spacious enough
    final linePaint = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = PocketPigColors.moneyGreen.withValues(alpha: 0.24);
    canvas.drawLine(
      Offset(bodyRect.width * 0.30, bodyRect.height - 8.5),
      Offset(bodyRect.width * 0.88, bodyRect.height - 8.5),
      linePaint,
    );

    // Center-right crisp green label (either "เช็ค ฿..." launcher or concrete value)
    final displayText = item.value > 0 ? item.label : 'เช็ค ฿...';
    final fontSize = (contentH * 0.38).clamp(10.0, 14.5);
    final textPainter = TextPainter(
      text: TextSpan(
        text: displayText,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: PocketPigColors.moneyGreenDark,
          letterSpacing: -0.2,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: bodyRect.width * 0.66);

    final textOffset = Offset(
      bodyRect.width * 0.30 +
          (bodyRect.width * 0.62 - textPainter.width) / 2,
      midY - textPainter.height / 2 - 1.0,
    );
    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(covariant _CashCheckPainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.isHovered != isHovered;
}
