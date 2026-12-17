import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/pocket_pig_theme.dart';

/// Plush, rounded "Cute & Cozy" modal shell replacing plain Material
/// [AlertDialog]s across Pocket Pig. Features a warm milk-to-blush gradient,
/// crisp white inner rim, soft rosy drop shadow, glossy icon header, and
/// pill-shaped bottom action bar.
class CozyModalShell extends StatelessWidget {
  const CozyModalShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.headerBadge,
    required this.content,
    required this.actions,
    this.maxWidth = 420,
  });

  final String title;
  final String? subtitle;
  final Widget headerBadge;
  final Widget content;
  final Widget actions;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: screenH * 0.86,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Color(0xFFFFFDFB),
                Color(0xFFFFF5F9),
                Color(0xFFFFECF4),
              ],
              stops: <double>[0.0, 0.52, 1.0],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.96),
              width: 2.2,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFF4A1D33).withValues(alpha: 0.14),
                blurRadius: 34,
                spreadRadius: -4,
                offset: const Offset(0, 18),
              ),
              BoxShadow(
                color: PocketPigColors.pinkPrimary.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Cozy Header with glossy orb badge + soft close button
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 14, 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        Colors.white.withValues(alpha: 0.85),
                        const Color(0xFFFFF0F6).withValues(alpha: 0.65),
                      ],
                    ),
                    border: const Border(
                      bottom: BorderSide(
                        color: Color(0xFFFCE2EE),
                        width: 1.1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      headerBadge,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                                color: PocketPigColors.textPrimary,
                              ),
                            ),
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: PocketPigColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: Colors.white.withValues(alpha: 0.86),
                        shape: const CircleBorder(
                          side: BorderSide(
                            color: Color(0xFFF8D6E6),
                            width: 1.2,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: PocketPigColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable cozy content area
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: content,
                  ),
                ),

                // Cozy pill-button footer
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.64),
                    border: const Border(
                      top: BorderSide(color: Color(0xFFFCE2EE), width: 1.1),
                    ),
                  ),
                  child: actions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Glossy 3D-shaded circular badge for cozy modal headers.
class CozyHeaderOrb extends StatelessWidget {
  const CozyHeaderOrb({
    super.key,
    required this.emoji,
    this.colors = const <Color>[
      Color(0xFFFFD6E8),
      Color(0xFFFF96C2),
      Color(0xFFF26DA4),
    ],
  });

  final String emoji;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.32, -0.35),
          colors: colors,
        ),
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.last.withValues(alpha: 0.30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(emoji, style: const TextStyle(fontSize: 21)),
      ),
    );
  }
}

/// Soft creamy inner section card grouping related cozy form controls.
class CozyFormSection extends StatelessWidget {
  const CozyFormSection({
    super.key,
    required this.title,
    this.emoji,
    this.trailing,
    required this.child,
  });

  final String title;
  final String? emoji;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF9DAE8),
          width: 1.2,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: PocketPigColors.pinkPrimary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (emoji != null) ...<Widget>[
                Text(emoji!, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Plush, super-rounded cozy text field with animated soft pink focus glow
/// and warm cream-white interior (replacing plain Material outline boxes).
class CozyTextField extends StatefulWidget {
  const CozyTextField({
    super.key,
    required this.fieldKey,
    required this.controller,
    this.hintText,
    this.prefixText,
    this.prefixColor = PocketPigColors.pinkDeep,
    this.leadingIcon,
    this.errorText,
    this.autofocus = false,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.accentColor = PocketPigColors.pinkPrimary,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String? hintText;
  final String? prefixText;
  final Color prefixColor;
  final IconData? leadingIcon;
  final String? errorText;
  final bool autofocus;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Color accentColor;

  @override
  State<CozyTextField> createState() => _CozyTextFieldState();
}

class _CozyTextFieldState extends State<CozyTextField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted && _focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? const Color(0xFFE0484D)
        : (_focused ? widget.accentColor : const Color(0xFFF5D3E3));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: _focused ? Colors.white : const Color(0xFFFFF8FB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
              width: _focused || hasError ? 1.8 : 1.3,
            ),
            boxShadow: _focused
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.accentColor.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : <BoxShadow>[
                    BoxShadow(
                      color: const Color(0xFFD64F8A).withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            children: <Widget>[
              if (widget.leadingIcon != null) ...<Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.leadingIcon,
                    size: 16,
                    color: widget.accentColor,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (widget.prefixText != null) ...<Widget>[
                Text(
                  widget.prefixText!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: widget.prefixColor,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: TextField(
                  key: widget.fieldKey,
                  controller: widget.controller,
                  focusNode: _focusNode,
                  autofocus: widget.autofocus,
                  maxLength: widget.maxLength,
                  keyboardType: widget.keyboardType,
                  inputFormatters: widget.inputFormatters,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: PocketPigColors.textMuted,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 5),
            child: Text(
              widget.errorText!,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD93B42),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tactile, soft full-pill selectable chip with cozy pastel gradient when
/// selected (replaces plain square Material [ChoiceChip]/[ActionChip]).
class CozySelectPill extends StatefulWidget {
  const CozySelectPill({
    super.key,
    this.pillKey,
    required this.label,
    this.emoji,
    this.icon,
    required this.selected,
    required this.onTap,
    this.selectedGradient = const <Color>[
      Color(0xFFFF8EC0),
      PocketPigColors.pinkPrimary,
    ],
    this.unselectedFill = const Color(0xFFFFF8FB),
    this.unselectedBorder = const Color(0xFFF6D5E5),
  });

  final Key? pillKey;
  final String label;
  final String? emoji;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final List<Color> selectedGradient;
  final Color unselectedFill;
  final Color unselectedBorder;

  @override
  State<CozySelectPill> createState() => _CozySelectPillState();
}

class _CozySelectPillState extends State<CozySelectPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: widget.pillKey,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.94 : (widget.selected ? 1.02 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: widget.selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: widget.selectedGradient,
                    )
                  : null,
              color: widget.selected ? null : widget.unselectedFill,
              border: Border.all(
                color: widget.selected
                    ? Colors.white.withValues(alpha: 0.75)
                    : widget.unselectedBorder,
                width: widget.selected ? 1.4 : 1.2,
              ),
              boxShadow: widget.selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: widget.selectedGradient.last.withValues(
                          alpha: 0.30,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFFD64F8A).withValues(alpha: 0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (widget.emoji != null) ...<Widget>[
                  Text(widget.emoji!, style: const TextStyle(fontSize: 13.5)),
                  const SizedBox(width: 6),
                ] else if (widget.icon != null) ...<Widget>[
                  Icon(
                    widget.icon,
                    size: 14.5,
                    color: widget.selected
                        ? Colors.white
                        : PocketPigColors.pinkDeep,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          widget.selected ? FontWeight.w800 : FontWeight.w700,
                      letterSpacing: -0.1,
                      color: widget.selected
                          ? Colors.white
                          : PocketPigColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Plush gradient primary CTA button matching Pocket Pig's cozy 3D aesthetic.
class CozyPrimaryButton extends StatefulWidget {
  const CozyPrimaryButton({
    super.key,
    this.buttonKey,
    required this.label,
    required this.onTap,
    this.gradient = const <Color>[
      Color(0xFFFF8BBC),
      PocketPigColors.pinkPrimary,
    ],
  });

  final Key? buttonKey;
  final String label;
  final VoidCallback onTap;
  final List<Color> gradient;

  @override
  State<CozyPrimaryButton> createState() => _CozyPrimaryButtonState();
}

class _CozyPrimaryButtonState extends State<CozyPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        key: widget.buttonKey,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.gradient,
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1.4,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: widget.gradient.last.withValues(alpha: 0.34),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft creamy secondary pill button for canceling or going back in cozy dialogs.
class CozySecondaryButton extends StatelessWidget {
  const CozySecondaryButton({
    super.key,
    this.buttonKey,
    required this.label,
    required this.onTap,
    this.textColor = PocketPigColors.textSecondary,
    this.borderColor = const Color(0xFFF4CFE0),
    this.fillColor = Colors.white,
  });

  final Key? buttonKey;
  final String label;
  final VoidCallback onTap;
  final Color textColor;
  final Color borderColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor, width: 1.3),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
