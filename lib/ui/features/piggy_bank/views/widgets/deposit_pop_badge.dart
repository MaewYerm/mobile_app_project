import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

enum _BadgeTier { coin, banknote, heart, fire, jackpot }

class _BadgePalette {
  const _BadgePalette({
    required this.tier,
    required this.gradientColors,
    required this.lipColor,
    required this.glowColor,
    required this.textColor,
    required this.plusColor,
    required this.emblemBgTop,
    required this.emblemBgBottom,
    required this.emblemIconColor,
    required this.sparklePrimary,
    required this.sparkleSecondary,
    required this.fontSize,
  });

  final _BadgeTier tier;
  final List<Color> gradientColors;
  final Color lipColor;
  final Color glowColor;
  final Color textColor;
  final Color plusColor;
  final Color emblemBgTop;
  final Color emblemBgBottom;
  final Color emblemIconColor;
  final Color sparklePrimary;
  final Color sparkleSecondary;
  final double fontSize;
}

/// Plush, glossy, cozy-themed floating "+฿XX" celebration badge that rises
/// playfully from the piggy bank's coin slot on every deposit.
class DepositPopBadge extends StatelessWidget {
  const DepositPopBadge({
    super.key,
    required this.amount,
    required this.isGreenMoney,
    required this.progress,
    required this.tiltSign,
  });

  final int amount;
  final bool isGreenMoney;
  final double progress;
  final double tiltSign;

  static _BadgePalette _paletteFor(int amount, bool isGreenMoney) {
    if (amount >= 1000) {
      return const _BadgePalette(
        tier: _BadgeTier.jackpot,
        gradientColors: <Color>[
          Color(0xFFFFFEF8),
          Color(0xFFFFF1BD),
          Color(0xFFFFD873),
        ],
        lipColor: Color(0xFFE0A425),
        glowColor: Color(0xFFF3BA38),
        textColor: Color(0xFF5D3504),
        plusColor: Color(0xFFD9820B),
        emblemBgTop: Color(0xFFFFE57F),
        emblemBgBottom: Color(0xFFF3A721),
        emblemIconColor: Color(0xFFFFFEF5),
        sparklePrimary: Color(0xFFFFE066),
        sparkleSecondary: Color(0xFFFF85B8),
        fontSize: 18,
      );
    }
    if (amount >= 500) {
      return const _BadgePalette(
        tier: _BadgeTier.fire,
        gradientColors: <Color>[
          Color(0xFFFFFBF4),
          Color(0xFFFFE3B8),
          Color(0xFFFFBD85),
        ],
        lipColor: Color(0xFFE37846),
        glowColor: Color(0xFFFF8A4C),
        textColor: Color(0xFF6B2118),
        plusColor: Color(0xFFD9532F),
        emblemBgTop: Color(0xFFFFB26B),
        emblemBgBottom: Color(0xFFFF6847),
        emblemIconColor: Color(0xFFFFF8E8),
        sparklePrimary: Color(0xFFFFB84D),
        sparkleSecondary: Color(0xFFFF6E6E),
        fontSize: 16.5,
      );
    }
    if (amount >= 100) {
      return const _BadgePalette(
        tier: _BadgeTier.heart,
        gradientColors: <Color>[
          Color(0xFFFFFAFC),
          Color(0xFFFFDCEB),
          Color(0xFFFFB8D7),
        ],
        lipColor: Color(0xFFE36B9E),
        glowColor: PocketPigColors.pinkPrimary,
        textColor: Color(0xFF6E1A42),
        plusColor: PocketPigColors.pinkDeep,
        emblemBgTop: Color(0xFFFF96C2),
        emblemBgBottom: Color(0xFFE84F8D),
        emblemIconColor: Color(0xFFFFFFFF),
        sparklePrimary: Color(0xFFFF7EB6),
        sparkleSecondary: Color(0xFFFFD86B),
        fontSize: 16.5,
      );
    }
    if (isGreenMoney) {
      return const _BadgePalette(
        tier: _BadgeTier.banknote,
        gradientColors: <Color>[
          Color(0xFFF7FFFA),
          Color(0xFFD5F8E6),
          Color(0xFFA7ECC7),
        ],
        lipColor: Color(0xFF39B277),
        glowColor: PocketPigColors.moneyGreen,
        textColor: Color(0xFF125A36),
        plusColor: Color(0xFF1F8E57),
        emblemBgTop: Color(0xFF56D496),
        emblemBgBottom: Color(0xFF229A61),
        emblemIconColor: Color(0xFFF5FFF9),
        sparklePrimary: Color(0xFF4CD992),
        sparkleSecondary: Color(0xFFFF9CC6),
        fontSize: 15.5,
      );
    }
    return const _BadgePalette(
      tier: _BadgeTier.coin,
      gradientColors: <Color>[
        Color(0xFFFFFEF7),
        Color(0xFFFFF1C7),
        Color(0xFFFFDE8A),
      ],
      lipColor: Color(0xFFE0A42B),
      glowColor: PocketPigColors.coinYellow,
      textColor: Color(0xFF633B06),
      plusColor: Color(0xFFC97B0C),
      emblemBgTop: Color(0xFFFFDC6E),
      emblemBgBottom: Color(0xFFEFA524),
      emblemIconColor: Color(0xFFFFFDF0),
      sparklePrimary: Color(0xFFFFD452),
      sparkleSecondary: Color(0xFFFF9BC5),
      fontSize: 15.5,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final palette = _paletteFor(amount, isGreenMoney);

    // Smooth pop-in & gentle fade-out opacity
    final double opacity;
    if (t < 0.14) {
      opacity = Curves.easeOut.transform(t / 0.14);
    } else if (t > 0.72) {
      opacity = 1.0 - Curves.easeIn.transform((t - 0.72) / 0.28);
    } else {
      opacity = 1.0;
    }

    // Playful floating arc: rises gracefully with a gentle horizontal S-sway
    final riseT = Curves.easeOutCubic.transform(t);
    final dy = -riseT * 56.0;
    final dx = tiltSign * math.sin(t * math.pi * 1.35) * 9.0;

    // Jelly squash-and-stretch entrance that settles into a buoyant float
    final double scaleX;
    final double scaleY;
    if (t < 0.26) {
      final u = t / 0.26;
      final pop = Curves.easeOutBack.transform(u);
      final wobble = math.sin(u * math.pi * 2.0) * (1.0 - u) * 0.12;
      scaleX = (0.52 + pop * 0.50) + wobble;
      scaleY = (0.52 + pop * 0.50) - wobble * 0.85;
    } else {
      final settle = (t - 0.26) / 0.74;
      final gentleScale = 1.02 - settle * 0.08;
      scaleX = gentleScale;
      scaleY = gentleScale;
    }

    // Playful tilt that rocks gently back toward upright as it floats up
    final angle = tiltSign *
        (0.095 * (1.0 - riseT) + math.sin(t * math.pi * 2.0) * 0.025);

    // Diagonal specular sheen sweeping across the pill shortly after pop-in
    final sheenT = ((t - 0.12) / 0.46).clamp(0.0, 1.0);
    final sheenStrength = (t > 0.12 && t < 0.58)
        ? math.sin(sheenT * math.pi)
        : 0.0;

    final formattedAmount = formatBaht(amount);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: angle,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: CustomPaint(
              painter: _OrbitSparklesPainter(
                t: t,
                tiltSign: tiltSign,
                primaryColor: palette.sparklePrimary,
                secondaryColor: palette.sparkleSecondary,
                extraSparkles: palette.tier == _BadgeTier.jackpot ||
                    palette.tier == _BadgeTier.heart ||
                    palette.tier == _BadgeTier.fire,
              ),
              child: Container(
                key: const Key('deposit_pop_badge'),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 2.3),
                  boxShadow: <BoxShadow>[
                    // Soft 3D candy underside bevel
                    BoxShadow(
                      color: palette.lipColor.withValues(alpha: 0.55),
                      blurRadius: 0,
                      offset: const Offset(0, 3.0),
                    ),
                    // Luminous tier glow
                    BoxShadow(
                      color: palette.glowColor.withValues(alpha: 0.34),
                      blurRadius: 16,
                      spreadRadius: 1,
                      offset: const Offset(0, 7),
                    ),
                    // Subtle Pocket Pig blush shadow for canvas harmony
                    const BoxShadow(
                      color: PocketPigColors.pinkShadow,
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      // Plush pastel gradient body
                      Container(
                        padding: EdgeInsets.fromLTRB(
                          7,
                          palette.tier == _BadgeTier.jackpot ? 6 : 5,
                          palette.tier == _BadgeTier.jackpot ? 15 : 13,
                          palette.tier == _BadgeTier.jackpot ? 6 : 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: palette.gradientColors,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _TierEmblem(palette: palette),
                            const SizedBox(width: 6),
                            Text.rich(
                              TextSpan(
                                children: <InlineSpan>[
                                  TextSpan(
                                    text: '+',
                                    style: TextStyle(
                                      fontSize: palette.fontSize - 1.5,
                                      fontWeight: FontWeight.w900,
                                      color: palette.plusColor,
                                      height: 1.0,
                                      shadows: const <Shadow>[
                                        Shadow(
                                          color: Color(0xCCFFFFFF),
                                          offset: Offset(0, 1),
                                          blurRadius: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextSpan(
                                    text: formattedAmount,
                                    style: TextStyle(
                                      fontSize: palette.fontSize,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.4,
                                      color: palette.textColor,
                                      height: 1.05,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                      shadows: const <Shadow>[
                                        Shadow(
                                          color: Color(0xCCFFFFFF),
                                          offset: Offset(0, 1),
                                          blurRadius: 1.5,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Glossy top glass highlight crescent
                      Positioned(
                        top: 0,
                        left: 4,
                        right: 4,
                        height: 14,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  Colors.white.withValues(alpha: 0.72),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Animated diagonal shimmer sweep across the pill
                      if (sheenStrength > 0.02)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _PillSheenPainter(
                                sweepT: sheenT,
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
          ),
        ),
      ),
    );
  }
}

class _TierEmblem extends StatelessWidget {
  const _TierEmblem({required this.palette});

  final _BadgePalette palette;

  @override
  Widget build(BuildContext context) {
    final size = palette.tier == _BadgeTier.jackpot ? 24.0 : 21.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[palette.emblemBgTop, palette.emblemBgBottom],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 1.4,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: palette.emblemBgBottom.withValues(alpha: 0.35),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _EmblemGlyphPainter(
          tier: palette.tier,
          color: palette.emblemIconColor,
        ),
      ),
    );
  }
}

class _EmblemGlyphPainter extends CustomPainter {
  const _EmblemGlyphPainter({required this.tier, required this.color});

  final _BadgeTier tier;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    switch (tier) {
      case _BadgeTier.heart:
        final s = size.width * 0.28;
        final path = Path()
          ..moveTo(cx, cy + s * 1.05)
          ..cubicTo(
            cx - s * 1.45,
            cy + s * 0.15,
            cx - s * 1.35,
            cy - s * 1.05,
            cx,
            cy - s * 0.32,
          )
          ..cubicTo(
            cx + s * 1.35,
            cy - s * 1.05,
            cx + s * 1.45,
            cy + s * 0.15,
            cx,
            cy + s * 1.05,
          )
          ..close();
        canvas.drawPath(path, paint);

      case _BadgeTier.fire:
        final s = size.width * 0.30;
        final path = Path()
          ..moveTo(cx, cy - s * 1.25)
          ..quadraticBezierTo(cx + s * 0.95, cy - s * 0.15, cx + s * 0.72, cy + s * 0.55)
          ..quadraticBezierTo(cx + s * 0.45, cy + s * 1.15, cx, cy + s * 1.1)
          ..quadraticBezierTo(cx - s * 0.55, cy + s * 1.12, cx - s * 0.75, cy + s * 0.48)
          ..quadraticBezierTo(cx - s * 0.92, cy - s * 0.22, cx, cy - s * 1.25)
          ..close();
        canvas.drawPath(path, paint);

      case _BadgeTier.banknote:
        // Crisp 4-point sparkle diamond for lush banknotes
        _drawFourPointStar(canvas, Offset(cx, cy), size.width * 0.32, paint);

      case _BadgeTier.jackpot:
        // Cute 5-point crown/star for >= ฿1,000 jackpot
        _drawFivePointStar(canvas, Offset(cx, cy), size.width * 0.34, paint);

      case _BadgeTier.coin:
        // Cute 5-point star matching Pocket Pig's logo coin!
        _drawFivePointStar(canvas, Offset(cx, cy), size.width * 0.32, paint);
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double r, Paint paint) {
    final inner = r * 0.30;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner * 0.4, c.dy - inner * 0.4, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner * 0.4, c.dy + inner * 0.4, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner * 0.4, c.dy + inner * 0.4, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner * 0.4, c.dy - inner * 0.4, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawFivePointStar(Canvas canvas, Offset c, double outerR, Paint paint) {
    final innerR = outerR * 0.46;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * (math.pi / 5);
      final r = i.isEven ? outerR : innerR;
      final px = c.dx + math.cos(angle) * r;
      final py = c.dy + math.sin(angle) * r;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EmblemGlyphPainter oldDelegate) =>
      oldDelegate.tier != tier || oldDelegate.color != color;
}

class _PillSheenPainter extends CustomPainter {
  const _PillSheenPainter({required this.sweepT, required this.strength});

  final double sweepT;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final x = -size.width * 0.35 + sweepT * size.width * 1.7;
    final bandW = size.width * 0.26;
    final path = Path()
      ..moveTo(x - bandW * 0.4, 0)
      ..lineTo(x + bandW * 0.4, 0)
      ..lineTo(x + bandW * 0.05, size.height)
      ..lineTo(x - bandW * 0.75, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.65 * strength),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(x - bandW, 0, bandW * 2.0, size.height)),
    );
  }

  @override
  bool shouldRepaint(covariant _PillSheenPainter oldDelegate) =>
      oldDelegate.sweepT != sweepT || oldDelegate.strength != strength;
}

/// Delicate 4-point sparkles and tiny pastel dots twinkling around the badge.
class _OrbitSparklesPainter extends CustomPainter {
  const _OrbitSparklesPainter({
    required this.t,
    required this.tiltSign,
    required this.primaryColor,
    required this.secondaryColor,
    required this.extraSparkles,
  });

  final double t;
  final double tiltSign;
  final Color primaryColor;
  final Color secondaryColor;
  final bool extraSparkles;

  @override
  void paint(Canvas canvas, Size size) {
    final burst = Curves.easeOutCubic.transform((t / 0.85).clamp(0.0, 1.0));
    final sparkleFade = t < 0.12
        ? t / 0.12
        : (t > 0.65 ? (1.0 - (t - 0.65) / 0.35).clamp(0.0, 1.0) : 1.0);
    if (sparkleFade <= 0.02) return;

    final cx = size.width / 2;
    final cy = size.height / 2;

    final spots = <(Offset, double, bool, double)>[
      // (relative anchor, max radius, isPrimary, phase)
      (Offset(-size.width * 0.54 - burst * 10, -size.height * 0.42 - burst * 8), 6.2, true, 0.0),
      (Offset(size.width * 0.56 + burst * 11, -size.height * 0.36 - burst * 9), 5.4, false, 1.4),
      (Offset(size.width * 0.48 + burst * 8, size.height * 0.46 + burst * 4), 4.2, true, 2.6),
      if (extraSparkles)
        (Offset(-size.width * 0.44 - burst * 9, size.height * 0.44 + burst * 5), 4.8, false, 3.5),
      if (extraSparkles)
        (Offset(tiltSign * size.width * 0.12, -size.height * 0.66 - burst * 10), 5.6, true, 0.8),
    ];

    for (final (offset, maxR, isPrimary, phase) in spots) {
      final twinkle = 0.65 + 0.35 * math.sin(t * math.pi * 4.0 + phase);
      final r = maxR * twinkle * (0.4 + 0.6 * burst);
      final center = Offset(cx + offset.dx, cy + offset.dy);
      final color = (isPrimary ? primaryColor : secondaryColor)
          .withValues(alpha: (0.92 * sparkleFade).clamp(0.0, 1.0));

      final inner = r * 0.28;
      final star = Path()
        ..moveTo(center.dx, center.dy - r)
        ..quadraticBezierTo(center.dx + inner * 0.4, center.dy - inner * 0.4, center.dx + r, center.dy)
        ..quadraticBezierTo(center.dx + inner * 0.4, center.dy + inner * 0.4, center.dx, center.dy + r)
        ..quadraticBezierTo(center.dx - inner * 0.4, center.dy + inner * 0.4, center.dx - r, center.dy)
        ..quadraticBezierTo(center.dx - inner * 0.4, center.dy - inner * 0.4, center.dx, center.dy - r)
        ..close();
      canvas.drawPath(star, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitSparklesPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
