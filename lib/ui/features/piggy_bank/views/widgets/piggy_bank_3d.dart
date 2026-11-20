import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/pig_mood.dart';
import '../../../../core/theme/pocket_pig_theme.dart';

/// Interactive 3D-shaded sculpted piggy bank centerpiece with unlockable
/// skins (pink, silver, gold) and 3D-projected accessories.
class PiggyBank3D extends StatefulWidget {
  const PiggyBank3D({
    super.key,
    required this.size,
    required this.mood,
    required this.targetYaw,
    required this.targetPitch,
    required this.celebrationVersion,
    required this.petVersion,
    required this.slotAnchorKey,
    required this.onTapPig,
    this.customization = const PigCustomization(),
    this.lastDepositedItem,
    this.cheerMessage,
    this.fullnessRatio = 0.0,
  });

  final double size;
  final PigMood mood;
  final double targetYaw;
  final double targetPitch;
  final int celebrationVersion;
  final int petVersion;
  final GlobalKey slotAnchorKey;
  final VoidCallback onTapPig;
  final PigCustomization customization;
  final MoneyItem? lastDepositedItem;
  final String? cheerMessage;
  final double fullnessRatio;

  @override
  State<PiggyBank3D> createState() => _PiggyBank3DState();
}

class _PiggyBank3DState extends State<PiggyBank3D>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _celebrateController;
  late final AnimationController _petController;

  double _currentYaw = 0.0;
  double _currentPitch = 0.0;
  double _dragYaw = 0.0;
  double _dragPitch = 0.0;
  bool _isDragging = false;
  bool _isHovered = false;

  final List<_CelebrationParticle> _particles = <_CelebrationParticle>[];
  final math.Random _random = math.Random(42);
  int _lastPopAmount = 0;
  bool _lastPopIsGreenMoney = false;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )
      ..addListener(_stepOrientation)
      ..repeat();

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    _petController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didUpdateWidget(covariant PiggyBank3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.celebrationVersion != oldWidget.celebrationVersion) {
      _triggerCelebration(widget.lastDepositedItem);
    }
    if (widget.petVersion != oldWidget.petVersion) {
      _triggerPetBounce();
    }
  }

  void _stepOrientation() {
    final desiredYaw = _isDragging
        ? _dragYaw
        : (widget.targetYaw + _dragYaw).clamp(-0.55, 0.55);
    final desiredPitch = _isDragging
        ? _dragPitch
        : (widget.targetPitch + _dragPitch).clamp(-0.36, 0.36);

    if (!_isDragging) {
      _dragYaw *= 0.88;
      _dragPitch *= 0.88;
      if (_dragYaw.abs() < 0.001) _dragYaw = 0;
      if (_dragPitch.abs() < 0.001) _dragPitch = 0;
    }

    _currentYaw += (desiredYaw - _currentYaw) * 0.14;
    _currentPitch += (desiredPitch - _currentPitch) * 0.14;
  }

  void _triggerCelebration(MoneyItem? item) {
    final isGreen = item != null && (item.isBanknote || item.isCashCheck);
    _lastPopAmount = item?.value ?? 0;
    _lastPopIsGreenMoney = isGreen;
    _spawnParticles(
      count: isGreen ? 22 : 14,
      includeGreen: isGreen,
      includeGold: true,
    );
    _celebrateController.forward(from: 0.0);
  }

  void _triggerPetBounce() {
    _lastPopAmount = 0;
    _spawnParticles(count: 10, includeGreen: false, includeGold: true);
    _petController.forward(from: 0.0);
  }

  void _spawnParticles({
    required int count,
    required bool includeGreen,
    required bool includeGold,
  }) {
    _particles.clear();
    for (var i = 0; i < count; i++) {
      final spreadAngle =
          -math.pi / 2 + (_random.nextDouble() - 0.5) * math.pi * 1.15;
      final speed = 0.58 + _random.nextDouble() * 0.65;
      final roll = _random.nextDouble();
      final _ParticleKind kind;
      final Color color;
      if (roll < 0.44) {
        kind = _ParticleKind.heart;
        color = i.isEven
            ? PocketPigColors.pinkPrimary
            : PocketPigColors.pinkBright;
      } else if (roll < 0.78 && includeGold) {
        kind = _ParticleKind.sparkle;
        color = PocketPigColors.coinYellow;
      } else if (includeGreen) {
        kind = _ParticleKind.dot;
        color = PocketPigColors.moneyGreen;
      } else {
        kind = _ParticleKind.sparkle;
        color = PocketPigColors.pinkDeep;
      }

      _particles.add(
        _CelebrationParticle(
          angle: spreadAngle,
          speed: speed,
          size: 7.0 + _random.nextDouble() * 8.0,
          spin: (_random.nextDouble() - 0.5) * 4.0,
          kind: kind,
          color: color,
        ),
      );
    }
  }

  @override
  void dispose() {
    _idleController
      ..removeListener(_stepOrientation)
      ..dispose();
    _celebrateController.dispose();
    _petController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stageSize = widget.size;
    final haloRimColor = switch (widget.customization.skin) {
      PigSkin.pink => PocketPigColors.stageGlowRim,
      PigSkin.silver => const Color(0xFFD5E1F0),
      PigSkin.gold => const Color(0xFFFFE08A),
    };

    return Semantics(
      button: true,
      label: 'กระปุกหมู 3D แตะเพื่อให้หมูดีใจ หรือลากเพื่อหมุนดู',
      child: SizedBox(
        width: stageSize,
        height: stageSize * 0.96,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            // Soft luminous halo behind the 3D piggy bank so it stands out.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        PocketPigColors.stageGlowCenter.withValues(alpha: 0.94),
                        haloRimColor.withValues(
                          alpha: 0.38 + widget.fullnessRatio * 0.14,
                        ),
                        PocketPigColors.canvasMid.withValues(alpha: 0.0),
                      ],
                      stops: const <double>[0.0, 0.56, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // Interactive 3D piggy canvas (hover, tap, drag-to-rotate)
            MouseRegion(
              cursor: _isDragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.click,
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTapPig();
                },
                onPanStart: (_) => setState(() => _isDragging = true),
                onPanUpdate: (DragUpdateDetails details) {
                  _dragYaw = (_dragYaw + details.delta.dx * 0.0085).clamp(
                    -0.55,
                    0.55,
                  );
                  _dragPitch = (_dragPitch - details.delta.dy * 0.0065).clamp(
                    -0.34,
                    0.34,
                  );
                },
                onPanEnd: (_) => setState(() => _isDragging = false),
                onPanCancel: () => setState(() => _isDragging = false),
                child: AnimatedBuilder(
                  animation: Listenable.merge(<Listenable>[
                    _idleController,
                    _celebrateController,
                    _petController,
                  ]),
                  builder: (BuildContext context, Widget? child) {
                    return CustomPaint(
                      size: Size(stageSize, stageSize * 0.96),
                      painter: _PiggyBank3DPainter(
                        idlePhase: _idleController.value,
                        celebrateT: _celebrateController.isAnimating
                            ? _celebrateController.value
                            : 0.0,
                        petT: _petController.isAnimating
                            ? _petController.value
                            : 0.0,
                        yaw: _currentYaw,
                        pitch: _currentPitch,
                        mood: widget.mood,
                        customization: widget.customization,
                        isHovered: _isHovered,
                        fullnessRatio: widget.fullnessRatio,
                        particles: _particles,
                        showSlotGlow: _celebrateController.isAnimating,
                        slotGlowColor: _lastPopIsGreenMoney
                            ? PocketPigColors.moneyGreen
                            : PocketPigColors.coinYellow,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Exact invisible target anchor positioned at the top coin slot.
            Positioned(
              top: stageSize * 0.24,
              child: IgnorePointer(
                child: SizedBox(
                  key: widget.slotAnchorKey,
                  width: 8,
                  height: 8,
                ),
              ),
            ),

            // Floating "+฿XX" celebration pop badge rising from the coin slot.
            Positioned(
              top: stageSize * 0.04,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _celebrateController,
                  builder: (BuildContext context, Widget? child) {
                    final t = _celebrateController.value;
                    if (!_celebrateController.isAnimating ||
                        _lastPopAmount <= 0) {
                      return const SizedBox.shrink();
                    }
                    final opacity = t < 0.18
                        ? (t / 0.18)
                        : (t > 0.72 ? (1.0 - (t - 0.72) / 0.28) : 1.0);
                    final dy = -Curves.easeOutCubic.transform(t) * 44;
                    final scale = t < 0.22
                        ? 0.6 + Curves.easeOutBack.transform(t / 0.22) * 0.45
                        : 1.05 - t * 0.10;

                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _lastPopIsGreenMoney
                                  ? PocketPigColors.moneyGreen
                                  : PocketPigColors.coinYellow,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: (_lastPopIsGreenMoney
                                          ? PocketPigColors.moneyGreen
                                          : PocketPigColors.coinYellow)
                                      .withValues(alpha: 0.36),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Text(
                              '+${formatBaht(_lastPopAmount)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _lastPopIsGreenMoney
                                    ? Colors.white
                                    : PocketPigColors.coinInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Friendly minimalist speech bubble beneath the pig
            Positioned(
              bottom: -14,
              child: IgnorePointer(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (Widget child, Animation<double> anim) {
                    return FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.85, end: 1.0)
                            .animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: widget.cheerMessage == null
                      ? const SizedBox.shrink(key: ValueKey<String>('empty'))
                      : Container(
                          key: ValueKey<String>(widget.cheerMessage!),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: PocketPigColors.surfaceGlass,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: PocketPigColors.borderSoftPink,
                              width: 1.5,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: PocketPigColors.pinkShadow,
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Text(
                            widget.cheerMessage!,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: PocketPigColors.textPrimary,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PigSkinPalette {
  const _PigSkinPalette({
    required this.bodyStops,
    required this.bounceLight,
    required this.snoutStops,
    required this.snoutShadow,
    required this.nostrilTop,
    required this.nostrilBottom,
    required this.nostrilHighlight,
    required this.earOuterStops,
    required this.earInnerTop,
    required this.earInnerBottom,
    required this.legFrontStops,
    required this.legBackStops,
    required this.hoofFront,
    required this.hoofBack,
    required this.tailMain,
    required this.tailShadow,
    required this.slotLipTop,
    required this.slotLipBottom,
    required this.floorShadowCore,
    required this.floorShadowEdge,
    required this.blushColor,
    required this.featureInk,
    required this.metallicSparkle,
  });

  final List<Color> bodyStops;
  final Color bounceLight;
  final List<Color> snoutStops;
  final Color snoutShadow;
  final Color nostrilTop;
  final Color nostrilBottom;
  final Color nostrilHighlight;
  final List<Color> earOuterStops;
  final Color earInnerTop;
  final Color earInnerBottom;
  final List<Color> legFrontStops;
  final List<Color> legBackStops;
  final Color hoofFront;
  final Color hoofBack;
  final Color tailMain;
  final Color tailShadow;
  final Color slotLipTop;
  final Color slotLipBottom;
  final Color floorShadowCore;
  final Color floorShadowEdge;
  final Color blushColor;
  final Color featureInk;
  final Color? metallicSparkle;

  static _PigSkinPalette of(PigSkin skin) {
    return switch (skin) {
      PigSkin.pink => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFE5F1),
          Color(0xFFFFB2D1),
          Color(0xFFF57DB0),
          Color(0xFFD64F8A),
        ],
        bounceLight: Color(0xFFFFDCEB),
        snoutStops: <Color>[
          Color(0xFFFFD4E6),
          Color(0xFFFF98C3),
          Color(0xFFE7649C),
          Color(0xFFC9447E),
        ],
        snoutShadow: Color(0x30BF3D77),
        nostrilTop: Color(0xFF541833),
        nostrilBottom: Color(0xFF8C3159),
        nostrilHighlight: Color(0xFFFFBBD7),
        earOuterStops: <Color>[
          Color(0xFFFFD8E9),
          Color(0xFFFF9FC7),
          Color(0xFFDF5C95),
        ],
        earInnerTop: Color(0xFFDF558D),
        earInnerBottom: Color(0xFFFF94BC),
        legFrontStops: <Color>[
          Color(0xFFFFB4D3),
          Color(0xFFF074A9),
          Color(0xFFD14E86),
        ],
        legBackStops: <Color>[Color(0xFFE970A5), Color(0xFFC5447B)],
        hoofFront: Color(0xFFDC5790),
        hoofBack: Color(0xFFB53B70),
        tailMain: Color(0xFFFF96C2),
        tailShadow: Color(0xFFD14B85),
        slotLipTop: Color(0xFFDD5B93),
        slotLipBottom: Color(0xFFFFD4E7),
        floorShadowCore: Color(0x42C84781),
        floorShadowEdge: Color(0x16DF6EA2),
        blushColor: Color(0xFFFF5E96),
        featureInk: Color(0xFF47182E),
        metallicSparkle: null,
      ),
      PigSkin.silver => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFE8EFF8),
          Color(0xFFBDCAD9),
          Color(0xFF8495AA),
        ],
        bounceLight: Color(0xFFF5F9FF),
        snoutStops: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFDFE8F3),
          Color(0xFFAAB9CC),
          Color(0xFF7B8CA3),
        ],
        snoutShadow: Color(0x3363748B),
        nostrilTop: Color(0xFF334052),
        nostrilBottom: Color(0xFF5C6E85),
        nostrilHighlight: Color(0xFFEBF2FA),
        earOuterStops: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFD3DFEC),
          Color(0xFF8E9FB4),
        ],
        earInnerTop: Color(0xFF9EAAC0),
        earInnerBottom: Color(0xFFE8D0DE),
        legFrontStops: <Color>[
          Color(0xFFF2F7FC),
          Color(0xFFBAC8D9),
          Color(0xFF8090A6),
        ],
        legBackStops: <Color>[Color(0xFFA8B7C9), Color(0xFF73849A)],
        hoofFront: Color(0xFF8596AC),
        hoofBack: Color(0xFF66768C),
        tailMain: Color(0xFFD7E1EE),
        tailShadow: Color(0xFF8495AA),
        slotLipTop: Color(0xFF8393A8),
        slotLipBottom: Color(0xFFFFFFFF),
        floorShadowCore: Color(0x3D6A7D96),
        floorShadowEdge: Color(0x168A9EB8),
        blushColor: Color(0xFFFF88B5),
        featureInk: Color(0xFF2B3545),
        metallicSparkle: Color(0xFFFFFFFF),
      ),
      PigSkin.gold => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFFDE6),
          Color(0xFFFFE585),
          Color(0xFFF3BA34),
          Color(0xFFC37D0D),
        ],
        bounceLight: Color(0xFFFFF7CC),
        snoutStops: <Color>[
          Color(0xFFFFFAD1),
          Color(0xFFFFDA66),
          Color(0xFFE6A31D),
          Color(0xFFB57008),
        ],
        snoutShadow: Color(0x389D6006),
        nostrilTop: Color(0xFF5C3504),
        nostrilBottom: Color(0xFF8D550B),
        nostrilHighlight: Color(0xFFFFF0B2),
        earOuterStops: <Color>[
          Color(0xFFFFFBE0),
          Color(0xFFFFD868),
          Color(0xFFD08C14),
        ],
        earInnerTop: Color(0xFFC98010),
        earInnerBottom: Color(0xFFFFC15E),
        legFrontStops: <Color>[
          Color(0xFFFFF0A8),
          Color(0xFFF0B530),
          Color(0xFFBC780D),
        ],
        legBackStops: <Color>[Color(0xFFDDA020), Color(0xFFA66808)],
        hoofFront: Color(0xFFC47E0F),
        hoofBack: Color(0xFF9C6007),
        tailMain: Color(0xFFFFD55E),
        tailShadow: Color(0xFFC17D10),
        slotLipTop: Color(0xFFC57F10),
        slotLipBottom: Color(0xFFFFF6C6),
        floorShadowCore: Color(0x40A66D0D),
        floorShadowEdge: Color(0x18D19724),
        blushColor: Color(0xFFFF7A8C),
        featureInk: Color(0xFF4F2B04),
        metallicSparkle: Color(0xFFFFF4B8),
      ),
    };
  }
}

enum _ParticleKind { heart, sparkle, dot }

class _CelebrationParticle {
  const _CelebrationParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spin,
    required this.kind,
    required this.color,
  });

  final double angle;
  final double speed;
  final double size;
  final double spin;
  final _ParticleKind kind;
  final Color color;
}

class _ProjectedPoint {
  const _ProjectedPoint(this.offset, this.z, this.scale);

  final Offset offset;
  final double z;
  final double scale;
}

class _PiggyBank3DPainter extends CustomPainter {
  const _PiggyBank3DPainter({
    required this.idlePhase,
    required this.celebrateT,
    required this.petT,
    required this.yaw,
    required this.pitch,
    required this.mood,
    required this.customization,
    required this.isHovered,
    required this.fullnessRatio,
    required this.particles,
    required this.showSlotGlow,
    required this.slotGlowColor,
  });

  final double idlePhase;
  final double celebrateT;
  final double petT;
  final double yaw;
  final double pitch;
  final PigMood mood;
  final PigCustomization customization;
  final bool isHovered;
  final double fullnessRatio;
  final List<_CelebrationParticle> particles;
  final bool showSlotGlow;
  final Color slotGlowColor;

  _ProjectedPoint _project({
    required double x,
    required double y,
    required double z,
    required double yawAngle,
    required double pitchAngle,
    required double radius,
    required Offset origin,
  }) {
    final cosY = math.cos(yawAngle);
    final sinY = math.sin(yawAngle);
    final cosP = math.cos(pitchAngle);
    final sinP = math.sin(pitchAngle);

    final x1 = x * cosY + z * sinY;
    final z1 = -x * sinY + z * cosY;
    final y2 = y * cosP - z1 * sinP;
    final z2 = y * sinP + z1 * cosP;

    const fov = 3.8;
    final persp = fov / (fov - z2);
    return _ProjectedPoint(
      Offset(origin.dx + x1 * radius * persp, origin.dy + y2 * radius * persp),
      z2,
      persp,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final palette = _PigSkinPalette.of(customization.skin);
    final breathWave = math.sin(idlePhase * math.pi * 2);
    final isJoyful = mood == PigMood.happy || mood == PigMood.ecstatic;
    final isCurious = mood == PigMood.curious;

    double jumpY = 0.0;
    double scaleX = 1.0 + breathWave * 0.014;
    double scaleY = 1.0 - breathWave * 0.014;
    double wiggleAngle = 0.0;

    if (celebrateT > 0 && celebrateT < 1.0) {
      if (celebrateT < 0.16) {
        final u = Curves.easeOut.transform(celebrateT / 0.16);
        scaleX += 0.10 * u;
        scaleY -= 0.10 * u;
        jumpY = 6.0 * u;
      } else if (celebrateT < 0.56) {
        final u = (celebrateT - 0.16) / 0.40;
        final arc = math.sin(u * math.pi);
        jumpY = -26.0 * arc;
        scaleX -= 0.06 * arc;
        scaleY += 0.07 * arc;
        wiggleAngle = math.sin(u * math.pi * 2.5) * 0.095 * arc;
      } else {
        final u = (celebrateT - 0.56) / 0.44;
        final damp = (1.0 - u) * math.sin(u * math.pi * 2.2);
        scaleX += 0.065 * damp;
        scaleY -= 0.065 * damp;
        wiggleAngle = damp * 0.04;
      }
    } else if (petT > 0 && petT < 1.0) {
      final damp = (1.0 - petT) * math.sin(petT * math.pi * 3.0);
      wiggleAngle = damp * 0.10;
      scaleX += 0.055 * damp;
      scaleY -= 0.055 * damp;
      jumpY = -8.0 * math.sin(petT * math.pi);
    }

    if (isHovered && celebrateT == 0) {
      scaleX += 0.018;
      scaleY += 0.018;
    }

    final chubbyBonus = 1.0 + fullnessRatio * 0.035;
    final radius = math.min(size.width, size.height) * 0.34 * chubbyBonus;
    final baseCenter = Offset(size.width * 0.5, size.height * 0.52);

    // 1. Soft contact shadow on the pedestal floor
    final shadowFactor = (1.0 + jumpY / 95.0).clamp(0.72, 1.08);
    final shadowCenter = Offset(
      baseCenter.dx + yaw * radius * 0.18,
      baseCenter.dy + radius * 0.87,
    );
    final shadowRect = Rect.fromCenter(
      center: shadowCenter,
      width: radius * 1.65 * shadowFactor,
      height: radius * 0.38 * shadowFactor,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            palette.floorShadowCore.withValues(alpha: 0.28 * shadowFactor),
            palette.floorShadowEdge.withValues(alpha: 0.10 * shadowFactor),
            Colors.transparent,
          ],
          stops: const <double>[0.0, 0.62, 1.0],
        ).createShader(shadowRect),
    );

    final bodyOrigin = baseCenter.translate(0, jumpY);
    canvas.save();
    canvas.translate(bodyOrigin.dx, bodyOrigin.dy);
    canvas.rotate(wiggleAngle);
    canvas.scale(scaleX, scaleY);
    canvas.translate(-bodyOrigin.dx, -bodyOrigin.dy);

    final effYaw = yaw;
    final effPitch = pitch + (isCurious ? -0.09 : 0.0);

    // 2. Curly 3D Tail
    _paintCurlyTail(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isJoyful: isJoyful,
    );

    // 3. Back pair of legs
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: const Offset(-0.42, 0.63),
      zPos: -0.34,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: true,
      kickOffset: jumpY < -4 ? -0.06 : 0.0,
    );
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: const Offset(0.42, 0.63),
      zPos: -0.34,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: true,
      kickOffset: jumpY < -4 ? -0.06 : 0.0,
    );

    // 4. Rounded 3D Floppy Ears
    final earFlap = isJoyful
        ? math.sin(idlePhase * math.pi * 12) * 0.14 + 0.10
        : (isCurious ? 0.08 : math.sin(idlePhase * math.pi * 2) * 0.03);
    _paintEar(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      isLeft: true,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      flap: earFlap,
    );
    _paintEar(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      isLeft: false,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      flap: earFlap,
    );

    // 5. Front pair of legs
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: const Offset(-0.36, 0.67),
      zPos: 0.28,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: false,
      kickOffset: jumpY < -4 ? -0.08 : 0.0,
    );
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: const Offset(0.36, 0.67),
      zPos: 0.28,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: false,
      kickOffset: jumpY < -4 ? -0.08 : 0.0,
    );

    // 6. Plump 3D Ceramic / Metallic Piggy Body
    _paintBody(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
    );

    // 7. Recessed 3D Coin Slot on the pig's crown
    _paintCoinSlot(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
    );

    // 8. 3D Headwear Accessory (flower, ribbon, or mini crown)
    if (customization.headwear != PigHeadwear.none) {
      _paintHeadwear(
        canvas: canvas,
        headwear: customization.headwear,
        origin: bodyOrigin,
        radius: radius,
        yawAngle: effYaw,
        pitchAngle: effPitch,
        earFlap: earFlap,
      );
    }

    // 9. Rosy Blush Cheeks
    _paintCheeks(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isJoyful: isJoyful,
    );

    // 10. Expressive Eyes
    _paintEyes(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isJoyful: isJoyful,
      isCurious: isCurious,
    );

    // 11. Friendly Mouth
    _paintMouth(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isJoyful: isJoyful,
      isCurious: isCurious,
    );

    // 12. Protruding 3D Snout
    _paintSnout(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
    );

    // 13. 3D Eyewear Accessory resting cleanly across the eyes & snout bridge
    if (customization.eyewear != PigEyewear.none) {
      _paintEyewear(
        canvas: canvas,
        eyewear: customization.eyewear,
        origin: bodyOrigin,
        radius: radius,
        yawAngle: effYaw,
        pitchAngle: effPitch,
      );
    }

    canvas.restore();

    // 14. Subtle ambient metallic sheen sparkles for Silver & Gold piggy skins
    if (palette.metallicSparkle != null) {
      _paintMetallicAmbientGlints(
        canvas: canvas,
        origin: bodyOrigin,
        radius: radius,
        sparkleColor: palette.metallicSparkle!,
      );
    }

    // 15. Celebration Hearts, Sparkles & Confetti Burst
    final particleT = celebrateT > 0 ? celebrateT : petT;
    if (particleT > 0 && particleT < 1.0 && particles.isNotEmpty) {
      _paintParticles(
        canvas: canvas,
        origin: baseCenter.translate(0, -radius * 0.55),
        radius: radius,
        t: particleT,
      );
    }
  }

  void _paintCurlyTail({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required bool isJoyful,
  }) {
    final wagSpeed = isJoyful ? 14.0 : 4.0;
    final wagAmp = isJoyful ? 0.18 : 0.06;
    final wag = math.sin(idlePhase * math.pi * wagSpeed) * wagAmp;

    final base = _project(
      x: 0.72,
      y: 0.05,
      z: -0.58,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );
    final tailOrigin = base.offset;
    final s = radius * 0.24 * base.scale;

    canvas.save();
    canvas.translate(tailOrigin.dx, tailOrigin.dy);
    canvas.rotate(wag - yawAngle * 0.35);

    final tailPath = Path()
      ..moveTo(-s * 0.4, s * 0.1)
      ..cubicTo(s * 0.55, -s * 0.65, s * 1.15, s * 0.45, s * 0.48, s * 0.52)
      ..cubicTo(s * 0.05, s * 0.55, s * 0.25, -s * 0.15, s * 0.92, -s * 0.25);

    canvas.drawPath(
      tailPath.shift(const Offset(0, 2.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.42
        ..strokeCap = StrokeCap.round
        ..color = palette.tailShadow,
    );
    canvas.drawPath(
      tailPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.36
        ..strokeCap = StrokeCap.round
        ..color = palette.tailMain,
    );
    canvas.drawPath(
      tailPath.shift(const Offset(-1, -1.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.12
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  void _paintLeg({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required Offset pos,
    required double zPos,
    required double yawAngle,
    required double pitchAngle,
    required bool isBack,
    required double kickOffset,
  }) {
    final p = _project(
      x: pos.dx,
      y: pos.dy + kickOffset,
      z: zPos,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final w = radius * 0.31 * p.scale;
    final h = radius * 0.38 * p.scale;
    final rect = Rect.fromCenter(center: p.offset, width: w, height: h);
    final rRect = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(w * 0.42),
      topRight: Radius.circular(w * 0.42),
      bottomLeft: Radius.circular(w * 0.48),
      bottomRight: Radius.circular(w * 0.48),
    );

    final legPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isBack ? palette.legBackStops : palette.legFrontStops,
      ).createShader(rect);
    canvas.drawRRect(rRect, legPaint);

    final hoofRect = Rect.fromCenter(
      center: Offset(p.offset.dx, p.offset.dy + h * 0.34),
      width: w * 0.78,
      height: h * 0.24,
    );
    canvas.drawOval(
      hoofRect,
      Paint()..color = isBack ? palette.hoofBack : palette.hoofFront,
    );
  }

  void _paintEar({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required bool isLeft,
    required double yawAngle,
    required double pitchAngle,
    required double flap,
  }) {
    final sign = isLeft ? -1.0 : 1.0;
    final anchor = _project(
      x: sign * 0.62,
      y: -0.58,
      z: 0.12,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final earW = radius * 0.50 * anchor.scale;
    final earH = radius * 0.56 * anchor.scale;
    final baseAngle = sign * (0.48 + flap) - yawAngle * 0.18;

    canvas.save();
    canvas.translate(anchor.offset.dx, anchor.offset.dy);
    canvas.rotate(baseAngle);

    final earPath = Path()
      ..moveTo(0, -earH * 0.55)
      ..cubicTo(
        earW * 0.68,
        -earH * 0.52,
        earW * 0.68,
        earH * 0.42,
        0,
        earH * 0.54,
      )
      ..cubicTo(
        -earW * 0.68,
        earH * 0.42,
        -earW * 0.68,
        -earH * 0.52,
        0,
        -earH * 0.55,
      )
      ..close();

    final earRect = earPath.getBounds();
    canvas.drawPath(
      earPath,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(isLeft ? -0.35 : -0.15, -0.45),
          radius: 1.0,
          colors: palette.earOuterStops,
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(earRect),
    );

    canvas.save();
    canvas.scale(0.58, 0.58);
    canvas.translate(0, earH * 0.12);
    canvas.drawPath(
      earPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[palette.earInnerTop, palette.earInnerBottom],
        ).createShader(earRect),
    );
    canvas.restore();

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-earW * 0.16, -earH * 0.24),
        width: earW * 0.28,
        height: earH * 0.16,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.48),
    );

    canvas.restore();
  }

  void _paintBody({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    final w = radius * 2.12;
    final h = radius * 1.84;

    final bodyPath = Path()
      ..moveTo(origin.dx, origin.dy - h * 0.50)
      ..cubicTo(
        origin.dx + w * 0.44,
        origin.dy - h * 0.50,
        origin.dx + w * 0.54,
        origin.dy - h * 0.08,
        origin.dx + w * 0.50,
        origin.dy + h * 0.20,
      )
      ..cubicTo(
        origin.dx + w * 0.46,
        origin.dy + h * 0.46,
        origin.dx + w * 0.22,
        origin.dy + h * 0.52,
        origin.dx,
        origin.dy + h * 0.52,
      )
      ..cubicTo(
        origin.dx - w * 0.22,
        origin.dy + h * 0.52,
        origin.dx - w * 0.46,
        origin.dy + h * 0.46,
        origin.dx - w * 0.50,
        origin.dy + h * 0.20,
      )
      ..cubicTo(
        origin.dx - w * 0.54,
        origin.dy - h * 0.08,
        origin.dx - w * 0.44,
        origin.dy - h * 0.50,
        origin.dx,
        origin.dy - h * 0.50,
      )
      ..close();

    final bodyRect = bodyPath.getBounds();
    final lightAlignX = (-0.34 - yawAngle * 0.45).clamp(-0.75, 0.35);
    final lightAlignY = (-0.42 - pitchAngle * 0.40).clamp(-0.78, 0.20);

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(lightAlignX, lightAlignY),
          radius: 1.08,
          colors: palette.bodyStops,
          stops: const <double>[0.0, 0.34, 0.74, 1.0],
        ).createShader(bodyRect),
    );

    canvas.save();
    canvas.clipPath(bodyPath);

    // Warm/cool floor bounce light along underside
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(origin.dx, origin.dy + h * 0.46),
        width: w * 0.74,
        height: h * 0.20,
      ),
      Paint()
        ..color = palette.bounceLight.withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Extra metallic horizon reflection band for Silver & Gold finishes
    if (customization.skin != PigSkin.pink) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            origin.dx + yawAngle * radius * 0.20,
            origin.dy - h * 0.16,
          ),
          width: w * 0.92,
          height: h * 0.26,
        ),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Colors.white.withValues(alpha: 0.32),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(bodyRect),
      );
    }

    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.09
        ..color = const Color(0x28FFFFFF),
    );

    // Glossy 3D porcelain/metallic specular highlight on upper-left forehead
    final shineX = origin.dx - radius * 0.44 - yawAngle * radius * 0.16;
    final shineY = origin.dy - radius * 0.48 - pitchAngle * radius * 0.14;
    canvas.save();
    canvas.translate(shineX, shineY);
    canvas.rotate(-0.56);
    final shineRect = Rect.fromCenter(
      center: Offset.zero,
      width: radius * 0.44,
      height: radius * 0.20,
    );
    canvas.drawOval(
      shineRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white.withValues(
              alpha: customization.skin == PigSkin.pink ? 0.72 : 0.88,
            ),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(shineRect),
    );
    canvas.drawCircle(
      Offset(radius * 0.27, -radius * 0.02),
      radius * 0.05,
      Paint()..color = Colors.white.withValues(alpha: 0.82),
    );
    canvas.restore();

    canvas.restore();
  }

  void _paintCoinSlot({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    final slotPoint = _project(
      x: 0.0,
      y: -0.78,
      z: 0.04,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final slotW = radius * 0.56 * slotPoint.scale;
    final slotH =
        (radius * (0.115 + (-pitchAngle * 0.09)).clamp(0.075, 0.17)) *
        slotPoint.scale;

    canvas.save();
    canvas.translate(slotPoint.offset.dx, slotPoint.offset.dy);
    canvas.rotate(yawAngle * 0.08);

    if (showSlotGlow && celebrateT < 0.65) {
      final glowStrength = math.sin((celebrateT / 0.65) * math.pi);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: slotW * (1.45 + glowStrength * 0.35),
          height: slotH * (2.6 + glowStrength * 1.4),
        ),
        Paint()
          ..color = slotGlowColor.withValues(alpha: 0.45 * glowStrength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }

    final outerRect = Rect.fromCenter(
      center: const Offset(0, 1.2),
      width: slotW + 7,
      height: slotH + 6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect, Radius.circular(slotH)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[palette.slotLipTop, palette.slotLipBottom],
        ).createShader(outerRect),
    );

    final innerRect = Rect.fromCenter(
      center: Offset.zero,
      width: slotW,
      height: slotH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, Radius.circular(slotH * 0.5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF280817), Color(0xFF591D3A)],
        ).createShader(innerRect),
    );

    canvas.restore();
  }

  void _paintHeadwear({
    required Canvas canvas,
    required PigHeadwear headwear,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double earFlap,
  }) {
    switch (headwear) {
      case PigHeadwear.none:
        return;
      case PigHeadwear.flower:
        final p = _project(
          x: -0.46,
          y: -0.58,
          z: 0.38,
          yawAngle: yawAngle,
          pitchAngle: pitchAngle,
          radius: radius,
          origin: origin,
        );
        final s = radius * 0.24 * p.scale;
        canvas.save();
        canvas.translate(p.offset.dx, p.offset.dy);
        canvas.rotate(-0.26 - earFlap * 0.45);

        // Two tiny mint green leaves tucked behind the blossom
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

        // Soft cast shadow behind petals
        canvas.drawCircle(
          const Offset(0, 2.5),
          s * 0.95,
          Paint()..color = const Color(0x227D244D),
        );

        // 5 plump rounded pastel-white & sakura petals
        for (var i = 0; i < 5; i++) {
          final theta = (i * math.pi * 2 / 5) - math.pi / 2;
          final petalCenter = Offset(
            math.cos(theta) * s * 0.56,
            math.sin(theta) * s * 0.56,
          );
          final petalRect = Rect.fromCircle(
            center: petalCenter,
            radius: s * 0.48,
          );
          canvas.drawCircle(
            petalCenter,
            s * 0.48,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.2, -0.2),
                colors: const <Color>[Color(0xFFFFFFFF), Color(0xFFFFD3E6)],
              ).createShader(petalRect),
          );
        }

        // Warm glossy honey-yellow flower center
        final centerRect = Rect.fromCircle(
          center: Offset.zero,
          radius: s * 0.42,
        );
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

      case PigHeadwear.ribbon:
        final p = _project(
          x: 0.46,
          y: -0.58,
          z: 0.38,
          yawAngle: yawAngle,
          pitchAngle: pitchAngle,
          radius: radius,
          origin: origin,
        );
        final s = radius * 0.25 * p.scale;
        canvas.save();
        canvas.translate(p.offset.dx, p.offset.dy);
        canvas.rotate(0.32 + earFlap * 0.45);

        // Trailing ribbon tails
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

        // Left & right plump glossy bow loops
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

        // Center bow knot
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

      case PigHeadwear.crown:
        // Perched gracefully slightly to the left of the center coin slot
        final p = _project(
          x: -0.36,
          y: -0.74,
          z: 0.30,
          yawAngle: yawAngle,
          pitchAngle: pitchAngle,
          radius: radius,
          origin: origin,
        );
        final s = radius * 0.25 * p.scale;
        canvas.save();
        canvas.translate(p.offset.dx, p.offset.dy);
        canvas.rotate(-0.26 - yawAngle * 0.12);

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

        // Cute pearl balls on crown tips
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

        // Tiny rosy gem in center of crown band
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
  }

  void _paintEyewear({
    required Canvas canvas,
    required PigEyewear eyewear,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    final leftP = _project(
      x: -0.36,
      y: -0.15,
      z: 0.77,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );
    final rightP = _project(
      x: 0.36,
      y: -0.15,
      z: 0.77,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );
    final midOffset = Offset(
      (leftP.offset.dx + rightP.offset.dx) / 2,
      (leftP.offset.dy + rightP.offset.dy) / 2,
    );
    final avgScale = (leftP.scale + rightP.scale) / 2;

    switch (eyewear) {
      case PigEyewear.none:
        return;
      case PigEyewear.cuteGlasses:
        final lensR = radius * 0.22 * avgScale;
        final frameColor = customization.skin == PigSkin.gold
            ? const Color(0xFF6B3C08)
            : const Color(0xFF8C365C);
        final frameStroke = (radius * 0.032).clamp(2.4, 3.8);

        // Delicate curved nose bridge connecting the two circular lenses
        final bridge = Path()
          ..moveTo(leftP.offset.dx + lensR * 0.92, leftP.offset.dy - lensR * 0.06)
          ..quadraticBezierTo(
            midOffset.dx,
            midOffset.dy - lensR * 0.36,
            rightP.offset.dx - lensR * 0.92,
            rightP.offset.dy - lensR * 0.06,
          );
        canvas.drawPath(
          bridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = frameStroke
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );

        // Short cute temple arms toward the sides
        canvas.drawLine(
          leftP.offset.translate(-lensR * 0.96, -lensR * 0.08),
          leftP.offset.translate(-lensR * 1.42, -lensR * 0.18),
          Paint()
            ..strokeWidth = frameStroke * 0.9
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );
        canvas.drawLine(
          rightP.offset.translate(lensR * 0.96, -lensR * 0.08),
          rightP.offset.translate(lensR * 1.42, -lensR * 0.18),
          Paint()
            ..strokeWidth = frameStroke * 0.9
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );

        for (final center in <Offset>[leftP.offset, rightP.offset]) {
          final lensRect = Rect.fromCircle(center: center, radius: lensR);
          // Translucent crystal lens tint
          canvas.drawCircle(
            center,
            lensR,
            Paint()..color = Colors.white.withValues(alpha: 0.24),
          );

          // Glossy diagonal glass reflection clipped inside circular lens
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

          // Cute glossy round frame outline
          canvas.drawCircle(
            center,
            lensR,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = frameStroke
              ..color = frameColor,
          );
          // Subtle inner gold-white shimmer rim
          canvas.drawCircle(
            center,
            lensR - frameStroke * 0.42,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..color = Colors.white.withValues(alpha: 0.55),
          );
        }

      case PigEyewear.sunglasses:
        final lensW = radius * 0.48 * avgScale;
        final lensH = radius * 0.36 * avgScale;
        final frameStroke = (radius * 0.038).clamp(3.0, 4.6);
        final frameColor = customization.skin == PigSkin.gold
            ? const Color(0xFF472504)
            : const Color(0xFF4F1D36);

        // Sleek upper bridge bar
        canvas.drawLine(
          leftP.offset.translate(lensW * 0.42, -lensH * 0.24),
          rightP.offset.translate(-lensW * 0.42, -lensH * 0.24),
          Paint()
            ..strokeWidth = frameStroke * 1.05
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );
        // Side temples
        canvas.drawLine(
          leftP.offset.translate(-lensW * 0.46, -lensH * 0.22),
          leftP.offset.translate(-lensW * 0.74, -lensH * 0.30),
          Paint()
            ..strokeWidth = frameStroke
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );
        canvas.drawLine(
          rightP.offset.translate(lensW * 0.46, -lensH * 0.22),
          rightP.offset.translate(lensW * 0.74, -lensH * 0.30),
          Paint()
            ..strokeWidth = frameStroke
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );

        for (final center in <Offset>[leftP.offset, rightP.offset]) {
          final rect = Rect.fromCenter(
            center: center,
            width: lensW,
            height: lensH,
          );
          final rRect = RRect.fromRectAndCorners(
            rect,
            topLeft: Radius.circular(lensH * 0.34),
            topRight: Radius.circular(lensH * 0.34),
            bottomLeft: Radius.circular(lensH * 0.56),
            bottomRight: Radius.circular(lensH * 0.56),
          );

          // Soft drop shadow beneath dark sunglasses
          canvas.drawRRect(
            rRect.shift(const Offset(0, 2.5)),
            Paint()..color = const Color(0x28361023),
          );

          // Glossy dark berry-charcoal polarized gradient lens
          canvas.drawRRect(
            rRect,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFF4B253A), Color(0xFF1F0C17)],
              ).createShader(rect),
          );

          // Crisp twin diagonal glossy sun glints inside each lens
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

          // Bold rounded glossy frame border
          canvas.drawRRect(
            rRect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = frameStroke
              ..color = frameColor,
          );
        }
    }
  }

  void _paintCheeks({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required bool isJoyful,
  }) {
    final blushAlpha = isJoyful ? 0.56 : 0.34;
    final blushScale = isJoyful ? 1.15 : 1.0;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.52,
        y: 0.16,
        z: 0.58,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );
      final cheekRect = Rect.fromCenter(
        center: p.offset,
        width: radius * 0.32 * p.scale * blushScale,
        height: radius * 0.20 * p.scale * blushScale,
      );
      canvas.drawOval(
        cheekRect,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              palette.blushColor.withValues(alpha: blushAlpha),
              palette.blushColor.withValues(alpha: 0.0),
            ],
          ).createShader(cheekRect),
      );
    }
  }

  void _paintEyes({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required bool isJoyful,
    required bool isCurious,
  }) {
    final isBlinking =
        !isJoyful && !isCurious && idlePhase > 0.90 && idlePhase < 0.945;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.35,
        y: -0.14,
        z: 0.66,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );

      final eyeR = radius * (isCurious ? 0.118 : 0.106) * p.scale;

      if (isJoyful) {
        final happyArc = Path()
          ..moveTo(p.offset.dx - eyeR * 1.15, p.offset.dy + eyeR * 0.32)
          ..quadraticBezierTo(
            p.offset.dx,
            p.offset.dy - eyeR * 1.08,
            p.offset.dx + eyeR * 1.15,
            p.offset.dy + eyeR * 0.32,
          );
        canvas.drawPath(
          happyArc,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (radius * 0.056).clamp(3.6, 6.2)
            ..strokeCap = StrokeCap.round
            ..color = palette.featureInk,
        );
        canvas.drawCircle(
          p.offset.translate(sign * eyeR * 1.42, -eyeR * 0.42),
          eyeR * 0.24,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      } else if (isBlinking) {
        final blinkPath = Path()
          ..moveTo(p.offset.dx - eyeR * 0.95, p.offset.dy)
          ..quadraticBezierTo(
            p.offset.dx,
            p.offset.dy + eyeR * 0.38,
            p.offset.dx + eyeR * 0.95,
            p.offset.dy,
          );
        canvas.drawPath(
          blinkPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (radius * 0.044).clamp(3.0, 5.0)
            ..strokeCap = StrokeCap.round
            ..color = palette.featureInk,
        );
      } else {
        final gazeShift = Offset(
          yawAngle * eyeR * 0.45,
          isCurious ? -eyeR * 0.22 : pitchAngle * eyeR * 0.35,
        );
        final eyeCenter = p.offset + gazeShift;

        canvas.drawCircle(
          eyeCenter.translate(0, 1.5),
          eyeR * 1.05,
          Paint()..color = const Color(0x284A1E33),
        );

        canvas.drawCircle(
          eyeCenter,
          eyeR,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.25, -0.30),
              radius: 1.0,
              colors: <Color>[
                Color.lerp(palette.featureInk, Colors.white, 0.22)!,
                Color.lerp(palette.featureInk, Colors.black, 0.35)!,
              ],
            ).createShader(Rect.fromCircle(center: eyeCenter, radius: eyeR)),
        );

        canvas.drawCircle(
          eyeCenter.translate(-eyeR * 0.32, -eyeR * 0.34),
          eyeR * (isCurious ? 0.36 : 0.30),
          Paint()..color = Colors.white.withValues(alpha: 0.95),
        );
        canvas.drawCircle(
          eyeCenter.translate(eyeR * 0.28, eyeR * 0.30),
          eyeR * 0.14,
          Paint()..color = Colors.white.withValues(alpha: 0.72),
        );
      }
    }
  }

  void _paintSnout({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    final p = _project(
      x: 0.0,
      y: 0.07,
      z: 0.80,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final snoutW = radius * 0.72 * p.scale;
    final snoutH = radius * 0.48 * p.scale;

    final castShadowRect = Rect.fromCenter(
      center: p.offset.translate(-yawAngle * 6, snoutH * 0.22),
      width: snoutW * 1.02,
      height: snoutH * 0.92,
    );
    canvas.drawOval(
      castShadowRect,
      Paint()
        ..color = palette.snoutShadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    final snoutRect = Rect.fromCenter(
      center: p.offset,
      width: snoutW,
      height: snoutH,
    );
    canvas.drawOval(
      snoutRect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment((-0.28 - yawAngle * 0.3).clamp(-0.6, 0.3), -0.42),
          radius: 1.05,
          colors: palette.snoutStops,
          stops: const <double>[0.0, 0.38, 0.80, 1.0],
        ).createShader(snoutRect),
    );

    canvas.drawOval(
      snoutRect.deflate(1.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.45),
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: p.offset.translate(-snoutW * 0.14, -snoutH * 0.27),
        width: snoutW * 0.32,
        height: snoutH * 0.14,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.62),
    );

    final nostrilW = snoutW * 0.14;
    final nostrilH = snoutH * 0.36;
    for (final sign in const <double>[-1.0, 1.0]) {
      final nCenter = p.offset.translate(sign * snoutW * 0.18, snoutH * 0.02);
      canvas.drawOval(
        Rect.fromCenter(
          center: nCenter.translate(0, 1.4),
          width: nostrilW * 1.04,
          height: nostrilH * 1.04,
        ),
        Paint()..color = palette.nostrilHighlight.withValues(alpha: 0.65),
      );
      canvas.drawOval(
        Rect.fromCenter(center: nCenter, width: nostrilW, height: nostrilH),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[palette.nostrilTop, palette.nostrilBottom],
          ).createShader(
            Rect.fromCenter(center: nCenter, width: nostrilW, height: nostrilH),
          ),
      );
    }
  }

  void _paintMouth({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required bool isJoyful,
    required bool isCurious,
  }) {
    final p = _project(
      x: 0.0,
      y: 0.36,
      z: 0.72,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final w = radius * 0.24 * p.scale;
    final h = radius * 0.14 * p.scale;

    if (isJoyful) {
      final smilePath = Path()
        ..moveTo(p.offset.dx - w * 0.95, p.offset.dy - h * 0.15)
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + h * 1.45,
          p.offset.dx + w * 0.95,
          p.offset.dy - h * 0.15,
        )
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + h * 0.10,
          p.offset.dx - w * 0.95,
          p.offset.dy - h * 0.15,
        )
        ..close();

      canvas.drawPath(smilePath, Paint()..color = palette.featureInk);

      canvas.save();
      canvas.clipPath(smilePath);
      canvas.drawOval(
        Rect.fromCenter(
          center: p.offset.translate(0, h * 0.62),
          width: w * 0.95,
          height: h * 0.72,
        ),
        Paint()..color = const Color(0xFFFF7AA8),
      );
      canvas.restore();

      canvas.drawPath(
        smilePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.024).clamp(1.8, 2.8)
          ..strokeJoin = StrokeJoin.round
          ..color = palette.featureInk,
      );
    } else if (isCurious) {
      canvas.drawOval(
        Rect.fromCenter(
          center: p.offset.translate(0, h * 0.15),
          width: w * 0.44,
          height: h * 0.66,
        ),
        Paint()..color = palette.featureInk,
      );
    } else {
      final smile = Path()
        ..moveTo(p.offset.dx - w * 0.56, p.offset.dy)
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + h * 0.64,
          p.offset.dx + w * 0.56,
          p.offset.dy,
        );
      canvas.drawPath(
        smile,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.032).clamp(2.2, 3.6)
          ..strokeCap = StrokeCap.round
          ..color = palette.featureInk,
      );
    }
  }

  void _paintMetallicAmbientGlints({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required Color sparkleColor,
  }) {
    const offsets = <Offset>[
      Offset(-0.92, -0.52),
      Offset(0.95, -0.34),
      Offset(0.76, 0.52),
    ];
    for (var i = 0; i < offsets.length; i++) {
      final pulse =
          (math.sin((idlePhase * math.pi * 2) + i * 2.1) + 1.0) / 2.0;
      final size = (5.0 + pulse * 6.5);
      final pos = origin.translate(
        offsets[i].dx * radius,
        offsets[i].dy * radius,
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      _drawSparkle(
        canvas,
        size,
        Paint()..color = sparkleColor.withValues(alpha: 0.30 + pulse * 0.65),
      );
      canvas.restore();
    }
  }

  void _paintParticles({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double t,
  }) {
    final eased = Curves.easeOutCubic.transform(t);
    final opacity = (t < 0.15 ? (t / 0.15) : (1.0 - (t - 0.15) / 0.85)).clamp(
      0.0,
      1.0,
    );

    for (final p in particles) {
      final dist = radius * 1.45 * p.speed * eased;
      final dx = math.cos(p.angle) * dist;
      final dy = math.sin(p.angle) * dist + t * t * radius * 0.42;
      final center = origin.translate(dx, dy);
      final s = p.size * (0.65 + (1.0 - t) * 0.55);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(p.spin * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);

      switch (p.kind) {
        case _ParticleKind.heart:
          _drawHeart(canvas, s, paint);
        case _ParticleKind.sparkle:
          _drawSparkle(canvas, s, paint);
        case _ParticleKind.dot:
          canvas.drawCircle(Offset.zero, s * 0.42, paint);
      }
      canvas.restore();
    }
  }

  void _drawHeart(Canvas canvas, double s, Paint paint) {
    final h = s * 0.55;
    final path = Path()
      ..moveTo(0, h * 0.82)
      ..cubicTo(-h * 1.25, h * 0.05, -h * 1.05, -h * 1.05, 0, -h * 0.32)
      ..cubicTo(h * 1.05, -h * 1.05, h * 1.25, h * 0.05, 0, h * 0.82)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawSparkle(Canvas canvas, double s, Paint paint) {
    final r = s * 0.62;
    final inner = r * 0.28;
    final path = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(inner * 0.4, -inner * 0.4, r, 0)
      ..quadraticBezierTo(inner * 0.4, inner * 0.4, 0, r)
      ..quadraticBezierTo(-inner * 0.4, inner * 0.4, -r, 0)
      ..quadraticBezierTo(-inner * 0.4, -inner * 0.4, 0, -r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PiggyBank3DPainter oldDelegate) => true;
}
