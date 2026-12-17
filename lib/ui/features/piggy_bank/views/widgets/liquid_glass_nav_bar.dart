import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

/// Descriptor for a single item in the floating [LiquidGlassNavBar].
@immutable
class LiquidGlassNavItem {
  const LiquidGlassNavItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.showBadge = false,
    this.badgeColor = PocketPigColors.coinYellow,
  });

  final Key key;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool showBadge;
  final Color badgeColor;
}

/// Floating Apple Liquid Glass-inspired capsule bottom navigation bar with
/// backdrop refraction blur, specular glass bezel highlight, and a smooth
/// gliding active pill indicator.
class LiquidGlassNavBar extends StatelessWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<LiquidGlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const double barHeight = 66.0;

  @override
  Widget build(BuildContext context) {
    final count = items.length;
    final clampedIndex = selectedIndex.clamp(0, count - 1);
    final alignX = count > 1 ? -1.0 + (2.0 * clampedIndex / (count - 1)) : 0.0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF4A1D33).withValues(alpha: 0.13),
                  blurRadius: 28,
                  spreadRadius: -2,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: PocketPigColors.pinkPrimary.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: SizedBox(
                  height: barHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      // Translucent liquid glass body fill
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.76),
                              const Color(0xFFFFF4F9).withValues(alpha: 0.54),
                              Colors.white.withValues(alpha: 0.64),
                            ],
                            stops: const <double>[0.0, 0.52, 1.0],
                          ),
                        ),
                      ),

                      // Gliding frosted lens pill behind the active tab
                      Padding(
                        padding: const EdgeInsets.all(5),
                        child: AnimatedAlign(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment(alignX, 0),
                          child: FractionallySizedBox(
                            widthFactor: 1.0 / count,
                            heightFactor: 1.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: <Color>[
                                    Colors.white.withValues(alpha: 0.90),
                                    const Color(0xFFFFE5F0).withValues(
                                      alpha: 0.78,
                                    ),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  width: 1.2,
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: PocketPigColors.pinkPrimary
                                        .withValues(alpha: 0.16),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Interactive tab buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Row(
                          children: List<Widget>.generate(count, (int index) {
                            final item = items[index];
                            final isSelected = index == clampedIndex;
                            return Expanded(
                              child: _LiquidNavTabButton(
                                item: item,
                                isSelected: isSelected,
                                onTap: () {
                                  if (!isSelected) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onSelect(index);
                                },
                              ),
                            );
                          }),
                        ),
                      ),

                      // Specular curved glass rim refraction overlay
                      const IgnorePointer(
                        child: CustomPaint(
                          painter: _LiquidGlassRimPainter(),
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

class _LiquidNavTabButton extends StatefulWidget {
  const _LiquidNavTabButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final LiquidGlassNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_LiquidNavTabButton> createState() => _LiquidNavTabButtonState();
}

class _LiquidNavTabButtonState extends State<_LiquidNavTabButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final activeColor = PocketPigColors.pinkDeep;
    final inactiveColor = PocketPigColors.textPrimary.withValues(alpha: 0.72);
    final iconColor = widget.isSelected ? activeColor : inactiveColor;
    final labelColor =
        widget.isSelected ? PocketPigColors.textPrimary : inactiveColor;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: widget.item.key,
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _isPressed ? 0.92 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      AnimatedScale(
                        scale: widget.isSelected ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          widget.isSelected
                              ? widget.item.activeIcon
                              : widget.item.icon,
                          size: 23,
                          color: iconColor,
                        ),
                      ),
                      if (widget.item.showBadge)
                        Positioned(
                          top: -2,
                          right: -6,
                          child: Container(
                            key: const Key('nav_badge_dot'),
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: widget.item.badgeColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: widget.item.badgeColor.withValues(
                                    alpha: 0.55,
                                  ),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: widget.isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          letterSpacing: -0.1,
                          color: labelColor,
                        ),
                        child: Text(widget.item.label, maxLines: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the luminous curved liquid-glass bevel rim and subtle top specular
/// reflection characteristic of floating frosted glass bars.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = size.height / 2;
    final outerRRect = RRect.fromRectAndRadius(
      rect.deflate(0.8),
      Radius.circular(radius),
    );

    // Outer specular glass rim: bright pure white at top, pearlescent rose at bottom
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Colors.white.withValues(alpha: 0.96),
          const Color(0xFFFFD8EA).withValues(alpha: 0.58),
          Colors.white.withValues(alpha: 0.82),
        ],
        stops: const <double>[0.0, 0.54, 1.0],
      ).createShader(rect);
    canvas.drawRRect(outerRRect, rimPaint);

    // Subtle inner top sheen band for optical glass depth
    final innerRect = rect.deflate(2.4);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(innerRect.height / 2),
    );
    final sheenPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.45],
      ).createShader(innerRect);
    canvas.drawRRect(innerRRect, sheenPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) => false;
}
