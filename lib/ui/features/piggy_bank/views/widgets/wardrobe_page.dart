import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/pig_customization.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../../../core/widgets/cozy_dialog_components.dart';
import '../../view_models/pocket_pig_view_model.dart';
import 'piggy_bank_3d.dart';

/// Dedicated full-page Wardrobe tab ("แต่งตัว") combining a live interactive
/// 3D piggy showcase, free pastel piggy bank colors (no points required),
/// unlockable special metallic skins (Silver 10k / Gold 100k), headwear,
/// and eyewear selectors.
class WardrobePage extends StatefulWidget {
  const WardrobePage({
    super.key,
    required this.viewModel,
    required this.bottomClearance,
  });

  final PocketPigViewModel viewModel;
  final double bottomClearance;

  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  final GlobalKey _previewSlotKey = GlobalKey();
  AccessoryStyle? _selectedStyleFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (BuildContext context, Widget? child) {
        final vm = widget.viewModel;
        final current = vm.customization;
        final unlockTotal = vm.unlockProgressAmount;
        final freePastels = PigSkin.freePastelSkins;
        final specialSkins = PigSkin.specialUnlockSkins;
        final filteredHeadwear = PigHeadwear.values.where((PigHeadwear h) {
          if (_selectedStyleFilter == null || h == PigHeadwear.none) {
            return true;
          }
          return h.style == _selectedStyleFilter;
        }).toList(growable: false);
        final filteredEyewear = PigEyewear.values.where((PigEyewear e) {
          if (_selectedStyleFilter == null || e == PigEyewear.none) {
            return true;
          }
          return e.style == _selectedStyleFilter;
        }).toList(growable: false);

        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final previewPigSize = math
                .min(constraints.maxWidth * 0.42, 188.0)
                .clamp(140.0, 188.0);

            return SingleChildScrollView(
              key: const Key('wardrobe_page_scroll'),
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(0, 8, 0, widget.bottomClearance),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. Live Interactive 3D Piggy Wardrobe Showcase
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          Colors.white.withValues(alpha: 0.92),
                          PocketPigColors.surfaceTint.withValues(alpha: 0.90),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: PocketPigColors.borderSoftPink,
                        width: 1.4,
                      ),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: PocketPigColors.pinkShadow,
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'แต่งตัว • ${vm.currentJar.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                      color: PocketPigColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'ยอดปลดล็อกสะสม ${formatBaht(unlockTotal)} (ไม่ลดเมื่อแคะกระปุก)',
                                    key: const Key('wardrobe_unlock_total_text'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: PocketPigColors.moneyGreenDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: PocketPigColors.moneyGreenSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: PocketPigColors.moneyGreen.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Text(
                                'ปลดล็อก ${vm.unlockedExtrasCount}/${vm.totalUnlockableExtrasCount}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: PocketPigColors.moneyGreenDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: PiggyBank3D(
                            key: const Key('wardrobe_preview_piggy_3d'),
                            size: previewPigSize,
                            mood: vm.mood,
                            customization: vm.customization,
                            targetYaw: 0.08,
                            targetPitch: -0.04,
                            celebrationVersion: vm.celebrationVersion,
                            petVersion: vm.petVersion,
                            slotAnchorKey: _previewSlotKey,
                            lastDepositedItem: vm.lastDepositedItem,
                            cheerMessage: vm.cheerMessage,
                            fullnessRatio: vm.goalProgress,
                            onTapPig: vm.petPig,
                            onStretchReleased: vm.onPigStretchReleased,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. Free Pastel Piggy Bank Colors (No Points Required!)
                  const _WardrobeSectionTitle(
                    title: 'สีพาสเทล (ฟรี ไม่ใช้แต้ม)',
                    subtitle: 'เปลี่ยนสีได้ทันที 9 โทนพาสเทล',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: freePastels
                        .map((PigSkin skin) {
                          final selected = current.skin == skin;
                          return _PastelSwatchPill(
                            key: Key(skin.id),
                            skin: skin,
                            selected: selected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              vm.selectSkin(skin);
                            },
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // 3. Special Unlockable Metallic Skins (Silver 10k / Gold 100k)
                  const _WardrobeSectionTitle(
                    title: 'สีกระปุกหมูพิเศษ',
                    subtitle: 'ปลดล็อกจากยอดฝากสะสม',
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: specialSkins
                        .map((PigSkin skin) {
                          final unlocked = vm.isSkinUnlocked(skin);
                          final selected = current.skin == skin;
                          final remaining = (skin.unlockAmount - unlockTotal)
                              .clamp(0, skin.unlockAmount);

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: skin == specialSkins.last ? 0 : 10,
                              ),
                              child: _WardrobeSkinCard(
                                key: Key(skin.id),
                                skin: skin,
                                unlocked: unlocked,
                                selected: selected,
                                remainingAmount: remaining,
                                onTap: unlocked
                                    ? () {
                                        HapticFeedback.selectionClick();
                                        vm.selectSkin(skin);
                                      }
                                    : null,
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // 4. Style Filter Bar for Accessories (All / Cute / Cool / Fantasy)
                  const _WardrobeSectionTitle(
                    title: 'เลือกสไตล์ของแต่งตัว',
                    subtitle: 'น่ารัก • เท่ • แฟนตาซี',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      CozySelectPill(
                        pillKey: const Key('wardrobe_filter_all'),
                        emoji: '🎨',
                        label: 'ทั้งหมด',
                        selected: _selectedStyleFilter == null,
                        onTap: () =>
                            setState(() => _selectedStyleFilter = null),
                      ),
                      for (final style in AccessoryStyle.values)
                        CozySelectPill(
                          pillKey: Key('wardrobe_filter_${style.id}'),
                          emoji: style.emoji,
                          label: style.label,
                          selected: _selectedStyleFilter == style,
                          selectedGradient: switch (style) {
                            AccessoryStyle.cute => const <Color>[
                              Color(0xFFFF8EC0),
                              PocketPigColors.pinkPrimary,
                            ],
                            AccessoryStyle.cool => const <Color>[
                              Color(0xFF56B8FF),
                              Color(0xFF2B7CE9),
                            ],
                            AccessoryStyle.fantasy => const <Color>[
                              Color(0xFFA78BFA),
                              Color(0xFF7C3AED),
                            ],
                          },
                          onTap: () =>
                              setState(() => _selectedStyleFilter = style),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 5. Headwear (10 Styles + None)
                  _WardrobeSectionTitle(
                    title: 'ของตกแต่งหัว',
                    subtitle:
                        '${PigHeadwear.values.length - 1} แบบ • ปลดล็อก ${PigHeadwear.values.where((PigHeadwear h) => h != PigHeadwear.none && vm.isHeadwearUnlocked(h)).length}/${PigHeadwear.values.length - 1}',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: filteredHeadwear
                        .map((PigHeadwear headwear) {
                          final unlocked = vm.isHeadwearUnlocked(headwear);
                          final selected = current.headwear == headwear;
                          return _WardrobeAccessoryChip(
                            key: Key(headwear.id),
                            emoji: headwear.badgeEmoji,
                            label: headwear.label,
                            style: headwear.style,
                            unlockAmount: headwear.unlockAmount,
                            unlocked: unlocked,
                            selected: selected,
                            onTap: unlocked
                                ? () {
                                    HapticFeedback.selectionClick();
                                    vm.selectHeadwear(headwear);
                                  }
                                : null,
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // 6. Eyewear (10 Styles + None)
                  _WardrobeSectionTitle(
                    title: 'แว่นตา',
                    subtitle:
                        '${PigEyewear.values.length - 1} แบบ • ปลดล็อก ${PigEyewear.values.where((PigEyewear e) => e != PigEyewear.none && vm.isEyewearUnlocked(e)).length}/${PigEyewear.values.length - 1}',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: filteredEyewear
                        .map((PigEyewear eyewear) {
                          final unlocked = vm.isEyewearUnlocked(eyewear);
                          final selected = current.eyewear == eyewear;
                          return _WardrobeAccessoryChip(
                            key: Key(eyewear.id),
                            emoji: eyewear.badgeEmoji,
                            label: eyewear.label,
                            style: eyewear.style,
                            unlockAmount: eyewear.unlockAmount,
                            unlocked: unlocked,
                            selected: selected,
                            onTap: unlocked
                                ? () {
                                    HapticFeedback.selectionClick();
                                    vm.selectEyewear(eyewear);
                                  }
                                : null,
                          );
                        })
                        .toList(growable: false),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PastelSwatchPill extends StatelessWidget {
  const _PastelSwatchPill({
    super.key,
    required this.skin,
    required this.selected,
    required this.onTap,
  });

  final PigSkin skin;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? PocketPigColors.surfaceTint
          : PocketPigColors.surfaceGlass,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? PocketPigColors.pinkPrimary
                  : PocketPigColors.borderSoftPink,
              width: selected ? 2.1 : 1.3,
            ),
            boxShadow: selected
                ? const <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.pinkShadow,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.35),
                        colors: <Color>[
                          skin.swatchLight,
                          skin.swatchMid,
                          skin.swatchDark,
                        ],
                      ),
                      border: Border.all(color: Colors.white, width: 1.8),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: skin.swatchDark.withValues(alpha: 0.28),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                ],
              ),
              const SizedBox(width: 7),
              Text(
                skin.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  color: PocketPigColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WardrobeSectionTitle extends StatelessWidget {
  const _WardrobeSectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: PocketPigColors.textPrimary,
            ),
          ),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: PocketPigColors.textMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WardrobeSkinCard extends StatelessWidget {
  const _WardrobeSkinCard({
    super.key,
    required this.skin,
    required this.unlocked,
    required this.selected,
    required this.remainingAmount,
    required this.onTap,
  });

  final PigSkin skin;
  final bool unlocked;
  final bool selected;
  final int remainingAmount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? PocketPigColors.pinkPrimary
        : (unlocked
              ? PocketPigColors.borderSoftPink
              : PocketPigColors.borderSoftPink.withValues(alpha: 0.55));

    return Opacity(
      opacity: unlocked ? 1.0 : 0.72,
      child: Material(
        color: selected
            ? PocketPigColors.surfaceTint
            : PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: borderColor,
                width: selected ? 2.2 : 1.3,
              ),
              boxShadow: selected
                  ? const <BoxShadow>[
                      BoxShadow(
                        color: PocketPigColors.pinkShadow,
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.32, -0.35),
                          colors: <Color>[
                            skin.swatchLight,
                            skin.swatchMid,
                            skin.swatchDark,
                          ],
                        ),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: skin.swatchDark.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 22,
                          height: 15,
                          decoration: BoxDecoration(
                            color: skin.swatchLight.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              _dot(skin.swatchDark),
                              const SizedBox(width: 4),
                              _dot(skin.swatchDark),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!unlocked)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: PocketPigColors.textPrimary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      )
                    else if (selected)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: PocketPigColors.moneyGreen,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  skin.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  unlocked ? 'ปลดล็อกแล้ว' : 'ครบ ${formatBaht(skin.unlockAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: unlocked
                        ? PocketPigColors.moneyGreenDark
                        : PocketPigColors.textMuted,
                  ),
                ),
                if (!unlocked && remainingAmount > 0) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'อีก ${formatBaht(remainingAmount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: PocketPigColors.pinkDeep,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 3.5,
      height: 6,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _WardrobeAccessoryChip extends StatelessWidget {
  const _WardrobeAccessoryChip({
    super.key,
    required this.emoji,
    required this.label,
    this.style,
    required this.unlockAmount,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final AccessoryStyle? style;
  final int unlockAmount;
  final bool unlocked;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1.0 : 0.65,
      child: Material(
        color: selected
            ? PocketPigColors.pinkPrimary
            : PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? PocketPigColors.pinkPrimary
                    : PocketPigColors.borderSoftPink,
                width: selected ? 2.0 : 1.3,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  emoji,
                  style: TextStyle(
                    fontSize: 17,
                    color: selected ? Colors.white : PocketPigColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                    if (unlockAmount > 0 || style != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (style != null) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5.5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : style!.pillBackground,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                style!.label,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? Colors.white
                                      : style!.pillForeground,
                                ),
                              ),
                            ),
                            if (unlockAmount > 0) const SizedBox(width: 5),
                          ],
                          if (unlockAmount > 0) ...<Widget>[
                            if (!unlocked) ...<Widget>[
                              Icon(
                                Icons.lock_rounded,
                                size: 10.5,
                                color: selected
                                    ? Colors.white70
                                    : PocketPigColors.textMuted,
                              ),
                              const SizedBox(width: 2.5),
                            ],
                            Text(
                              unlocked ? 'ปลดล็อกแล้ว' : formatBaht(unlockAmount),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.90)
                                    : (unlocked
                                          ? PocketPigColors.moneyGreenDark
                                          : PocketPigColors.textMuted),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
