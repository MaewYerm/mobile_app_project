import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

/// Minimalist rounded top bar displaying the Pocket Pig identity,
/// live animated current-jar total savings, and background music toggle.
/// Navigation to Savings Details and Wardrobe now lives in the floating
/// Liquid Glass bottom bar.
class SavingsHeader extends StatelessWidget {
  const SavingsHeader({
    super.key,
    required this.totalAmount,
    required this.isMusicEnabled,
    required this.isCompact,
    required this.onToggleMusic,
  });

  final int totalAmount;
  final bool isMusicEnabled;
  final bool isCompact;
  final VoidCallback onToggleMusic;

  @override
  Widget build(BuildContext context) {
    final actionSize = isCompact ? 44.0 : 52.0;

    return Row(
      children: <Widget>[
        // Pocket Pig brand logo
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: 'Pocket Pig',
              image: true,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: isCompact ? 44 : 52,
                ),
                child: Image.asset(
                  'assets/images/pocket_pig_logo.png',
                  key: const Key('pocket_pig_brand_logo'),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: isCompact ? 6 : 10),

        // Live animated total savings pill matching the Pocket Pig comic art style
        _ComicSavingsPill(
          totalAmount: totalAmount,
          isCompact: isCompact,
        ),
        SizedBox(width: isCompact ? 6 : 8),

        // Comic-styled circular Music toggle button matching Pocket Pig art
        _ComicMusicButton(
          buttonKey: const Key('music_toggle_button'),
          size: actionSize,
          isMusicEnabled: isMusicEnabled,
          tooltip: isMusicEnabled ? 'ปิดเสียงเพลงพื้นหลัง' : 'เปิดเสียงเพลงพื้นหลัง',
          semanticLabel:
              isMusicEnabled ? 'ปิดเสียงเพลงพื้นหลัง' : 'เปิดเสียงเพลงพื้นหลัง',
          onTap: () {
            HapticFeedback.selectionClick();
            onToggleMusic();
          },
        ),
      ],
    );
  }
}

class _ComicSavingsPill extends StatefulWidget {
  const _ComicSavingsPill({
    required this.totalAmount,
    required this.isCompact,
  });

  final int totalAmount;
  final bool isCompact;

  @override
  State<_ComicSavingsPill> createState() => _ComicSavingsPillState();
}

class _ComicSavingsPillState extends State<_ComicSavingsPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _fromAmount = 0;
  double _toAmount = 0;
  int _direction = 0;

  static const Color _comicPinkFill = Color(0xFFFFB2D0);
  static const Color _comicGainGlow = Color(0xFFFFEA75);
  static const Color _comicLossTint = Color(0xFFFF8BA4);
  static const Color _comicInk = Color(0xFF141114);

  static const List<Shadow> _comicTextShadows = <Shadow>[
    Shadow(color: _comicInk, offset: Offset(-1.15, -1.15)),
    Shadow(color: _comicInk, offset: Offset(1.15, -1.15)),
    Shadow(color: _comicInk, offset: Offset(-1.15, 1.15)),
    Shadow(color: _comicInk, offset: Offset(1.15, 1.15)),
    Shadow(color: _comicInk, offset: Offset(0, -1.25)),
    Shadow(color: _comicInk, offset: Offset(0, 1.25)),
    Shadow(color: _comicInk, offset: Offset(-1.25, 0)),
    Shadow(color: _comicInk, offset: Offset(1.25, 0)),
    // Hard solid comic offset shadow matching the Pocket Pig logo
    Shadow(color: _comicInk, offset: Offset(1.9, 2.3)),
  ];

  @override
  void initState() {
    super.initState();
    _fromAmount = widget.totalAmount.toDouble();
    _toAmount = widget.totalAmount.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: 1.0,
    );
  }

  double get _currentDisplayedAmount {
    final eased = Curves.easeOutQuart.transform(_controller.value);
    return _fromAmount + (_toAmount - _fromAmount) * eased;
  }

  @override
  void didUpdateWidget(covariant _ComicSavingsPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.totalAmount != oldWidget.totalAmount) {
      _fromAmount = _currentDisplayedAmount;
      _toAmount = widget.totalAmount.toDouble();
      _direction = widget.totalAmount > oldWidget.totalAmount ? 1 : -1;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = widget.isCompact;
    final pillHeight = isCompact ? 44.0 : 52.0;
    // Source frame is 514x156 px; match scale to logical height for crisp 9-slice.
    final frameScale = 156.0 / pillHeight;

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: pillHeight,
          maxHeight: pillHeight,
          minWidth: isCompact ? 96 : 140,
        ),
        child: DecoratedBox(
          key: const Key('comic_savings_pill'),
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('assets/images/savings_pill_frame.png'),
              centerSlice: const Rect.fromLTRB(110, 44, 404, 108),
              scale: frameScale,
              filterQuality: FilterQuality.high,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 12 : 15,
              0,
              isCompact ? 16 : 21,
              isCompact ? 3.5 : 4.5,
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) {
                final t = _controller.value;
                final isAnimating = _controller.isAnimating;
                final displayedValue = _currentDisplayedAmount.round();

                // Smooth spring-like pulse peaking smoothly around t ~ 0.35
                final pulse = isAnimating ? math.sin(t * math.pi) : 0.0;
                final coinTilt = isAnimating
                    ? math.sin(t * math.pi * 2.0) *
                        (1.0 - t) *
                        0.14 *
                        (_direction == 0 ? 1 : _direction)
                    : 0.0;
                final coinScale = 1.0 + pulse * 0.14;

                final numberScale = _direction >= 0
                    ? 1.0 + pulse * 0.11
                    : 1.0 - pulse * 0.05;
                final numberDy = _direction >= 0
                    ? -pulse * 2.2
                    : pulse * 1.6;
                final fillColor = Color.lerp(
                  _comicPinkFill,
                  _direction >= 0 ? _comicGainGlow : _comicLossTint,
                  pulse * 0.78,
                )!;

                return Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Transform.rotate(
                      angle: coinTilt,
                      child: Transform.scale(
                        scale: coinScale,
                        child: Image.asset(
                          'assets/images/savings_coin_icon.png',
                          key: const Key('savings_coin_icon'),
                          height: isCompact ? 24 : 30,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    SizedBox(width: isCompact ? 6 : 8),
                    if (!isCompact) ...<Widget>[
                      const Text(
                        'ยอดออม',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF3E1A2D),
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Transform.translate(
                      offset: Offset(0, numberDy),
                      child: Transform.scale(
                        scale: numberScale,
                        child: Text(
                          formatBaht(displayedValue),
                          key: const Key('total_savings_text'),
                          style: TextStyle(
                            fontSize: isCompact ? 15.5 : 19.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                            color: fillColor,
                            height: 1.05,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                            shadows: _comicTextShadows,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ComicMusicButton extends StatefulWidget {
  const _ComicMusicButton({
    required this.buttonKey,
    required this.size,
    required this.isMusicEnabled,
    required this.tooltip,
    required this.semanticLabel,
    required this.onTap,
  });

  final Key buttonKey;
  final double size;
  final bool isMusicEnabled;
  final String tooltip;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  State<_ComicMusicButton> createState() => _ComicMusicButtonState();
}

class _ComicMusicButtonState extends State<_ComicMusicButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final scale = _isPressed ? 0.90 : (_isHovered ? 1.06 : 1.0);

    return Semantics(
      button: true,
      toggled: widget.isMusicEnabled,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            key: widget.buttonKey,
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            onTap: widget.onTap,
            child: AnimatedScale(
              scale: scale,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutBack,
              child: TweenAnimationBuilder<double>(
                key: ValueKey<bool>(widget.isMusicEnabled),
                tween: Tween<double>(begin: 0.88, end: 1.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                builder: (BuildContext context, double popScale, Widget? child) {
                  return Transform.scale(scale: popScale, child: child);
                },
                child: Image.asset(
                  widget.isMusicEnabled
                      ? 'assets/images/music_button_on.png'
                      : 'assets/images/music_button_off.png',
                  key: ValueKey<String>(
                    widget.isMusicEnabled ? 'music_icon_on' : 'music_icon_off',
                  ),
                  width: widget.size,
                  height: widget.size,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
