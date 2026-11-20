import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import 'floating_money_item.dart';

/// Data model for a single active coin or banknote flying into the 3D piggy slot.
class FlyingMoneyDrop {
  FlyingMoneyDrop({
    required this.id,
    required this.item,
    required this.start,
    required this.slotTarget,
    required this.width,
    required this.height,
    required this.controller,
  });

  final int id;
  final MoneyItem item;
  final Offset start;
  final Offset slotTarget;
  final double width;
  final double height;
  final AnimationController controller;
}

/// Overlay layer rendering all currently flying coins and banknotes dropping
/// along a parabolic arc cleanly into the 3D piggy bank's top coin slot.
class FlyingMoneyOverlay extends StatelessWidget {
  const FlyingMoneyOverlay({super.key, required this.drops});

  final List<FlyingMoneyDrop> drops;

  @override
  Widget build(BuildContext context) {
    if (drops.isEmpty) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: drops
              .map(
                (FlyingMoneyDrop drop) => _SingleFlyingMoney(
                  key: ValueKey<int>(drop.id),
                  drop: drop,
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _SingleFlyingMoney extends StatelessWidget {
  const _SingleFlyingMoney({super.key, required this.drop});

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
