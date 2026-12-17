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
    final actionSize = isCompact ? 44.0 : 48.0;

    return Row(
      children: <Widget>[
        // Cute rounded Pocket Pig brand pill
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 11 : 16,
                vertical: isCompact ? 8 : 10,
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _MiniSnoutBadge(isCompact: isCompact),
                  SizedBox(width: isCompact ? 6 : 7),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Pocket Pig',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: isCompact ? 14 : 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: isCompact ? 6 : 10),

        // Live animated total savings pill with crisp green savings indicator
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 18,
            vertical: isCompact ? 8 : 10,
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: isCompact ? 8 : 9,
                height: isCompact ? 8 : 9,
                decoration: BoxDecoration(
                  color: PocketPigColors.moneyGreen,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.moneyGreen.withValues(alpha: 0.45),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              SizedBox(width: isCompact ? 6 : 7),
              if (!isCompact) ...<Widget>[
                const Text(
                  'ยอดออม',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: totalAmount.toDouble()),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double value, Widget? child) {
                  return Text(
                    formatBaht(value.round()),
                    key: const Key('total_savings_text'),
                    style: TextStyle(
                      fontSize: isCompact ? 14.5 : 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      color: PocketPigColors.textPrimary,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        SizedBox(width: isCompact ? 6 : 8),

        // Rounded Music toggle button
        _CircleHeaderButton(
          buttonKey: const Key('music_toggle_button'),
          size: actionSize,
          tooltip: isMusicEnabled ? 'ปิดเสียงเพลงพื้นหลัง' : 'เปิดเสียงเพลงพื้นหลัง',
          semanticLabel:
              isMusicEnabled ? 'ปิดเสียงเพลงพื้นหลัง' : 'เปิดเสียงเพลงพื้นหลัง',
          icon: isMusicEnabled
              ? Icons.music_note_rounded
              : Icons.music_off_rounded,
          iconColor: isMusicEnabled
              ? PocketPigColors.pinkPrimary
              : PocketPigColors.textMuted,
          backgroundColor: isMusicEnabled
              ? PocketPigColors.surfaceTint
              : PocketPigColors.surfaceGlass,
          onTap: () {
            HapticFeedback.selectionClick();
            onToggleMusic();
          },
        ),
      ],
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.buttonKey,
    required this.size,
    required this.tooltip,
    required this.semanticLabel,
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.backgroundColor = PocketPigColors.surfaceGlass,
  });

  final Key buttonKey;
  final double size;
  final String tooltip;
  final String semanticLabel;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: backgroundColor,
          shape: const CircleBorder(
            side: BorderSide(
              color: PocketPigColors.borderSoftPink,
              width: 1.5,
            ),
          ),
          elevation: 0,
          child: InkWell(
            key: buttonKey,
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(icon, color: iconColor, size: 21),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniSnoutBadge extends StatelessWidget {
  const _MiniSnoutBadge({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: isCompact ? 22 : 26,
      height: isCompact ? 17 : 20,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFB2D3), Color(0xFFF26DA4)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: PocketPigColors.pinkShadow,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          _nostril(),
          SizedBox(width: isCompact ? 3 : 4),
          _nostril(),
        ],
      ),
    );
  }

  Widget _nostril() {
    return Container(
      width: isCompact ? 3.2 : 3.8,
      height: isCompact ? 5.5 : 6.5,
      decoration: BoxDecoration(
        color: const Color(0xFF7D244D),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
