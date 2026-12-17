import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/pig_mood.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import 'hand_drawn_fx.dart';

/// Interactive 3D-shaded sculpted piggy bank centerpiece with unlockable
/// skins (pink, silver, gold), 3D-projected accessories, cartoon surreal
/// deposit emotions (฿500 3D heart eyes, ≥฿1,000 bulging 3D "$" eyes & puff),
/// and long-press rubber stretch physics with elastic snap-back.
class PiggyBank3D extends StatefulWidget {
  const PiggyBank3D({
    super.key,
    required this.size,
    required this.mood,
    required this.targetYaw,
    required this.targetPitch,
    required this.celebrationVersion,
    required this.petVersion,
    this.slotAnchorKey,
    required this.onTapPig,
    this.onStretchReleased,
    this.customization = const PigCustomization(),
    this.lastDepositedItem,
    this.cheerMessage,
    this.fullnessRatio = 0.0,
    this.enableDragRotate = true,
    this.enableStretch = true,
  });

  final double size;
  final PigMood mood;
  final double targetYaw;
  final double targetPitch;
  final int celebrationVersion;
  final int petVersion;
  final GlobalKey? slotAnchorKey;
  final VoidCallback onTapPig;
  final ValueChanged<double>? onStretchReleased;
  final PigCustomization customization;
  final MoneyItem? lastDepositedItem;
  final String? cheerMessage;
  final double fullnessRatio;
  final bool enableDragRotate;
  final bool enableStretch;

  @override
  State<PiggyBank3D> createState() => _PiggyBank3DState();
}

class _PiggyBank3DState extends State<PiggyBank3D>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _celebrateController;
  late final AnimationController _petController;

  Duration? _lastElapsed;

  // Smooth 3D orientation state
  double _currentYaw = 0.0;
  double _currentPitch = 0.0;
  double _dragYaw = 0.0;
  double _dragPitch = 0.0;
  bool _isDragging = false;
  bool _isHovered = false;

  // Long-press rubber stretch & 2D elastic damped spring-damper state
  bool _isStretching = false;
  Offset _stretchTarget = Offset.zero;
  Offset _stretchOffset = Offset.zero; // Normalized in piggy-radius units
  Offset _stretchVelocity = Offset.zero;
  double _grabSquish = 0.0; // Brief squishy anticipation pulse on hold lock
  double _peakStretchRatio = 0.0;
  bool _crossedHighTensionHaptic = false;
  double _stretchFaceBlend = 0.0;
  double _stretchBurstT = 1.0; // 0..1 pop rings on snap-back release

  // Smooth cartoon emotion transition blends & elastic pop clocks
  double _heartBlend = 0.0;
  double _heartPopT = 0.0;
  double _heartBeatClock = 0.0;

  double _fireBlend = 0.0;
  double _firePopT = 0.0;
  double _fireClock = 0.0;

  double _shockBlend = 0.0;
  double _shockPopT = 0.0;
  double _shockClock = 0.0;

  double _sadBlend = 0.0;
  double _cryingBlend = 0.0;
  double _cryClock = 0.0;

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
      ..addListener(_stepPhysics)
      ..repeat();

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );

    _petController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    if (widget.mood == PigMood.heartEyes) {
      _heartBlend = 1.0;
      _heartPopT = 0.0;
    } else if (widget.mood == PigMood.fireBlaze) {
      _fireBlend = 1.0;
      _firePopT = 0.0;
    } else if (widget.mood == PigMood.shockedRich) {
      _shockBlend = 1.0;
      _shockPopT = 0.0;
    } else if (widget.mood == PigMood.sad) {
      _sadBlend = 1.0;
    } else if (widget.mood == PigMood.crying) {
      _cryingBlend = 1.0;
    }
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
    if (widget.mood == PigMood.heartEyes &&
        (oldWidget.mood != PigMood.heartEyes ||
            widget.celebrationVersion != oldWidget.celebrationVersion)) {
      _heartPopT = 0.0;
      _heartBeatClock = 0.0;
    }
    if (widget.mood == PigMood.fireBlaze &&
        (oldWidget.mood != PigMood.fireBlaze ||
            widget.celebrationVersion != oldWidget.celebrationVersion)) {
      _firePopT = 0.0;
      _fireClock = 0.0;
    }
    if (widget.mood == PigMood.shockedRich &&
        (oldWidget.mood != PigMood.shockedRich ||
            widget.celebrationVersion != oldWidget.celebrationVersion)) {
      _shockPopT = 0.0;
      _shockClock = 0.0;
    }
    if ((widget.mood == PigMood.sad && oldWidget.mood != PigMood.sad) ||
        (widget.mood == PigMood.crying && oldWidget.mood != PigMood.crying)) {
      _cryClock = 0.0;
    }
  }

  static double _tanh(double x) {
    if (x > 20.0) return 1.0;
    if (x < -20.0) return -1.0;
    final e2x = math.exp(2.0 * x);
    return (e2x - 1.0) / (e2x + 1.0);
  }

  void _stepPhysics() {
    final elapsed = _idleController.lastElapsedDuration;
    double dt = 1.0 / 60.0;
    if (elapsed != null && _lastElapsed != null) {
      final deltaUs = (elapsed - _lastElapsed!).inMicroseconds;
      if (deltaUs > 0) {
        dt = (deltaUs / 1000000.0).clamp(0.004, 0.033);
      }
    }
    _lastElapsed = elapsed;

    // 1. Smooth 3D orientation (also glances gently toward pull vector while stretched)
    final stretchLookYaw = (_stretchOffset.dx * 0.28).clamp(-0.36, 0.36);
    final stretchLookPitch = (-_stretchOffset.dy * 0.22).clamp(-0.24, 0.24);
    final desiredYaw = _isStretching
        ? stretchLookYaw
        : (_isDragging
              ? _dragYaw
              : (widget.targetYaw + _dragYaw + stretchLookYaw * 0.45).clamp(
                  -0.55,
                  0.55,
                ));
    final desiredPitch = _isStretching
        ? stretchLookPitch
        : (_isDragging
              ? _dragPitch
              : (widget.targetPitch + _dragPitch + stretchLookPitch * 0.45)
                  .clamp(-0.36, 0.36));

    if (!_isDragging) {
      final dragDecay = math.exp(-7.6 * dt);
      _dragYaw *= dragDecay;
      _dragPitch *= dragDecay;
      if (_dragYaw.abs() < 0.001) _dragYaw = 0;
      if (_dragPitch.abs() < 0.001) _dragPitch = 0;
    }

    final orientAlpha = 1.0 - math.exp(-9.0 * dt);
    _currentYaw += (desiredYaw - _currentYaw) * orientAlpha;
    _currentPitch += (desiredPitch - _currentPitch) * orientAlpha;

    // 2. 2D Elastic Rubber Spring-Damper (Symplectic Euler, unconditionally stable)
    if (_isStretching) {
      // Stiff, near-critically damped spring so rubber tracks finger with tactile weight
      const holdStiffness = 380.0;
      const holdDamping = 34.0;
      final ax =
          holdStiffness * (_stretchTarget.dx - _stretchOffset.dx) -
          holdDamping * _stretchVelocity.dx;
      final ay =
          holdStiffness * (_stretchTarget.dy - _stretchOffset.dy) -
          holdDamping * _stretchVelocity.dy;
      _stretchVelocity = Offset(
        _stretchVelocity.dx + ax * dt,
        _stretchVelocity.dy + ay * dt,
      );
      _stretchOffset = Offset(
        _stretchOffset.dx + _stretchVelocity.dx * dt,
        _stretchOffset.dy + _stretchVelocity.dy * dt,
      );
    } else if (_stretchOffset.distanceSquared > 0.000004 ||
        _stretchVelocity.distanceSquared > 0.0002) {
      // Juicy underdamped rubber twang (ζ ≈ 0.26 -> 3–4 lively elastic rebounds!)
      const snapStiffness = 295.0;
      const snapDamping = 9.0;
      final ax =
          -snapStiffness * _stretchOffset.dx - snapDamping * _stretchVelocity.dx;
      final ay =
          -snapStiffness * _stretchOffset.dy - snapDamping * _stretchVelocity.dy;
      _stretchVelocity = Offset(
        _stretchVelocity.dx + ax * dt,
        _stretchVelocity.dy + ay * dt,
      );
      _stretchOffset = Offset(
        _stretchOffset.dx + _stretchVelocity.dx * dt,
        _stretchOffset.dy + _stretchVelocity.dy * dt,
      );
    } else {
      _stretchOffset = Offset.zero;
      _stretchVelocity = Offset.zero;
    }

    if (_grabSquish > 0.001) {
      _grabSquish *= math.exp(-7.5 * dt);
      if (_grabSquish < 0.002) _grabSquish = 0.0;
    }
    if (_stretchBurstT < 1.0) {
      _stretchBurstT = (_stretchBurstT + dt * 1.65).clamp(0.0, 1.0);
    }

    // Smooth stretch facial expression blend
    final stretchMag = _stretchOffset.distance;
    final wantStretchFace = _isStretching || stretchMag > 0.14;
    final stretchFaceTarget = wantStretchFace ? 1.0 : 0.0;
    final stretchFaceAlpha = 1.0 - math.exp(-(wantStretchFace ? 12.0 : 6.5) * dt);
    _stretchFaceBlend += (stretchFaceTarget - _stretchFaceBlend) * stretchFaceAlpha;
    if (_stretchFaceBlend < 0.005) _stretchFaceBlend = 0.0;

    // 3. Smooth ฿100 Heart-Eyes transition & heartbeat clock
    final isHeartMood = widget.mood == PigMood.heartEyes;
    final heartTarget = isHeartMood ? 1.0 : 0.0;
    final heartRate = isHeartMood ? 11.0 : 5.5;
    _heartBlend += (heartTarget - _heartBlend) * (1.0 - math.exp(-heartRate * dt));
    if (_heartBlend < 0.005 && !isHeartMood) {
      _heartBlend = 0.0;
    }
    if (_heartBlend > 0.0) {
      _heartPopT = (_heartPopT + dt * 1.45).clamp(0.0, 1.0);
      _heartBeatClock += dt;
    }

    // 4. Smooth ฿500 Blazing Hand-Drawn Fire transition & stepped animation clock
    final isFireMood = widget.mood == PigMood.fireBlaze;
    final fireTarget = isFireMood ? 1.0 : 0.0;
    final fireRate = isFireMood ? 14.0 : 5.0;
    _fireBlend += (fireTarget - _fireBlend) * (1.0 - math.exp(-fireRate * dt));
    if (_fireBlend < 0.005 && !isFireMood) {
      _fireBlend = 0.0;
    }
    if (_fireBlend > 0.0) {
      _firePopT = (_firePopT + dt * 1.40).clamp(0.0, 1.0);
      _fireClock += dt;
    }

    // 5. Smooth ≥฿1,000 Shocked-Rich "$" Eyes + Rainbow Aura transition & clock
    final isShockMood = widget.mood == PigMood.shockedRich;
    final shockTarget = isShockMood ? 1.0 : 0.0;
    final shockRate = isShockMood ? 16.0 : 4.5;
    _shockBlend += (shockTarget - _shockBlend) * (1.0 - math.exp(-shockRate * dt));
    if (_shockBlend < 0.005 && !isShockMood) {
      _shockBlend = 0.0;
    }
    if (_shockBlend > 0.0) {
      _shockPopT = (_shockPopT + dt * 1.25).clamp(0.0, 1.0);
      _shockClock += dt;
    }

    // 6. Smooth withdrawal Sad (<= ฿500) & Crying (> ฿500) expression blends & tear clock
    final isSadMood = widget.mood == PigMood.sad;
    final sadTarget = isSadMood ? 1.0 : 0.0;
    _sadBlend += (sadTarget - _sadBlend) *
        (1.0 - math.exp(-(isSadMood ? 9.5 : 5.5) * dt));
    if (_sadBlend < 0.005 && !isSadMood) {
      _sadBlend = 0.0;
    }

    final isCryingMood = widget.mood == PigMood.crying;
    final cryingTarget = isCryingMood ? 1.0 : 0.0;
    _cryingBlend += (cryingTarget - _cryingBlend) *
        (1.0 - math.exp(-(isCryingMood ? 12.0 : 5.0) * dt));
    if (_cryingBlend < 0.005 && !isCryingMood) {
      _cryingBlend = 0.0;
    }
    if (_sadBlend > 0.0 || _cryingBlend > 0.0) {
      _cryClock += dt;
    }
  }

  void _handleStretchStart(LongPressStartDetails details) {
    HapticFeedback.mediumImpact();
    setState(() {
      _isDragging = false;
      _isStretching = true;
    });
    _grabSquish = 1.0;
    _stretchTarget = Offset.zero;
    _peakStretchRatio = 0.0;
    _crossedHighTensionHaptic = false;
  }

  void _handleStretchUpdate(LongPressMoveUpdateDetails details) {
    if (!_isStretching) {
      return;
    }
    final pigRadius = math.max(widget.size * 0.34, 48.0);
    final raw = details.offsetFromOrigin;
    final rawDist = raw.distance;
    const maxNormalizedPull = 1.28;
    final normDist = rawDist > 0
        ? maxNormalizedPull * _tanh(rawDist / (pigRadius * 1.05))
        : 0.0;
    _stretchTarget = rawDist > 0
        ? Offset(raw.dx / rawDist * normDist, raw.dy / rawDist * normDist)
        : Offset.zero;

    final ratio = (normDist / maxNormalizedPull).clamp(0.0, 1.0);
    if (ratio > _peakStretchRatio) {
      _peakStretchRatio = ratio;
    }
    if (ratio > 0.68 && !_crossedHighTensionHaptic) {
      _crossedHighTensionHaptic = true;
      HapticFeedback.selectionClick();
    } else if (ratio < 0.45) {
      _crossedHighTensionHaptic = false;
    }
  }

  void _handleStretchEnd(LongPressEndDetails details) {
    final pigRadius = math.max(widget.size * 0.34, 48.0);
    final releaseVel = details.velocity.pixelsPerSecond;
    final vxAdd = (releaseVel.dx / pigRadius).clamp(-5.0, 5.0) * 0.25;
    final vyAdd = (releaseVel.dy / pigRadius).clamp(-5.0, 5.0) * 0.25;
    _finishStretch(extraVelocity: Offset(vxAdd, vyAdd));
  }

  void _handleStretchCancel() {
    if (_isStretching) {
      _finishStretch(extraVelocity: Offset.zero);
    }
  }

  void _finishStretch({required Offset extraVelocity}) {
    final peak = _peakStretchRatio;
    // Inject strong snap-back recoil impulse so release always feels elastic and bouncy
    _stretchVelocity = Offset(
      _stretchVelocity.dx + extraVelocity.dx - _stretchOffset.dx * 4.2,
      _stretchVelocity.dy + extraVelocity.dy - _stretchOffset.dy * 4.2,
    );
    _stretchTarget = Offset.zero;

    if (peak > 0.45) {
      HapticFeedback.heavyImpact();
      _stretchBurstT = 0.0;
    } else if (peak > 0.14) {
      HapticFeedback.lightImpact();
      _stretchBurstT = 0.0;
    }

    setState(() {
      _isStretching = false;
    });

    widget.onStretchReleased?.call(peak);
  }

  void _triggerCelebration(MoneyItem? item) {
    final value = item?.value ?? 0;
    final isGreen = item != null && (item.isBanknote || item.isCashCheck);
    _lastPopAmount = value;
    _lastPopIsGreenMoney = isGreen;

    if (value >= 1000) {
      _spawnParticles(
        count: 34,
        includeGreen: true,
        includeGold: true,
        heartBias: 0.10,
        includeDollars: true,
      );
    } else if (value >= 500) {
      _spawnParticles(
        count: 30,
        includeGreen: false,
        includeGold: true,
        heartBias: 0.0,
        fireColors: true,
      );
    } else if (value >= 100) {
      _spawnParticles(
        count: 28,
        includeGreen: false,
        includeGold: true,
        heartBias: 0.72,
      );
    } else {
      _spawnParticles(
        count: isGreen ? 22 : 14,
        includeGreen: isGreen,
        includeGold: true,
      );
    }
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
    double heartBias = 0.44,
    bool includeDollars = false,
    bool fireColors = false,
  }) {
    _particles.clear();
    for (var i = 0; i < count; i++) {
      final spreadAngle =
          -math.pi / 2 + (_random.nextDouble() - 0.5) * math.pi * 1.25;
      final speed = 0.58 + _random.nextDouble() * 0.72;
      final roll = _random.nextDouble();
      final _ParticleKind kind;
      final Color color;
      if (fireColors) {
        kind = roll < 0.52 ? _ParticleKind.sparkle : _ParticleKind.dot;
        color = switch (i % 3) {
          0 => const Color(0xFFFF4538),
          1 => const Color(0xFFFF9B1C),
          _ => const Color(0xFFFFEB70),
        };
      } else if (includeDollars && roll < 0.42) {
        kind = _ParticleKind.dollar;
        color = i.isEven
            ? PocketPigColors.moneyGreen
            : PocketPigColors.coinYellow;
      } else if (roll < heartBias) {
        kind = _ParticleKind.heart;
        color = i.isEven
            ? PocketPigColors.pinkPrimary
            : const Color(0xFFFF4586);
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
          size: 7.0 + _random.nextDouble() * 8.5,
          spin: (_random.nextDouble() - 0.5) * 4.2,
          kind: kind,
          color: color,
        ),
      );
    }
  }

  @override
  void dispose() {
    _idleController
      ..removeListener(_stepPhysics)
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
      PigSkin.milk => const Color(0xFFE6ECF2),
      PigSkin.peach => const Color(0xFFFFCFC4),
      PigSkin.apricot => const Color(0xFFFFDFB5),
      PigSkin.lemon => const Color(0xFFFDF5B0),
      PigSkin.mint => const Color(0xFFBFFAE0),
      PigSkin.aqua => const Color(0xFFB8EAF0),
      PigSkin.lavender => const Color(0xFFF0C6FC),
      PigSkin.wisteria => const Color(0xFFD9CBEA),
      PigSkin.silver => const Color(0xFFD5E1F0),
      PigSkin.gold => const Color(0xFFFFE08A),
    };

    return Semantics(
      button: true,
      label:
          'กระปุกหมู 3D แตะเพื่อให้หมูดีใจ ลากเพื่อหมุนดู หรือกดค้างแล้วดึงเพื่อยืดตัวน้องหมู',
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

            // Interactive 3D piggy canvas (tap to pet, drag to rotate, long-press & pull to rubber-stretch)
            MouseRegion(
              cursor: (_isDragging || _isStretching)
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.click,
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: RawGestureDetector(
                behavior: HitTestBehavior.translucent,
                gestures: <Type, GestureRecognizerFactory>{
                  TapGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new,
                    (TapGestureRecognizer instance) {
                      instance.onTap = () {
                        HapticFeedback.selectionClick();
                        widget.onTapPig();
                      };
                    },
                  ),
                  if (widget.enableStretch)
                    LongPressGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          LongPressGestureRecognizer
                        >(
                      () => LongPressGestureRecognizer(
                        duration: const Duration(milliseconds: 300),
                      ),
                      (LongPressGestureRecognizer instance) {
                        instance
                          ..onLongPressStart = _handleStretchStart
                          ..onLongPressMoveUpdate = _handleStretchUpdate
                          ..onLongPressEnd = _handleStretchEnd
                          ..onLongPressCancel = _handleStretchCancel;
                      },
                    ),
                  if (widget.enableDragRotate)
                    PanGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
                      PanGestureRecognizer.new,
                      (PanGestureRecognizer instance) {
                        instance.onStart = (_) => setState(() => _isDragging = true);
                        instance.onUpdate = (DragUpdateDetails details) {
                          _dragYaw = (_dragYaw + details.delta.dx * 0.0085)
                              .clamp(-0.55, 0.55);
                          _dragPitch = (_dragPitch - details.delta.dy * 0.0065)
                              .clamp(-0.34, 0.34);
                        };
                        instance.onEnd = (_) => setState(() => _isDragging = false);
                        instance.onCancel = () => setState(() => _isDragging = false);
                      },
                    ),
                },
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
                        heartBlend: _heartBlend,
                        heartPopT: _heartPopT,
                        heartBeatClock: _heartBeatClock,
                        fireBlend: _fireBlend,
                        firePopT: _firePopT,
                        fireClock: _fireClock,
                        shockBlend: _shockBlend,
                        shockPopT: _shockPopT,
                        shockClock: _shockClock,
                        sadBlend: _sadBlend,
                        cryingBlend: _cryingBlend,
                        cryClock: _cryClock,
                        isStretching: _isStretching,
                        stretchOffset: _stretchOffset,
                        grabSquish: _grabSquish,
                        stretchFaceBlend: _stretchFaceBlend,
                        stretchBurstT: _stretchBurstT,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Exact invisible target anchor positioned at the top coin slot.
            if (widget.slotAnchorKey != null)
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
      PigSkin.milk => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFF6F7F9),
          Color(0xFFE3E7EE),
          Color(0xFFC2CAD6),
        ],
        bounceLight: Color(0xFFFFFFFF),
        snoutStops: <Color>[
          Color(0xFFFFE5EE),
          Color(0xFFFFC1D6),
          Color(0xFFF096B5),
          Color(0xFFD67598),
        ],
        snoutShadow: Color(0x28A1ACB9),
        nostrilTop: Color(0xFF563445),
        nostrilBottom: Color(0xFF8C5A72),
        nostrilHighlight: Color(0xFFFFE5EF),
        earOuterStops: <Color>[
          Color(0xFFFFFFFF),
          Color(0xFFEDF0F5),
          Color(0xFFC8D0DC),
        ],
        earInnerTop: Color(0xFFED9BB7),
        earInnerBottom: Color(0xFFFFD3E2),
        legFrontStops: <Color>[
          Color(0xFFFAFBFD),
          Color(0xFFE2E6EE),
          Color(0xFFC0C8D4),
        ],
        legBackStops: <Color>[Color(0xFFD7DCE6), Color(0xFFB3BCC9)],
        hoofFront: Color(0xFFED9FB9),
        hoofBack: Color(0xFFD1819D),
        tailMain: Color(0xFFE8ECF2),
        tailShadow: Color(0xFFBDC5D1),
        slotLipTop: Color(0xFFB5BECB),
        slotLipBottom: Color(0xFFFFFFFF),
        floorShadowCore: Color(0x308B95A6),
        floorShadowEdge: Color(0x12A7B2C2),
        blushColor: Color(0xFFFF8CB5),
        featureInk: Color(0xFF3E2938),
        metallicSparkle: null,
      ),
      PigSkin.peach => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFECE6),
          Color(0xFFFFC1B3),
          Color(0xFFF59381),
          Color(0xFFD66856),
        ],
        bounceLight: Color(0xFFFFE4DC),
        snoutStops: <Color>[
          Color(0xFFFFDFD6),
          Color(0xFFFFAA98),
          Color(0xFFE87B69),
          Color(0xFFC45746),
        ],
        snoutShadow: Color(0x30B84B3B),
        nostrilTop: Color(0xFF5A211B),
        nostrilBottom: Color(0xFF8F3C32),
        nostrilHighlight: Color(0xFFFFCFC4),
        earOuterStops: <Color>[
          Color(0xFFFFE5DD),
          Color(0xFFFFB2A2),
          Color(0xFFDE715F),
        ],
        earInnerTop: Color(0xFFD96553),
        earInnerBottom: Color(0xFFFFAD9D),
        legFrontStops: <Color>[
          Color(0xFFFFC4B6),
          Color(0xFFF08B7A),
          Color(0xFFCE6352),
        ],
        legBackStops: <Color>[Color(0xFFE68373), Color(0xFFBF5747)],
        hoofFront: Color(0xFFD96D5B),
        hoofBack: Color(0xFFB55040),
        tailMain: Color(0xFFF79D8B),
        tailShadow: Color(0xFFD26A58),
        slotLipTop: Color(0xFFCC6150),
        slotLipBottom: Color(0xFFFFE5DD),
        floorShadowCore: Color(0x36BA5242),
        floorShadowEdge: Color(0x14DF7D6C),
        blushColor: Color(0xFFFF6D78),
        featureInk: Color(0xFF4D1F1B),
        metallicSparkle: null,
      ),
      PigSkin.apricot => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFF3E0),
          Color(0xFFFFD5A1),
          Color(0xFFF5B266),
          Color(0xFFD48436),
        ],
        bounceLight: Color(0xFFFFEDD6),
        snoutStops: <Color>[
          Color(0xFFFFE9C9),
          Color(0xFFFFC27E),
          Color(0xFFE59A4B),
          Color(0xFFC07326),
        ],
        snoutShadow: Color(0x30B36B20),
        nostrilTop: Color(0xFF59310E),
        nostrilBottom: Color(0xFF8F5420),
        nostrilHighlight: Color(0xFFFFDFB5),
        earOuterStops: <Color>[
          Color(0xFFFFEED6),
          Color(0xFFFFC98B),
          Color(0xFFDB8D3F),
        ],
        earInnerTop: Color(0xFFD47E30),
        earInnerBottom: Color(0xFFFFC07A),
        legFrontStops: <Color>[
          Color(0xFFFFD7A6),
          Color(0xFFF0AA5E),
          Color(0xFFCC7F32),
        ],
        legBackStops: <Color>[Color(0xFFE69F55), Color(0xFFBD7228)],
        hoofFront: Color(0xFFD6883B),
        hoofBack: Color(0xFFB36820),
        tailMain: Color(0xFFF7B970),
        tailShadow: Color(0xFFD08336),
        slotLipTop: Color(0xFFC97B2F),
        slotLipBottom: Color(0xFFFFEED6),
        floorShadowCore: Color(0x36B56D24),
        floorShadowEdge: Color(0x14DE9A52),
        blushColor: Color(0xFFFF8282),
        featureInk: Color(0xFF4C2B10),
        metallicSparkle: null,
      ),
      PigSkin.lemon => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFFFFE8),
          Color(0xFFFAF6B4),
          Color(0xFFECE67D),
          Color(0xFFC2BA46),
        ],
        bounceLight: Color(0xFFFFFFDE),
        snoutStops: <Color>[
          Color(0xFFFFFDD4),
          Color(0xFFF5EF96),
          Color(0xFFDBD462),
          Color(0xFFB3AC3B),
        ],
        snoutShadow: Color(0x309E972C),
        nostrilTop: Color(0xFF4D4910),
        nostrilBottom: Color(0xFF7D7722),
        nostrilHighlight: Color(0xFFFFFCC7),
        earOuterStops: <Color>[
          Color(0xFFFFFFDE),
          Color(0xFFF4F09E),
          Color(0xFFCCC454),
        ],
        earInnerTop: Color(0xFFD9A66A),
        earInnerBottom: Color(0xFFFFDFAA),
        legFrontStops: <Color>[
          Color(0xFFF8F4B0),
          Color(0xFFE6E076),
          Color(0xFFBEB644),
        ],
        legBackStops: <Color>[Color(0xFFDBD569), Color(0xFFB0A839)],
        hoofFront: Color(0xFFC8C04C),
        hoofBack: Color(0xFFA69E32),
        tailMain: Color(0xFFECE684),
        tailShadow: Color(0xFFC2BA4A),
        slotLipTop: Color(0xFFB8B03F),
        slotLipBottom: Color(0xFFFFFFE0),
        floorShadowCore: Color(0x34A19A30),
        floorShadowEdge: Color(0x14CFC85E),
        blushColor: Color(0xFFFF8F9B),
        featureInk: Color(0xFF454012),
        metallicSparkle: null,
      ),
      PigSkin.mint => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFE6FFF3),
          Color(0xFFB3FAD8),
          Color(0xFF76E8B7),
          Color(0xFF3FB885),
        ],
        bounceLight: Color(0xFFDFFFEF),
        snoutStops: <Color>[
          Color(0xFFD9FDEC),
          Color(0xFF9BF4CA),
          Color(0xFF5ED9A4),
          Color(0xFF34A876),
        ],
        snoutShadow: Color(0x302B9467),
        nostrilTop: Color(0xFF154F38),
        nostrilBottom: Color(0xFF2B7A5A),
        nostrilHighlight: Color(0xFFC7FCE2),
        earOuterStops: <Color>[
          Color(0xFFDCFEEF),
          Color(0xFF9FF5CD),
          Color(0xFF4CC693),
        ],
        earInnerTop: Color(0xFF47B889),
        earInnerBottom: Color(0xFFB5F9DA),
        legFrontStops: <Color>[
          Color(0xFFB6F9D9),
          Color(0xFF72E2B2),
          Color(0xFF3EB381),
        ],
        legBackStops: <Color>[Color(0xFF66D6A6), Color(0xFF34A374)],
        hoofFront: Color(0xFF45BF8B),
        hoofBack: Color(0xFF2D996B),
        tailMain: Color(0xFF83ECB9),
        tailShadow: Color(0xFF45BA88),
        slotLipTop: Color(0xFF3AB07E),
        slotLipBottom: Color(0xFFE0FFF1),
        floorShadowCore: Color(0x342F9C6F),
        floorShadowEdge: Color(0x1465D1A3),
        blushColor: Color(0xFFFF8BAE),
        featureInk: Color(0xFF174734),
        metallicSparkle: null,
      ),
      PigSkin.aqua => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFE4FAFC),
          Color(0xFFA9E5EB),
          Color(0xFF5BBAC4),
          Color(0xFF2F8894),
        ],
        bounceLight: Color(0xFFDDF7FA),
        snoutStops: <Color>[
          Color(0xFFD5F4F7),
          Color(0xFF8FD9E2),
          Color(0xFF4CAAB5),
          Color(0xFF287B87),
        ],
        snoutShadow: Color(0x30216F7A),
        nostrilTop: Color(0xFF113F47),
        nostrilBottom: Color(0xFF246A75),
        nostrilHighlight: Color(0xFFC2EFF5),
        earOuterStops: <Color>[
          Color(0xFFD9F6F9),
          Color(0xFF92DCE4),
          Color(0xFF3B95A1),
        ],
        earInnerTop: Color(0xFF3A8E99),
        earInnerBottom: Color(0xFFAEE6ED),
        legFrontStops: <Color>[
          Color(0xFFAEE6EC),
          Color(0xFF58B5C0),
          Color(0xFF2E8591),
        ],
        legBackStops: <Color>[Color(0xFF4EA8B3), Color(0xFF267782)],
        hoofFront: Color(0xFF38929E),
        hoofBack: Color(0xFF226F7A),
        tailMain: Color(0xFF69C3CD),
        tailShadow: Color(0xFF348D99),
        slotLipTop: Color(0xFF2E8591),
        slotLipBottom: Color(0xFFDDF7FA),
        floorShadowCore: Color(0x36247480),
        floorShadowEdge: Color(0x145AB4BF),
        blushColor: Color(0xFFFF8AA6),
        featureInk: Color(0xFF133B42),
        metallicSparkle: null,
      ),
      PigSkin.lavender => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFFCEBFF),
          Color(0xFFF2C2FD),
          Color(0xFFE095F2),
          Color(0xFFB360C7),
        ],
        bounceLight: Color(0xFFF9E2FF),
        snoutStops: <Color>[
          Color(0xFFF9DCFF),
          Color(0xFFEBACFA),
          Color(0xFFD37FE8),
          Color(0xFFA852BC),
        ],
        snoutShadow: Color(0x309644AA),
        nostrilTop: Color(0xFF4A1859),
        nostrilBottom: Color(0xFF7B3391),
        nostrilHighlight: Color(0xFFF5CCFF),
        earOuterStops: <Color>[
          Color(0xFFF9E0FF),
          Color(0xFFEDB4FB),
          Color(0xFFBD69D1),
        ],
        earInnerTop: Color(0xFFB863CC),
        earInnerBottom: Color(0xFFF1B8FF),
        legFrontStops: <Color>[
          Color(0xFFF2C4FD),
          Color(0xFFDC8FEF),
          Color(0xFFAE5CC2),
        ],
        legBackStops: <Color>[Color(0xFFD384E6), Color(0xFFA14EB5)],
        hoofFront: Color(0xFFBA67CE),
        hoofBack: Color(0xFF9947AD),
        tailMain: Color(0xFFE5A0F6),
        tailShadow: Color(0xFFB662CA),
        slotLipTop: Color(0xFFAD5AC2),
        slotLipBottom: Color(0xFFF9E0FF),
        floorShadowCore: Color(0x369C4BB0),
        floorShadowEdge: Color(0x14D182E3),
        blushColor: Color(0xFFFF7DB8),
        featureInk: Color(0xFF42174F),
        metallicSparkle: null,
      ),
      PigSkin.wisteria => const _PigSkinPalette(
        bodyStops: <Color>[
          Color(0xFFF3EEFA),
          Color(0xFFD3C4E8),
          Color(0xFFA690C4),
          Color(0xFF745E96),
        ],
        bounceLight: Color(0xFFEDE6F7),
        snoutStops: <Color>[
          Color(0xFFEBE2F7),
          Color(0xFFC4B1DE),
          Color(0xFF977FB8),
          Color(0xFF69538A),
        ],
        snoutShadow: Color(0x305E4A7D),
        nostrilTop: Color(0xFF34244D),
        nostrilBottom: Color(0xFF5D4680),
        nostrilHighlight: Color(0xFFE3D7F5),
        earOuterStops: <Color>[
          Color(0xFFEEE6F8),
          Color(0xFFC8B6E0),
          Color(0xFF7E68A0),
        ],
        earInnerTop: Color(0xFF7F69A1),
        earInnerBottom: Color(0xFFD4C5EA),
        legFrontStops: <Color>[
          Color(0xFFD5C6EA),
          Color(0xFFA18BBF),
          Color(0xFF715B91),
        ],
        legBackStops: <Color>[Color(0xFF9680B5), Color(0xFF654F85)],
        hoofFront: Color(0xFF7A649C),
        hoofBack: Color(0xFF5E497D),
        tailMain: Color(0xFFB19DCF),
        tailShadow: Color(0xFF79639A),
        slotLipTop: Color(0xFF705A91),
        slotLipBottom: Color(0xFFEEE6F8),
        floorShadowCore: Color(0x36644F85),
        floorShadowEdge: Color(0x149A85BA),
        blushColor: Color(0xFFFF86B5),
        featureInk: Color(0xFF302147),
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

enum _ParticleKind { heart, sparkle, dot, dollar }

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
    required this.heartBlend,
    required this.heartPopT,
    required this.heartBeatClock,
    required this.fireBlend,
    required this.firePopT,
    required this.fireClock,
    required this.shockBlend,
    required this.shockPopT,
    required this.shockClock,
    required this.sadBlend,
    required this.cryingBlend,
    required this.cryClock,
    required this.isStretching,
    required this.stretchOffset,
    required this.grabSquish,
    required this.stretchFaceBlend,
    required this.stretchBurstT,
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
  final double heartBlend;
  final double heartPopT;
  final double heartBeatClock;
  final double fireBlend;
  final double firePopT;
  final double fireClock;
  final double shockBlend;
  final double shockPopT;
  final double shockClock;
  final double sadBlend;
  final double cryingBlend;
  final double cryClock;
  final bool isStretching;
  final Offset stretchOffset;
  final double grabSquish;
  final double stretchFaceBlend;
  final double stretchBurstT;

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

  /// Elastic cartoon overshoot curve: shoots past 1.0 (~1.30) and settles smoothly.
  double _cartoonPopCurve(double t) {
    final clamped = t.clamp(0.0, 1.0);
    if (clamped <= 0.0) return 0.0;
    if (clamped >= 1.0) return 1.0;
    return 1.0 - math.exp(-7.2 * clamped) * math.cos(clamped * math.pi * 3.2);
  }

  /// Double-beat "doki-doki" heartbeat pulse in [0.0, 1.0].
  double _heartbeatPulse(double seconds) {
    final cycle = (seconds * 1.35) % 1.0;
    final beat1 = math.exp(-math.pow((cycle - 0.16) / 0.075, 2));
    final beat2 = 0.72 * math.exp(-math.pow((cycle - 0.34) / 0.08, 2));
    return (beat1 + beat2).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final palette = _PigSkinPalette.of(customization.skin);
    final breathWave = math.sin(idlePhase * math.pi * 2);
    final isJoyful =
        mood == PigMood.happy ||
        mood == PigMood.ecstatic ||
        mood == PigMood.heartEyes ||
        mood == PigMood.fireBlaze;
    final isCurious = mood == PigMood.curious;
    final heartbeat = heartBlend > 0.01 ? _heartbeatPulse(heartBeatClock) : 0.0;
    final firePop = fireBlend > 0.01 ? _cartoonPopCurve(firePopT) : 0.0;
    final shockPop = shockBlend > 0.01 ? _cartoonPopCurve(shockPopT) : 0.0;

    double jumpY = 0.0;
    double scaleX = 1.0 + breathWave * 0.014;
    double scaleY = 1.0 - breathWave * 0.014;
    double wiggleAngle = 0.0;
    double shockTremorX = 0.0;

    if (celebrateT > 0 && celebrateT < 1.0) {
      if (shockBlend > 0.35) {
        // Cartoon surreal ≥฿1,000 shock leap + huge balloon puff!
        if (celebrateT < 0.14) {
          final u = Curves.easeOut.transform(celebrateT / 0.14);
          scaleX += 0.16 * u;
          scaleY -= 0.14 * u;
          jumpY = 8.0 * u;
        } else if (celebrateT < 0.56) {
          final u = (celebrateT - 0.14) / 0.42;
          final arc = math.sin(u * math.pi);
          jumpY = -34.0 * arc;
          scaleX += 0.14 * arc;
          scaleY += 0.15 * arc;
          wiggleAngle = math.sin(u * math.pi * 4.5) * 0.08 * arc;
        } else {
          final u = (celebrateT - 0.56) / 0.44;
          final damp = (1.0 - u) * math.sin(u * math.pi * 2.6);
          scaleX += 0.09 * damp;
          scaleY -= 0.08 * damp;
          wiggleAngle = damp * 0.05;
        }
      } else if (fireBlend > 0.35) {
        // Heroic blazing ฿500 power-up crouch -> fiery explosion leap!
        if (celebrateT < 0.16) {
          final u = Curves.easeOut.transform(celebrateT / 0.16);
          scaleX += 0.15 * u;
          scaleY -= 0.14 * u;
          jumpY = 8.5 * u;
        } else if (celebrateT < 0.58) {
          final u = (celebrateT - 0.16) / 0.42;
          final arc = math.sin(u * math.pi);
          jumpY = -32.0 * arc;
          scaleX += 0.09 * arc;
          scaleY += 0.12 * arc;
          wiggleAngle = math.sin(u * math.pi * 4.0) * 0.075 * arc;
        } else {
          final u = (celebrateT - 0.58) / 0.42;
          final damp = (1.0 - u) * math.sin(u * math.pi * 2.5);
          scaleX += 0.075 * damp;
          scaleY -= 0.07 * damp;
          wiggleAngle = damp * 0.04;
        }
      } else if (heartBlend > 0.35) {
        // Blissful lovestruck ฿100 swooning float + joyful body swell
        if (celebrateT < 0.15) {
          final u = Curves.easeOut.transform(celebrateT / 0.15);
          scaleX += 0.12 * u;
          scaleY -= 0.10 * u;
          jumpY = 6.5 * u;
        } else if (celebrateT < 0.62) {
          final u = (celebrateT - 0.15) / 0.47;
          final arc = math.sin(u * math.pi);
          jumpY = -30.0 * arc;
          scaleX += 0.05 * arc;
          scaleY += 0.09 * arc;
          wiggleAngle = math.sin(u * math.pi * 2.0) * 0.12 * arc;
        } else {
          final u = (celebrateT - 0.62) / 0.38;
          final damp = (1.0 - u) * math.sin(u * math.pi * 2.0);
          scaleX += 0.06 * damp;
          scaleY -= 0.06 * damp;
          wiggleAngle = damp * 0.045;
        }
      } else {
        // Classic juicy coin/banknote bounce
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
      }
    } else if (petT > 0 && petT < 1.0) {
      final damp = (1.0 - petT) * math.sin(petT * math.pi * 3.0);
      wiggleAngle = damp * 0.10;
      scaleX += 0.055 * damp;
      scaleY -= 0.055 * damp;
      jumpY = -8.0 * math.sin(petT * math.pi);
    }

    // Continuous cartoon body physics while Heart-Eyes is active
    if (heartBlend > 0.01) {
      final swell = (0.032 + heartbeat * 0.052) * heartBlend;
      scaleX += swell;
      scaleY += swell * 0.88;
      wiggleAngle += math.sin(heartBeatClock * 2.8) * 0.055 * heartBlend;
      jumpY -= heartbeat * 5.0 * heartBlend;
    }

    // Continuous fiery battle-hype pulse while ฿500 Fire-Blaze is active
    if (fireBlend > 0.01) {
      final fireThrob = (math.sin(fireClock * 13.0) + 1.0) * 0.5;
      final swell = (0.045 + fireThrob * 0.038 + (firePop - 1.0) * 0.12) * fireBlend;
      scaleX += swell;
      scaleY += swell * 0.96;
      jumpY -= fireThrob * 4.0 * fireBlend;
      shockTremorX += math.sin(fireClock * 44.0) * 1.1 * fireBlend;
    }

    // Continuous surreal balloon inflation & adrenaline shudder while Shocked-Rich is active
    if (shockBlend > 0.01) {
      final shockInflate = (0.095 + (shockPop - 1.0) * 0.24) * shockBlend;
      scaleX += shockInflate;
      scaleY += shockInflate * 0.94;
      final tremorDecay = math.exp(-shockClock * 0.65);
      shockTremorX =
          math.sin(shockClock * 56.0) * 2.8 * tremorDecay * shockBlend;
      wiggleAngle +=
          math.sin(shockClock * 42.0) * 0.025 * tremorDecay * shockBlend;
    }

    // Withdrawal Sad (<= ฿500) gentle slump & Crying (> ฿500) sobbing hiccup physics
    if (sadBlend > 0.01) {
      final slowSigh = (math.sin(cryClock * 2.6) + 1.0) * 0.5;
      scaleX += (0.035 + slowSigh * 0.014) * sadBlend;
      scaleY -= (0.045 + slowSigh * 0.016) * sadBlend;
      jumpY += (4.5 + slowSigh * 2.0) * sadBlend;
      wiggleAngle += math.sin(cryClock * 1.9) * 0.032 * sadBlend;
    }
    if (cryingBlend > 0.01) {
      final sobPulse = math.sin(cryClock * 10.5).abs();
      scaleX += (0.045 - sobPulse * 0.025) * cryingBlend;
      scaleY -= (0.050 - sobPulse * 0.032) * cryingBlend;
      jumpY += (5.5 - sobPulse * 4.2) * cryingBlend;
      shockTremorX += math.sin(cryClock * 36.0) * 1.45 * cryingBlend;
      wiggleAngle += math.sin(cryClock * 8.0) * 0.038 * cryingBlend;
    }

    // Tactile "squish-grab" feedback pulse right as long-press locks onto the pig
    if (grabSquish > 0.01) {
      final squishWave = math.sin(grabSquish * math.pi);
      scaleX += 0.09 * squishWave;
      scaleY -= 0.075 * squishWave;
    }

    if (isHovered && celebrateT == 0 && !isStretching) {
      scaleX += 0.018;
      scaleY += 0.018;
    }

    final chubbyBonus = 1.0 + fullnessRatio * 0.035;
    final radius = math.min(size.width, size.height) * 0.34 * chubbyBonus;
    final baseCenter = Offset(size.width * 0.5, size.height * 0.52);

    // Volume-preserving directional rubber stretch parameters
    final stretchMag = stretchOffset.distance;
    final stretchTheta =
        stretchMag > 0.001 ? math.atan2(stretchOffset.dy, stretchOffset.dx) : 0.0;
    final rubberElongate = 1.0 + stretchMag * 0.48;
    final rubberPinch = 1.0 / math.pow(rubberElongate, 0.56);
    final stretchShift = Offset(
      stretchOffset.dx * radius * 0.38,
      stretchOffset.dy * radius * 0.38,
    );

    // 1. Soft contact shadow on the pedestal floor (stretches & tracks rubber pull too!)
    final liftRatio = (jumpY + stretchShift.dy) / 105.0;
    final shadowFactor = (1.0 + liftRatio).clamp(0.66, 1.14);
    final shadowStretchX = 1.0 + stretchOffset.dx.abs() * 0.26;
    final shadowCenter = Offset(
      baseCenter.dx + yaw * radius * 0.18 + stretchShift.dx * 0.68,
      baseCenter.dy + radius * 0.87,
    );
    final shadowRect = Rect.fromCenter(
      center: shadowCenter,
      width: radius * 1.65 * shadowFactor * shadowStretchX * (1.0 + shockBlend * 0.10),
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

    final bodyOrigin = baseCenter.translate(shockTremorX, jumpY);

    // Low-FPS hand-drawn rainbow aura radiating behind the piggy on ≥฿1,000 shock!
    if (shockBlend > 0.04) {
      HandDrawnFx.drawRainbowAura(
        canvas: canvas,
        center: bodyOrigin + stretchShift,
        radius: radius,
        frame: HandDrawnFx.steppedFrame(shockClock, fps: 9.0),
        alpha: shockBlend,
        popScale: shockPop,
      );
    }

    // Cartoon shock radial burst lines behind the piggy during initial ≥฿1,000 shock
    if (shockBlend > 0.2 && shockPopT < 0.72) {
      _paintShockActionLines(
        canvas: canvas,
        origin: bodyOrigin + stretchShift,
        radius: radius,
        t: shockPopT / 0.72,
        alpha: shockBlend,
      );
    }

    // Low-FPS hand-drawn roaring forked flames behind the piggy on ฿500 Fire-Blaze!
    if (fireBlend > 0.04) {
      _paintBodyFlamesBack(
        canvas: canvas,
        origin: bodyOrigin + stretchShift,
        radius: radius,
        frame: HandDrawnFx.steppedFrame(fireClock, fps: 8.5),
        alpha: fireBlend,
        popScale: firePop,
      );
    }

    // Playful elastic snap-back comic shockwave ring on rubber release
    if (stretchBurstT < 1.0) {
      _paintStretchSnapRings(
        canvas: canvas,
        origin: bodyOrigin,
        radius: radius,
        t: stretchBurstT,
      );
    }

    canvas.save();
    // Apply rubber translation + directional volume-preserving stretch transform
    canvas.translate(
      bodyOrigin.dx + stretchShift.dx,
      bodyOrigin.dy + stretchShift.dy,
    );
    if (stretchMag > 0.002) {
      canvas.rotate(stretchTheta);
      canvas.scale(rubberElongate, rubberPinch);
      canvas.rotate(-stretchTheta);
    }
    canvas.rotate(wiggleAngle);
    canvas.scale(scaleX, scaleY);
    canvas.translate(-bodyOrigin.dx, -bodyOrigin.dy);

    final effYaw = yaw;
    final effPitch =
        pitch + (isCurious ? -0.09 : 0.0) - shockBlend * 0.08;

    // 2. Curly 3D Tail
    _paintCurlyTail(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isJoyful: isJoyful,
      shockBlend: shockBlend,
    );

    // Feet resist slightly opposite to rubber pull so the pig feels anchored to the pedestal!
    final legAnchorPull = Offset(
      (-stretchOffset.dx * 0.18).clamp(-0.22, 0.22),
      (-stretchOffset.dy * 0.20).clamp(-0.22, 0.18),
    );

    // 3. Back pair of legs
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: Offset(-0.42 + legAnchorPull.dx, 0.63 + legAnchorPull.dy),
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
      pos: Offset(0.42 + legAnchorPull.dx, 0.63 + legAnchorPull.dy),
      zPos: -0.34,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: true,
      kickOffset: jumpY < -4 ? -0.06 : 0.0,
    );

    // 4. Rounded 3D Floppy Ears (shoot straight up & quiver in shock; flutter with heart-eyes; bend with rubber pull!)
    final baseEarFlap = isJoyful
        ? math.sin(idlePhase * math.pi * 12) * 0.14 + 0.10
        : (isCurious ? 0.08 : math.sin(idlePhase * math.pi * 2) * 0.03);
    final heartEarLift =
        heartBlend * (0.14 + heartbeat * 0.16);
    final shockEarShootUp =
        shockBlend * (-0.54 + math.sin(shockClock * 46.0) * 0.08);
    final stretchEarDrag = (-stretchOffset.dy * 0.26).clamp(-0.35, 0.35);
    final earFlap =
        baseEarFlap + heartEarLift + shockEarShootUp + stretchEarDrag;

    _paintEar(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      isLeft: true,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      flap: earFlap - stretchOffset.dx * 0.14,
    );
    _paintEar(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      isLeft: false,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      flap: earFlap + stretchOffset.dx * 0.14,
    );

    // 5. Front pair of legs
    _paintLeg(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      pos: Offset(-0.36 + legAnchorPull.dx, 0.67 + legAnchorPull.dy),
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
      pos: Offset(0.36 + legAnchorPull.dx, 0.67 + legAnchorPull.dy),
      zPos: 0.28,
      yawAngle: effYaw,
      pitchAngle: effPitch,
      isBack: false,
      kickOffset: jumpY < -4 ? -0.08 : 0.0,
    );

    // 6. Plump 3D Ceramic / Metallic Piggy Body (with subtle organic rubber bulge & inflation contour)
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
      heartbeat: heartbeat,
    );

    // 10–13. True 3D Z-ordered Eyes, Mouth, Snout & Eyewear:
    // - Normally, eyes sit behind the protruding snout and eyewear.
    // - During ฿100 3D heart-eyes, ฿500 blazing fire eyes, or ≥฿1,000 bulging
    //   3D "$" eyes, eyewear reacts cartoon-style and special eyes render proudly in front!
    final hasPoppingSpecialEyes =
        shockBlend > 0.12 || fireBlend > 0.12 || heartBlend > 0.12;
    if (!hasPoppingSpecialEyes) {
      _paintEyes(
        canvas: canvas,
        palette: palette,
        origin: bodyOrigin,
        radius: radius,
        yawAngle: effYaw,
        pitchAngle: effPitch,
        isJoyful: isJoyful,
        isCurious: isCurious,
        heartbeat: heartbeat,
        shockPop: shockPop,
      );
    }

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

    _paintSnout(
      canvas: canvas,
      palette: palette,
      origin: bodyOrigin,
      radius: radius,
      yawAngle: effYaw,
      pitchAngle: effPitch,
    );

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

    if (hasPoppingSpecialEyes) {
      _paintEyes(
        canvas: canvas,
        palette: palette,
        origin: bodyOrigin,
        radius: radius,
        yawAngle: effYaw,
        pitchAngle: effPitch,
        isJoyful: isJoyful,
        isCurious: isCurious,
        heartbeat: heartbeat,
        shockPop: shockPop,
      );
    }

    // Cartoon stretch strain marks near the pull edge when pulled far
    if (isStretching && stretchMag > 0.45) {
      _paintStretchTensionMarks(
        canvas: canvas,
        origin: bodyOrigin,
        radius: radius,
        stretchAngle: stretchTheta,
        intensity: ((stretchMag - 0.45) / 0.80).clamp(0.0, 1.0),
      );
    }

    canvas.restore();

    // 13b. Hand-drawn foreground rainbow comic stars framing the piggy on ≥฿1,000 shock
    if (shockBlend > 0.04) {
      HandDrawnFx.drawRainbowFrontSparkles(
        canvas: canvas,
        center: bodyOrigin + stretchShift,
        radius: radius,
        frame: HandDrawnFx.steppedFrame(shockClock, fps: 9.0),
        alpha: shockBlend,
        popScale: shockPop,
      );
    }

    // 14. Ambient floating glossy mini-hearts aura while Heart-Eyes is active
    if (heartBlend > 0.15) {
      _paintFloatingLoveAura(
        canvas: canvas,
        origin: bodyOrigin + stretchShift,
        radius: radius,
        clock: heartBeatClock,
        alpha: heartBlend,
      );
    }

    // 15. Subtle ambient metallic sheen sparkles for Silver & Gold piggy skins
    if (palette.metallicSparkle != null) {
      _paintMetallicAmbientGlints(
        canvas: canvas,
        origin: bodyOrigin + stretchShift,
        radius: radius,
        sparkleColor: palette.metallicSparkle!,
      );
    }

    // 16. Celebration Hearts, Dollars, Sparkles & Confetti Burst
    final particleT = celebrateT > 0 ? celebrateT : petT;
    if (particleT > 0 && particleT < 1.0 && particles.isNotEmpty) {
      _paintParticles(
        canvas: canvas,
        origin: baseCenter.translate(0, -radius * 0.55) + stretchShift * 0.6,
        radius: radius,
        t: particleT,
      );
    }
  }

  void _paintBodyFlamesBack({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required int frame,
    required double alpha,
    required double popScale,
  }) {
    final s = popScale.clamp(0.15, 1.32);

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(s);

    // Warm radiant fiery aura behind the pig's silhouette
    final glowRect = Rect.fromCircle(center: Offset(0, -radius * 0.12), radius: radius * 1.75);
    canvas.drawCircle(
      Offset(0, -radius * 0.12),
      radius * 1.75,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            const Color(0xFFFFB533).withValues(alpha: 0.44 * alpha),
            const Color(0xFFFF4A3D).withValues(alpha: 0.24 * alpha),
            Colors.transparent,
          ],
          stops: const <double>[0.0, 0.56, 1.0],
        ).createShader(glowRect),
    );

    // Towering low-FPS multi-forked flames rising purely behind the piggy
    const flameSpecs = <({double x, double y, double w, double h, double tilt})>[
      (x: -0.90, y: 0.44, w: 0.72, h: 0.96, tilt: -0.52),
      (x: 0.90, y: 0.44, w: 0.72, h: 0.96, tilt: 0.52),
      (x: -0.78, y: 0.04, w: 0.80, h: 1.16, tilt: -0.36),
      (x: 0.78, y: 0.04, w: 0.80, h: 1.16, tilt: 0.36),
      (x: -0.44, y: -0.32, w: 0.84, h: 1.28, tilt: -0.18),
      (x: 0.44, y: -0.32, w: 0.84, h: 1.28, tilt: 0.18),
      (x: 0.0, y: -0.44, w: 0.98, h: 1.44, tilt: 0.02),
    ];

    for (var i = 0; i < flameSpecs.length; i++) {
      final f = flameSpecs[i];
      HandDrawnFx.drawFlameTongue(
        canvas: canvas,
        base: Offset(f.x * radius, f.y * radius),
        width: f.w * radius,
        height: f.h * radius,
        frame: frame,
        seed: 700 + i * 17,
        angle: f.tilt,
        alpha: alpha,
        inkScale: 1.05,
        showEmber: i.isEven,
      );
    }

    canvas.restore();
  }

  void _paintShockActionLines({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double t,
    required double alpha,
  }) {
    final eased = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final fade = (1.0 - eased) * alpha;
    if (fade <= 0.02) return;

    const rayCount = 12;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i * math.pi * 2.0 / rayCount) + 0.18;
      final inner = radius * (1.08 + eased * 0.28);
      final outer = radius * (1.28 + eased * 0.56 + (i.isEven ? 0.10 : 0.0));
      final p1 = Offset(
        origin.dx + math.cos(angle) * inner,
        origin.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        origin.dx + math.cos(angle) * outer,
        origin.dy + math.sin(angle) * outer,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = (i.isEven ? 3.8 : 2.5) * (1.0 - eased * 0.45)
          ..strokeCap = StrokeCap.round
          ..color = (i.isEven
                  ? PocketPigColors.coinYellow
                  : PocketPigColors.moneyGreen)
              .withValues(alpha: fade * 0.78),
      );
    }
  }

  void _paintStretchSnapRings({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double t,
  }) {
    final eased = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final fade = (1.0 - eased).clamp(0.0, 1.0);
    if (fade <= 0.02) return;

    canvas.drawCircle(
      origin,
      radius * (0.98 + eased * 0.42),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * fade
        ..color = PocketPigColors.pinkBright.withValues(alpha: fade * 0.48),
    );
  }

  void _paintStretchTensionMarks({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double stretchAngle,
    required double intensity,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.78 * intensity);

    for (final offsetAngle in const <double>[-0.26, 0.0, 0.26]) {
      final a = stretchAngle + offsetAngle;
      final r1 = radius * 1.08;
      final r2 = radius * (1.20 + intensity * 0.10);
      canvas.drawLine(
        Offset(origin.dx + math.cos(a) * r1, origin.dy + math.sin(a) * r1),
        Offset(origin.dx + math.cos(a) * r2, origin.dy + math.sin(a) * r2),
        paint,
      );
    }
  }

  void _paintFloatingLoveAura({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double clock,
    required double alpha,
  }) {
    const slots = <double>[-1.12, -0.78, -0.35, 0.42, 0.82, 1.14];
    for (var i = 0; i < slots.length; i++) {
      final localT = ((clock * 0.62) + i * 0.19) % 1.0;
      final fade = (localT < 0.2
              ? localT / 0.2
              : (1.0 - (localT - 0.2) / 0.8))
          .clamp(0.0, 1.0);
      final x =
          origin.dx +
          slots[i] * radius +
          math.sin(localT * math.pi * 2.2 + i) * radius * 0.09;
      final y = origin.dy - radius * (0.35 + localT * 0.88);
      final heartS = radius * (0.11 + (i % 3) * 0.025) * (0.75 + fade * 0.35);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(localT * math.pi * 2.0 + i) * 0.22);
      final color = i.isEven
          ? const Color(0xFFFF4D8E)
          : PocketPigColors.pinkPrimary;
      _drawHeart(
        canvas,
        heartS,
        Paint()..color = color.withValues(alpha: fade * alpha * 0.82),
      );
      // Tiny glossy specular dot on each floating aura heart
      canvas.drawCircle(
        Offset(-heartS * 0.16, -heartS * 0.12),
        heartS * 0.09,
        Paint()..color = Colors.white.withValues(alpha: fade * alpha * 0.70),
      );
      canvas.restore();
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
    required double shockBlend,
  }) {
    final wagSpeed = shockBlend > 0.3 ? 34.0 : (isJoyful ? 14.0 : 4.0);
    final wagAmp = shockBlend > 0.3 ? 0.24 : (isJoyful ? 0.18 : 0.06);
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
      y: -0.58 - shockBlend * 0.06,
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
    // Organic cartoon cheek-puff when shocked + subtle directional silicone bulge when stretched
    final puffBonus = 1.0 + shockBlend * 0.055;
    final w = radius * 2.12 * puffBonus;
    final h = radius * 1.84 * (1.0 + shockBlend * 0.035);
    final bulgeX = (stretchOffset.dx * radius * 0.12).clamp(-radius * 0.16, radius * 0.16);
    final bulgeY = (stretchOffset.dy * radius * 0.12).clamp(-radius * 0.16, radius * 0.16);

    final bodyPath = Path()
      ..moveTo(origin.dx + bulgeX * 0.35, origin.dy - h * 0.50 + math.min(0.0, bulgeY))
      ..cubicTo(
        origin.dx + w * 0.44 + math.max(0.0, bulgeX),
        origin.dy - h * 0.50 + math.min(0.0, bulgeY) * 0.7,
        origin.dx + w * 0.54 + math.max(0.0, bulgeX),
        origin.dy - h * 0.08 + bulgeY * 0.4,
        origin.dx + w * 0.50 + math.max(0.0, bulgeX) * 0.8,
        origin.dy + h * 0.20 + math.max(0.0, bulgeY) * 0.5,
      )
      ..cubicTo(
        origin.dx + w * 0.46 + math.max(0.0, bulgeX) * 0.4,
        origin.dy + h * 0.46 + math.max(0.0, bulgeY),
        origin.dx + w * 0.22,
        origin.dy + h * 0.52 + math.max(0.0, bulgeY),
        origin.dx + bulgeX * 0.35,
        origin.dy + h * 0.52 + math.max(0.0, bulgeY),
      )
      ..cubicTo(
        origin.dx - w * 0.22,
        origin.dy + h * 0.52 + math.max(0.0, bulgeY),
        origin.dx - w * 0.46 + math.min(0.0, bulgeX) * 0.4,
        origin.dy + h * 0.46 + math.max(0.0, bulgeY),
        origin.dx - w * 0.50 + math.min(0.0, bulgeX) * 0.8,
        origin.dy + h * 0.20 + math.max(0.0, bulgeY) * 0.5,
      )
      ..cubicTo(
        origin.dx - w * 0.54 + math.min(0.0, bulgeX),
        origin.dy - h * 0.08 + bulgeY * 0.4,
        origin.dx - w * 0.44 + math.min(0.0, bulgeX),
        origin.dy - h * 0.50 + math.min(0.0, bulgeY) * 0.7,
        origin.dx + bulgeX * 0.35,
        origin.dy - h * 0.50 + math.min(0.0, bulgeY),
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
    // Accessories bounce slightly upward in cartoon shock!
    final shockHop = -shockBlend * 0.08;
    switch (headwear) {
      case PigHeadwear.none:
        return;
      case PigHeadwear.flower:
        final p = _project(
          x: -0.46,
          y: -0.58 + shockHop,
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
          y: -0.58 + shockHop,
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

      case PigHeadwear.crown:
        final p = _project(
          x: -0.36,
          y: -0.74 + shockHop * 1.3,
          z: 0.30,
          yawAngle: yawAngle,
          pitchAngle: pitchAngle,
          radius: radius,
          origin: origin,
        );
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
  }

  void _paintEyewear({
    required Canvas canvas,
    required PigEyewear eyewear,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    // Surreal cartoon eyewear reactions:
    // - In shockedRich: glasses pop UP onto the forehead & tilt in disbelief!
    // - In fireBlaze: glasses lift slightly so the blazing fire eyes roar clear!
    // - In heartEyes (sunglasses): slide slightly down so piggy peeks over shades with heart eyes!
    final yOffset = -0.32 * shockBlend -
        0.18 * fireBlend +
        (eyewear == PigEyewear.sunglasses ? 0.15 * heartBlend : 0.0);
    final tiltAngle =
        shockBlend * (0.12 + math.sin(shockClock * 20.0) * 0.05) +
        fireBlend * 0.05 -
        heartBlend * 0.04;

    final leftP = _project(
      x: -0.36,
      y: -0.15 + yOffset,
      z: 0.77,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );
    final rightP = _project(
      x: 0.36,
      y: -0.15 + yOffset,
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

    canvas.save();
    canvas.translate(midOffset.dx, midOffset.dy);
    canvas.rotate(tiltAngle);
    canvas.translate(-midOffset.dx, -midOffset.dy);

    switch (eyewear) {
      case PigEyewear.none:
        break;
      case PigEyewear.cuteGlasses:
        final lensR = radius * 0.22 * avgScale;
        final frameColor = customization.skin == PigSkin.gold
            ? const Color(0xFF6B3C08)
            : const Color(0xFF8C365C);
        final frameStroke = (radius * 0.032).clamp(2.4, 3.8);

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

      case PigEyewear.sunglasses:
        final lensW = radius * 0.48 * avgScale;
        final lensH = radius * 0.36 * avgScale;
        final frameStroke = (radius * 0.038).clamp(3.0, 4.6);
        final frameColor = customization.skin == PigSkin.gold
            ? const Color(0xFF472504)
            : const Color(0xFF4F1D36);

        canvas.drawLine(
          leftP.offset.translate(lensW * 0.42, -lensH * 0.24),
          rightP.offset.translate(-lensW * 0.42, -lensH * 0.24),
          Paint()
            ..strokeWidth = frameStroke * 1.05
            ..strokeCap = StrokeCap.round
            ..color = frameColor,
        );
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

    canvas.restore();
  }

  void _paintCheeks({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required bool isJoyful,
    required double heartbeat,
  }) {
    final blushAlpha = (isJoyful ? 0.56 : 0.34) +
        heartBlend * (0.16 + heartbeat * 0.10) +
        shockBlend * 0.10 +
        stretchFaceBlend * 0.14;
    final blushScale = (isJoyful ? 1.15 : 1.0) +
        heartBlend * (0.16 + heartbeat * 0.08) +
        shockBlend * 0.22;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * (0.52 + shockBlend * 0.04),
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
              palette.blushColor.withValues(alpha: blushAlpha.clamp(0.0, 0.85)),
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
    required double heartbeat,
    required double shockPop,
  }) {
    // Priority 1: ≥ ฿1,000 Cartoon Bulging 3D Eyes with Sculpted 3D "$"
    if (shockBlend > 0.12) {
      _paintShockedDollarEyes3D(
        canvas: canvas,
        palette: palette,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: shockBlend,
        shockPop: shockPop,
      );
      return;
    }

    // Priority 2: ฿500 Blazing Hand-Drawn Low-FPS Fire Eyes
    if (fireBlend > 0.12) {
      _paintFireEyes(
        canvas: canvas,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: fireBlend,
      );
      return;
    }

    // Priority 3: ฿100 3D Glossy Sculpted Heart Eyes
    if (heartBlend > 0.12) {
      _paintHeartEyes3D(
        canvas: canvas,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: heartBlend,
        heartbeat: heartbeat,
      );
      return;
    }

    // Priority 4: Withdrawal > ฿500 Cartoon Crying Eyes & Streaming 3D Tears
    if (cryingBlend > 0.12) {
      _paintCryingEyesAndTears(
        canvas: canvas,
        palette: palette,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: cryingBlend,
      );
      return;
    }

    // Priority 5: Withdrawal <= ฿500 Droopy Sad Puppy Eyes
    if (sadBlend > 0.12) {
      _paintSadEyes(
        canvas: canvas,
        palette: palette,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: sadBlend,
      );
      return;
    }

    // Priority 6: Stretched-rubber playful scrunched / ticklish eyes
    if (stretchFaceBlend > 0.28) {
      _paintStretchedEyes(
        canvas: canvas,
        palette: palette,
        origin: origin,
        radius: radius,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
      );
      return;
    }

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

  /// Renders droopy watery puppy eyes with upturned inner brows for sad
  /// withdrawals (`<= ฿500`).
  void _paintSadEyes({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
  }) {
    final quiver = math.sin(cryClock * 8.0) * 0.8 * blend;
    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.35,
        y: -0.11,
        z: 0.67,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );
      final eyeR = radius * 0.122 * p.scale;
      final eyeCenter = p.offset.translate(0, quiver);

      // Glossy dark watery iris
      canvas.drawCircle(
        eyeCenter,
        eyeR,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.22, -0.25),
            colors: <Color>[
              Color.lerp(palette.featureInk, const Color(0xFF4C8DFF), 0.20)!,
              Color.lerp(palette.featureInk, Colors.black, 0.35)!,
            ],
          ).createShader(Rect.fromCircle(center: eyeCenter, radius: eyeR)),
      );

      // Big shimmering watery catchlight + pooling glassy tear rim at bottom of eye
      canvas.drawCircle(
        eyeCenter.translate(-eyeR * 0.28, -eyeR * 0.26),
        eyeR * 0.36,
        Paint()..color = Colors.white.withValues(alpha: 0.96 * blend),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: eyeCenter.translate(0, eyeR * 0.56),
          width: eyeR * 1.38,
          height: eyeR * 0.54,
        ),
        Paint()..color = const Color(0xFF8BE4FF).withValues(alpha: 0.72 * blend),
      );

      // Small single trembling tear bead clinging to outer corner
      final beadDrop = ((cryClock * 0.55 + (sign > 0 ? 0.35 : 0.0)) % 1.0);
      final beadCenter = eyeCenter.translate(
        sign * eyeR * 0.85,
        eyeR * (0.45 + beadDrop * 1.45),
      );
      final beadAlpha = ((1.0 - beadDrop * 0.7) * blend).clamp(0.0, 1.0);
      final beadR = eyeR * (0.34 - beadDrop * 0.08);
      final beadPath = Path()
        ..moveTo(beadCenter.dx, beadCenter.dy - beadR * 1.45)
        ..quadraticBezierTo(
          beadCenter.dx + beadR * 1.15,
          beadCenter.dy + beadR * 0.1,
          beadCenter.dx,
          beadCenter.dy + beadR * 1.05,
        )
        ..quadraticBezierTo(
          beadCenter.dx - beadR * 1.15,
          beadCenter.dy + beadR * 0.1,
          beadCenter.dx,
          beadCenter.dy - beadR * 1.45,
        )
        ..close();
      canvas.drawPath(
        beadPath,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: <Color>[
              Colors.white.withValues(alpha: 0.95 * beadAlpha),
              const Color(0xFF66D1FF).withValues(alpha: 0.88 * beadAlpha),
            ],
          ).createShader(Rect.fromCircle(center: beadCenter, radius: beadR * 1.5)),
      );

      // Sad upturned worried eyebrow sloping downward toward outer edge
      final browPath = Path()
        ..moveTo(eyeCenter.dx - sign * eyeR * 0.72, eyeCenter.dy - eyeR * 1.38)
        ..quadraticBezierTo(
          eyeCenter.dx,
          eyeCenter.dy - eyeR * 1.16,
          eyeCenter.dx + sign * eyeR * 0.98,
          eyeCenter.dy - eyeR * 0.74,
        );
      canvas.drawPath(
        browPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.042).clamp(2.6, 4.6)
          ..strokeCap = StrokeCap.round
          ..color = palette.featureInk.withValues(alpha: 0.92 * blend),
      );
    }
  }

  /// Renders dramatic cartoon crying squeezed eyes with animated 3D glossy
  /// streaming tear rivers & flying teardrop splashes for large withdrawals (> ฿500).
  void _paintCryingEyesAndTears({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
  }) {
    final sobJitter = math.sin(cryClock * 26.0) * 1.4 * blend;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.35,
        y: -0.12,
        z: 0.68,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );
      final eyeR = radius * 0.126 * p.scale;
      final eyeCenter = p.offset.translate(0, sobJitter);

      // 1. Cascading cartoon blue-white 3D waterfall tear river pouring down cheek
      final riverTop = eyeCenter.translate(sign * eyeR * 0.12, eyeR * 0.22);
      final riverLen = radius * (0.58 + math.sin(cryClock * 12.0 + sign) * 0.05);
      final riverW = eyeR * 0.88;
      final wave = math.sin(cryClock * 14.0 + sign * 1.5) * eyeR * 0.24;

      final riverPath = Path()
        ..moveTo(riverTop.dx - riverW * 0.48, riverTop.dy)
        ..cubicTo(
          riverTop.dx - riverW * 0.72 + wave,
          riverTop.dy + riverLen * 0.36,
          riverTop.dx - riverW * 0.56 - wave,
          riverTop.dy + riverLen * 0.72,
          riverTop.dx - riverW * 0.22,
          riverTop.dy + riverLen,
        )
        ..quadraticBezierTo(
          riverTop.dx + sign * riverW * 0.15,
          riverTop.dy + riverLen + eyeR * 0.32,
          riverTop.dx + riverW * 0.44,
          riverTop.dy + riverLen * 0.96,
        )
        ..cubicTo(
          riverTop.dx + riverW * 0.78 - wave,
          riverTop.dy + riverLen * 0.66,
          riverTop.dx + riverW * 0.76 + wave,
          riverTop.dy + riverLen * 0.30,
          riverTop.dx + riverW * 0.48,
          riverTop.dy,
        )
        ..close();

      canvas.drawPath(
        riverPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              const Color(0xFFB8F0FF).withValues(alpha: 0.94 * blend),
              const Color(0xFF4CC6FF).withValues(alpha: 0.86 * blend),
              const Color(0xFF4CC6FF).withValues(alpha: 0.18 * blend),
            ],
            stops: const <double>[0.0, 0.68, 1.0],
          ).createShader(
            Rect.fromLTWH(
              riverTop.dx - riverW,
              riverTop.dy,
              riverW * 2.0,
              riverLen + eyeR,
            ),
          ),
      );

      // Glossy animated highlight shimmer sliding down the tear river
      final shimmerPhase = (cryClock * 2.4 + (sign > 0 ? 0.5 : 0.0)) % 1.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: riverTop.translate(
            -riverW * 0.14 + wave * 0.4,
            riverLen * (0.14 + shimmerPhase * 0.62),
          ),
          width: riverW * 0.28,
          height: riverLen * 0.20,
        ),
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.85 * (1.0 - shimmerPhase * 0.6)) * blend,
          ),
      );

      // 2. Two flying cartoon teardrop droplets splashing outward from eye corner
      for (var d = 0; d < 2; d++) {
        final dropT = (cryClock * 1.85 + d * 0.52 + (sign > 0 ? 0.25 : 0.0)) % 1.0;
        final dx = sign * (eyeR * 0.95 + dropT * radius * 0.34);
        final dy = -eyeR * 0.18 + dropT * dropT * radius * 0.42 - dropT * radius * 0.14;
        final dropCenter = eyeCenter.translate(dx, dy);
        final dropR = eyeR * (0.34 - dropT * 0.10);
        final dropAlpha = ((1.0 - dropT) * blend).clamp(0.0, 1.0);

        canvas.drawCircle(
          dropCenter,
          dropR,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.3),
              colors: <Color>[
                Colors.white.withValues(alpha: 0.95 * dropAlpha),
                const Color(0xFF56CBFF).withValues(alpha: 0.90 * dropAlpha),
              ],
            ).createShader(Rect.fromCircle(center: dropCenter, radius: dropR)),
        );
      }

      // 3. Squeezed crying eye chevron (`>` / `<`) with pooling glossy tear cushion
      canvas.drawOval(
        Rect.fromCenter(
          center: eyeCenter.translate(0, eyeR * 0.18),
          width: eyeR * 2.1,
          height: eyeR * 0.85,
        ),
        Paint()..color = const Color(0xFF9CE8FF).withValues(alpha: 0.72 * blend),
      );

      final cryEyePath = Path()
        ..moveTo(eyeCenter.dx - sign * eyeR * 0.95, eyeCenter.dy - eyeR * 0.46)
        ..quadraticBezierTo(
          eyeCenter.dx + sign * eyeR * 0.65,
          eyeCenter.dy,
          eyeCenter.dx - sign * eyeR * 0.90,
          eyeCenter.dy + eyeR * 0.52,
        );
      canvas.drawPath(
        cryEyePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.056).clamp(3.6, 6.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = palette.featureInk.withValues(alpha: blend),
      );

      // Deeply furrowed sad eyebrow above squeezed crying eye
      final browPath = Path()
        ..moveTo(eyeCenter.dx - sign * eyeR * 0.78, eyeCenter.dy - eyeR * 1.32)
        ..quadraticBezierTo(
          eyeCenter.dx,
          eyeCenter.dy - eyeR * 1.06,
          eyeCenter.dx + sign * eyeR * 0.95,
          eyeCenter.dy - eyeR * 0.62,
        );
      canvas.drawPath(
        browPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.044).clamp(2.8, 4.8)
          ..strokeCap = StrokeCap.round
          ..color = palette.featureInk.withValues(alpha: 0.94 * blend),
      );
    }
  }

  /// Renders blazing low-FPS hand-drawn fire eyes with thick uneven ink outlines
  /// and fierce comic brows for ฿500 deposits.
  void _paintFireEyes({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
  }) {
    final popScale = _cartoonPopCurve(firePopT).clamp(0.15, 1.38);
    final frame = HandDrawnFx.steppedFrame(fireClock, fps: 8.5);

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.37,
        y: -0.17,
        z: 0.78,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );
      final eyeR = radius * 0.148 * p.scale * popScale * blend;
      HandDrawnFx.drawFireEye(
        canvas: canvas,
        center: p.offset,
        radius: eyeR,
        sideSign: sign,
        frame: frame,
        seed: sign < 0 ? 41 : 73,
        alpha: blend,
      );
    }
  }

  /// Renders lush 3D-extruded glossy ruby-pink heart eyes for ฿100 deposits.
  void _paintHeartEyes3D({
    required Canvas canvas,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
    required double heartbeat,
  }) {
    final popScale = _cartoonPopCurve(heartPopT);
    final pulseScale = 1.0 + heartbeat * 0.18;
    final overallScale = (popScale * blend).clamp(0.05, 1.45) * pulseScale;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.37,
        y: -0.19,
        z: 0.78,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );

      final s = radius * 0.34 * p.scale * overallScale;
      final tilt = sign * (0.09 + heartbeat * 0.05) - yawAngle * 0.12;
      final extrudeVec = Offset(
        (-yawAngle * 3.8 + 1.2) * (s / 24.0),
        (-pitchAngle * 2.8 + 2.4) * (s / 24.0),
      );

      canvas.save();
      canvas.translate(p.offset.dx, p.offset.dy);
      canvas.rotate(tilt);

      // 1. Soft cast shadow onto the 3D piggy face
      canvas.save();
      canvas.translate(extrudeVec.dx * 1.45, extrudeVec.dy * 1.45 + 1.6);
      _drawHeart(
        canvas,
        s * 1.04,
        Paint()
          ..color = const Color(0xFF7D0D3B).withValues(alpha: 0.28 * blend)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );
      canvas.restore();

      // 2. Layered 3D extruded bevel/side-wall so hearts have real depth matching the pig
      const slices = 4;
      for (var i = slices; i >= 1; i--) {
        final frac = i / slices;
        canvas.save();
        canvas.translate(extrudeVec.dx * frac, extrudeVec.dy * frac);
        _drawHeart(
          canvas,
          s,
          Paint()
            ..color = Color.lerp(
              const Color(0xFFB81152),
              const Color(0xFF7D0835),
              frac,
            )!.withValues(alpha: blend),
        );
        canvas.restore();
      }

      // 3. Plump sculpted glossy porcelain-ruby 3D heart face
      final heartBounds = Rect.fromCenter(
        center: Offset.zero,
        width: s * 1.35,
        height: s * 1.25,
      );
      _drawHeart(
        canvas,
        s,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(
              (-0.30 - yawAngle * 0.35).clamp(-0.65, 0.25),
              -0.36,
            ),
            radius: 1.05,
            colors: <Color>[
              const Color(0xFFFFDAE9).withValues(alpha: blend),
              const Color(0xFFFF5C97).withValues(alpha: blend),
              const Color(0xFFE01862).withValues(alpha: blend),
              const Color(0xFFA80D47).withValues(alpha: blend),
            ],
            stops: const <double>[0.0, 0.32, 0.74, 1.0],
          ).createShader(heartBounds),
      );

      // Subtle glossy rim outline
      _drawHeart(
        canvas,
        s * 0.96,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s * 0.045).clamp(1.0, 2.0)
          ..color = Colors.white.withValues(alpha: 0.42 * blend),
      );

      // 4. Twin porcelain specular highlights on both upper lobes
      canvas.save();
      canvas.translate(-s * 0.24, -s * 0.22);
      canvas.rotate(-0.45);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: s * 0.28,
          height: s * 0.14,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.85 * blend),
      );
      canvas.restore();

      canvas.drawCircle(
        Offset(s * 0.22, -s * 0.22),
        s * 0.075,
        Paint()..color = Colors.white.withValues(alpha: 0.76 * blend),
      );

      // Tiny twinkling star spark near outer corner of each heart eye
      final sparkPulse = (math.sin(heartBeatClock * 7.0 + sign) + 1.0) * 0.5;
      canvas.save();
      canvas.translate(sign * s * 0.58, -s * 0.42);
      _drawSparkle(
        canvas,
        s * (0.20 + sparkPulse * 0.14),
        Paint()..color = const Color(0xFFFFF6C4).withValues(alpha: 0.90 * blend),
      );
      canvas.restore();

      canvas.restore();
    }
  }

  /// Renders giant cartoon-surreal bulging 3D eyeballs ("ตาถลน") with
  /// perspective-extruded 3D sculpted "$" emblems matching the piggy's 3D finish!
  void _paintShockedDollarEyes3D({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
    required double shockPop,
  }) {
    final eyePopScale = (shockPop * blend).clamp(0.08, 1.42);
    // Initial 3D spin on the "$" charms during shock onset, settling face-front
    final spinWindow = (shockPopT / 0.62).clamp(0.0, 1.0);
    final spinAngle =
        Curves.easeOutBack.transform(spinWindow) * math.pi * 2.0;
    final dollarFlipX = 0.30 + 0.70 * math.cos(spinAngle).abs();
    final dollarPulse = 1.0 + math.sin(shockClock * 10.5) * 0.08;
    final jitterAmp = math.exp(-shockClock * 0.85) * 1.9 * blend;

    for (final sign in const <double>[-1.0, 1.0]) {
      // Projected far forward (z: 0.94) so eyeballs visibly bulge out in 3D!
      final p = _project(
        x: sign * 0.39,
        y: -0.22,
        z: 0.94,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );

      final jitter = Offset(
        math.sin(shockClock * 62.0 + sign * 1.4) * jitterAmp,
        math.cos(shockClock * 54.0 + sign * 2.1) * jitterAmp * 0.7,
      );
      final eyeCenter = p.offset + jitter;
      final bulbR = radius * 0.245 * p.scale * eyePopScale;

      // 1. Deep soft cast shadow behind bulging eyeball on the pig's face
      canvas.drawCircle(
        eyeCenter.translate(-yawAngle * 8.0 + 2.2, 4.8),
        bulbR * 1.04,
        Paint()
          ..color = palette.floorShadowCore.withValues(alpha: 0.36 * blend)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.5),
      );

      // 2. Sculpted fleshy 3D eye-socket rim hugging the base of the popping eye
      canvas.drawCircle(
        eyeCenter.translate(-yawAngle * 3.5, 1.8),
        bulbR * 1.08,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            colors: <Color>[
              palette.bodyStops[1].withValues(alpha: 0.85 * blend),
              palette.bodyStops[3].withValues(alpha: 0.92 * blend),
            ],
          ).createShader(Rect.fromCircle(center: eyeCenter, radius: bulbR * 1.1)),
      );

      // 3. Giant 3D porcelain-gloss sclera sphere
      final bulbRect = Rect.fromCircle(center: eyeCenter, radius: bulbR);
      canvas.drawCircle(
        eyeCenter,
        bulbR,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(
              (-0.34 - yawAngle * 0.38).clamp(-0.68, 0.28),
              (-0.38 - pitchAngle * 0.32).clamp(-0.68, 0.20),
            ),
            radius: 1.06,
            colors: <Color>[
              const Color(0xFFFFFFFF).withValues(alpha: blend),
              const Color(0xFFFFF8FB).withValues(alpha: blend),
              const Color(0xFFE5D2DE).withValues(alpha: blend),
              const Color(0xFFC2A6B8).withValues(alpha: blend),
            ],
            stops: const <double>[0.0, 0.42, 0.80, 1.0],
          ).createShader(bulbRect),
      );

      // Soft warm bounce light along lower rim of the popping eyeball
      canvas.save();
      canvas.clipPath(Path()..addOval(bulbRect));
      canvas.drawOval(
        Rect.fromCenter(
          center: eyeCenter.translate(0, bulbR * 0.86),
          width: bulbR * 1.35,
          height: bulbR * 0.44,
        ),
        Paint()
          ..color = palette.bounceLight.withValues(alpha: 0.48 * blend)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.restore();

      // Subtle glossy contour outline so the white 3D sphere pops on Silver & Gold skins too
      canvas.drawCircle(
        eyeCenter,
        bulbR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.020).clamp(1.4, 2.4)
          ..color = palette.featureInk.withValues(alpha: 0.32 * blend),
      );

      // 4. Sculpted 3D "$" emblem sitting proud on the front of the 3D eyeball!
      final dollarCenter = eyeCenter.translate(
        yawAngle * bulbR * 0.26,
        pitchAngle * bulbR * 0.22,
      );
      _paintSculpted3DDollar(
        canvas: canvas,
        center: dollarCenter,
        scale: bulbR * 0.56 * dollarPulse,
        flipScaleX: dollarFlipX,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        blend: blend,
      );

      // 5. Curved corneal porcelain specular shine on top-left of the bulging eyeball
      canvas.save();
      canvas.translate(eyeCenter.dx - bulbR * 0.44, eyeCenter.dy - bulbR * 0.46);
      canvas.rotate(-0.62);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: bulbR * 0.44,
          height: bulbR * 0.20,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.84 * blend),
      );
      canvas.restore();

      // Orbiting golden star glint on the giant shocked eye
      final glintPhase = (math.sin(shockClock * 8.5 + sign * 1.8) + 1.0) * 0.5;
      canvas.save();
      canvas.translate(
        eyeCenter.dx + sign * bulbR * 0.72,
        eyeCenter.dy - bulbR * 0.62,
      );
      _drawSparkle(
        canvas,
        bulbR * (0.28 + glintPhase * 0.16),
        Paint()..color = const Color(0xFFFFE578).withValues(alpha: 0.92 * blend),
      );
      canvas.restore();
    }
  }

  /// Paints a thick, multi-slice 3D-extruded glossy emerald-gold "$" symbol
  /// styled with the exact same specular & bevel language as the 3D piggy bank.
  void _paintSculpted3DDollar({
    required Canvas canvas,
    required Offset center,
    required double scale,
    required double flipScaleX,
    required double yawAngle,
    required double pitchAngle,
    required double blend,
  }) {
    final s = scale;
    final barStroke = (s * 0.34).clamp(2.8, 7.5);
    final sStroke = (s * 0.40).clamp(3.2, 8.8);

    // Build plump rounded cartoon "$" path geometry
    final sPath = Path()
      ..moveTo(s * 0.54, -s * 0.46)
      ..cubicTo(s * 0.44, -s * 0.96, -s * 0.62, -s * 0.96, -s * 0.56, -s * 0.32)
      ..cubicTo(-s * 0.50, s * 0.12, s * 0.62, -s * 0.04, s * 0.58, s * 0.42)
      ..cubicTo(s * 0.54, s * 0.98, -s * 0.48, s * 0.98, -s * 0.60, s * 0.48);

    void drawDollarGeometry(Paint barPaint, Paint sPaint) {
      canvas.drawLine(Offset(0, -s * 1.18), Offset(0, s * 1.18), barPaint);
      canvas.drawPath(sPath, sPaint);
    }

    final extrudeVec = Offset(
      (-yawAngle * 4.5 + 1.5) * (s / 18.0),
      (-pitchAngle * 3.0 + 2.4) * (s / 18.0),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(flipScaleX, 1.0);

    // A. Cast shadow on the white 3D sclera directly beneath the "$"
    canvas.save();
    canvas.translate(extrudeVec.dx * 1.45, extrudeVec.dy * 1.45 + 1.2);
    final shadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = sStroke * 1.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF0A472B).withValues(alpha: 0.28 * blend)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    drawDollarGeometry(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = barStroke * 1.12
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF0A472B).withValues(alpha: 0.28 * blend)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      shadowPaint,
    );
    canvas.restore();

    // B. 6-layer 3D extruded bevel walls (visible thickness rotating with yaw/pitch!)
    const depthSlices = 6;
    for (var i = depthSlices; i >= 1; i--) {
      final frac = i / depthSlices;
      final sideColor = Color.lerp(
        const Color(0xFF1A8A56),
        const Color(0xFF093E25),
        frac,
      )!.withValues(alpha: blend);
      canvas.save();
      canvas.translate(extrudeVec.dx * frac, extrudeVec.dy * frac);
      drawDollarGeometry(
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = barStroke
          ..strokeCap = StrokeCap.round
          ..color = sideColor,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sStroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = sideColor,
      );
      canvas.restore();
    }

    // C. Lush 3D front face shaded with emerald-to-gold porcelain gradient
    final bounds = Rect.fromCenter(
      center: Offset.zero,
      width: s * 1.7,
      height: s * 2.6,
    );
    final frontShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        const Color(0xFFD9FFE8).withValues(alpha: blend),
        const Color(0xFF4BE094).withValues(alpha: blend),
        const Color(0xFF1FA364).withValues(alpha: blend),
        const Color(0xFF10683E).withValues(alpha: blend),
      ],
      stops: const <double>[0.0, 0.30, 0.72, 1.0],
    ).createShader(bounds);

    drawDollarGeometry(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = barStroke
        ..strokeCap = StrokeCap.round
        ..shader = frontShader,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = sStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = frontShader,
    );

    // D. Glossy 3D porcelain ridge specular highlight along upper-left edge of "$"
    canvas.save();
    canvas.translate(-s * 0.08, -s * 0.08);
    drawDollarGeometry(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (barStroke * 0.30).clamp(1.0, 2.4)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.72 * blend),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (sStroke * 0.28).clamp(1.1, 2.6)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.76 * blend),
    );
    canvas.restore();

    canvas.restore();
  }

  /// Playful cartoonish ">" "<" squeezed eyes when stretched far, or bouncy
  /// joyful arcs while snapping back like elastic rubber!
  void _paintStretchedEyes({
    required Canvas canvas,
    required _PigSkinPalette palette,
    required Offset origin,
    required double radius,
    required double yawAngle,
    required double pitchAngle,
  }) {
    final strokeW = (radius * 0.052).clamp(3.2, 5.8);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = palette.featureInk;

    final strained = isStretching && stretchOffset.distance > 0.20;

    for (final sign in const <double>[-1.0, 1.0]) {
      final p = _project(
        x: sign * 0.35,
        y: -0.14,
        z: 0.68,
        yawAngle: yawAngle,
        pitchAngle: pitchAngle,
        radius: radius,
        origin: origin,
      );
      final eyeR = radius * 0.115 * p.scale;

      if (strained) {
        // Adorable squeezed "> <" ticklish stretch eyes
        final chevron = Path()
          ..moveTo(p.offset.dx + sign * eyeR * 0.85, p.offset.dy - eyeR * 0.68)
          ..lineTo(p.offset.dx - sign * eyeR * 0.62, p.offset.dy)
          ..lineTo(p.offset.dx + sign * eyeR * 0.85, p.offset.dy + eyeR * 0.68);
        canvas.drawPath(chevron, paint);
      } else {
        // Bouncy "ooh! boing!" happy curved arcs during elastic snap-back
        final arc = Path()
          ..moveTo(p.offset.dx - eyeR * 1.08, p.offset.dy + eyeR * 0.24)
          ..quadraticBezierTo(
            p.offset.dx,
            p.offset.dy - eyeR * 1.02,
            p.offset.dx + eyeR * 1.08,
            p.offset.dy + eyeR * 0.24,
          );
        canvas.drawPath(arc, paint);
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
      y: 0.07 + shockBlend * 0.03,
      z: 0.80,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final snoutW = radius * 0.72 * p.scale * (1.0 + shockBlend * 0.04);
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

    final nostrilW = snoutW * (0.14 + shockBlend * 0.025);
    final nostrilH = snoutH * (0.36 + shockBlend * 0.04);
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
      y: 0.36 + shockBlend * 0.06,
      z: 0.72,
      yawAngle: yawAngle,
      pitchAngle: pitchAngle,
      radius: radius,
      origin: origin,
    );

    final w = radius * 0.24 * p.scale;
    final h = radius * 0.14 * p.scale;

    if (shockBlend > 0.25) {
      // Surreal cartoon jaw-drop astonished "O" mouth with shivering tongue!
      final shockW = w * (0.76 + math.sin(shockClock * 24.0) * 0.04);
      final shockH = h * (1.58 * shockBlend + 0.35);
      final mouthRect = Rect.fromCenter(
        center: p.offset.translate(0, shockH * 0.16),
        width: shockW,
        height: shockH,
      );

      canvas.drawOval(mouthRect, Paint()..color = palette.featureInk);

      canvas.save();
      canvas.clipPath(Path()..addOval(mouthRect));
      canvas.drawOval(
        Rect.fromCenter(
          center: mouthRect.center.translate(0, shockH * 0.34),
          width: shockW * 0.78,
          height: shockH * 0.56,
        ),
        Paint()..color = const Color(0xFFFF7AA8),
      );
      canvas.restore();

      canvas.drawOval(
        mouthRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.024).clamp(1.8, 3.0)
          ..color = palette.featureInk,
      );
    } else if (cryingBlend > 0.20) {
      // Trembling wide-open wobbly cartoon wailing mouth!
      final wobble = math.sin(cryClock * 20.0) * h * 0.14;
      final cryW = w * 1.15;
      final cryH = h * (1.35 + math.sin(cryClock * 11.0).abs() * 0.28);
      final cryMouth = Path()
        ..moveTo(p.offset.dx - cryW * 0.72, p.offset.dy + cryH * 0.44)
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy - cryH * 0.56 + wobble,
          p.offset.dx + cryW * 0.72,
          p.offset.dy + cryH * 0.44,
        )
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + cryH * 0.82 - wobble,
          p.offset.dx - cryW * 0.72,
          p.offset.dy + cryH * 0.44,
        )
        ..close();
      canvas.drawPath(cryMouth, Paint()..color = palette.featureInk);
      canvas.save();
      canvas.clipPath(cryMouth);
      canvas.drawOval(
        Rect.fromCenter(
          center: p.offset.translate(0, cryH * 0.56),
          width: cryW * 0.85,
          height: cryH * 0.58,
        ),
        Paint()..color = const Color(0xFFFF7AA8),
      );
      canvas.restore();
    } else if (sadBlend > 0.20) {
      // Soft quivering downturned sad frown
      final quiver = math.sin(cryClock * 10.0) * h * 0.08;
      final frownPath = Path()
        ..moveTo(p.offset.dx - w * 0.78, p.offset.dy + h * 0.42)
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy - h * 0.36 + quiver,
          p.offset.dx + w * 0.78,
          p.offset.dy + h * 0.42,
        );
      canvas.drawPath(
        frownPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (radius * 0.044).clamp(2.8, 4.8)
          ..strokeCap = StrokeCap.round
          ..color = palette.featureInk,
      );
    } else if (stretchFaceBlend > 0.35 && heartBlend <= 0.12) {
      // Cute wobbly "oooo~" stretched rubber mouth!
      final mag = stretchOffset.distance;
      final mouthRect = Rect.fromCenter(
        center: p.offset.translate(0, h * 0.16),
        width: w * (0.58 + mag * 0.22),
        height: h * (0.95 + mag * 0.30),
      );
      canvas.drawOval(mouthRect, Paint()..color = palette.featureInk);
      canvas.save();
      canvas.clipPath(Path()..addOval(mouthRect));
      canvas.drawOval(
        Rect.fromCenter(
          center: mouthRect.center.translate(0, mouthRect.height * 0.30),
          width: mouthRect.width * 0.76,
          height: mouthRect.height * 0.50,
        ),
        Paint()..color = const Color(0xFFFF88B5),
      );
      canvas.restore();
    } else if (isJoyful || heartBlend > 0.12 || fireBlend > 0.12) {
      final extraSmile = 1.0 + heartBlend * 0.18 + fireBlend * 0.24;
      final smilePath = Path()
        ..moveTo(p.offset.dx - w * 0.95 * extraSmile, p.offset.dy - h * 0.15)
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + h * 1.45 * extraSmile,
          p.offset.dx + w * 0.95 * extraSmile,
          p.offset.dy - h * 0.15,
        )
        ..quadraticBezierTo(
          p.offset.dx,
          p.offset.dy + h * 0.10,
          p.offset.dx - w * 0.95 * extraSmile,
          p.offset.dy - h * 0.15,
        )
        ..close();

      canvas.drawPath(smilePath, Paint()..color = palette.featureInk);

      canvas.save();
      canvas.clipPath(smilePath);
      canvas.drawOval(
        Rect.fromCenter(
          center: p.offset.translate(0, h * 0.62 * extraSmile),
          width: w * 0.95 * extraSmile,
          height: h * 0.72 * extraSmile,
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
        case _ParticleKind.dollar:
          _drawParticleDollar(canvas, s * 0.55, p.color.withValues(alpha: opacity));
      }
      canvas.restore();
    }
  }

  void _drawParticleDollar(Canvas canvas, double s, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.34).clamp(1.6, 3.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawLine(Offset(0, -s * 1.15), Offset(0, s * 1.15), paint);
    final path = Path()
      ..moveTo(s * 0.52, -s * 0.46)
      ..cubicTo(s * 0.42, -s * 0.92, -s * 0.58, -s * 0.92, -s * 0.52, -s * 0.32)
      ..cubicTo(-s * 0.48, s * 0.10, s * 0.58, -s * 0.04, s * 0.54, s * 0.40)
      ..cubicTo(s * 0.50, s * 0.94, -s * 0.46, s * 0.94, -s * 0.56, s * 0.46);
    canvas.drawPath(path, paint);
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
