import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/pig_customization.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../view_models/pocket_pig_view_model.dart';

/// Rounded minimalist wardrobe bottom sheet for switching unlocked piggy
/// skins (Pink, Silver at ฿10,000, Gold at ฿100,000) and cute accessories.
class WardrobeSheet extends StatelessWidget {
  const WardrobeSheet({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (BuildContext context, Widget? child) {
        final current = viewModel.customization;
        final total = viewModel.unlockProgressAmount;

        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.82,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Rounded drag handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: PocketPigColors.borderSoftPink,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header + unlock counter pill
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'แต่งตัวน้องหมู',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: PocketPigColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'สะสมเงินออมเพื่อปลดล็อกของตกแต่งและกระปุกพิเศษ',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: PocketPigColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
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
                          'ปลดล็อก ${viewModel.unlockedExtrasCount}/${viewModel.totalUnlockableExtrasCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: PocketPigColors.moneyGreenDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Section 1: Piggy Bank Skins (Pink / Silver / Gold)
                  const _SectionTitle(title: 'สีกระปุกหมูพิเศษ'),
                  const SizedBox(height: 10),
                  Row(
                    children: PigSkin.specialUnlockSkins
                        .map((PigSkin skin) {
                          final unlocked = viewModel.isSkinUnlocked(skin);
                          final selected = current.skin == skin;
                          final remaining = (skin.unlockAmount - total).clamp(
                            0,
                            skin.unlockAmount,
                          );

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: skin == PigSkin.gold ? 0 : 10,
                              ),
                              child: _SkinCard(
                                key: Key(skin.id),
                                skin: skin,
                                unlocked: unlocked,
                                selected: selected,
                                remainingAmount: remaining,
                                onTap: unlocked
                                    ? () => viewModel.selectSkin(skin)
                                    : null,
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // Section 2: Headwear (Flower, Ribbon, Mini Crown)
                  const _SectionTitle(title: 'ของตกแต่งหัว'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: PigHeadwear.values
                        .map((PigHeadwear headwear) {
                          final unlocked =
                              viewModel.isHeadwearUnlocked(headwear);
                          final selected = current.headwear == headwear;
                          return _AccessoryChip(
                            key: Key(headwear.id),
                            emoji: headwear.badgeEmoji,
                            label: headwear.label,
                            unlockAmount: headwear.unlockAmount,
                            unlocked: unlocked,
                            selected: selected,
                            onTap: unlocked
                                ? () => viewModel.selectHeadwear(headwear)
                                : null,
                          );
                        })
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 18),

                  // Section 3: Eyewear (Cute Glasses, Sunglasses)
                  const _SectionTitle(title: 'แว่นตา'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: PigEyewear.values
                        .map((PigEyewear eyewear) {
                          final unlocked = viewModel.isEyewearUnlocked(eyewear);
                          final selected = current.eyewear == eyewear;
                          return _AccessoryChip(
                            key: Key(eyewear.id),
                            emoji: eyewear.badgeEmoji,
                            label: eyewear.label,
                            unlockAmount: eyewear.unlockAmount,
                            unlocked: unlocked,
                            selected: selected,
                            onTap: unlocked
                                ? () => viewModel.selectEyewear(eyewear)
                                : null,
                          );
                        })
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: PocketPigColors.textPrimary,
      ),
    );
  }
}

class _SkinCard extends StatelessWidget {
  const _SkinCard({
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
                    // 3D sculpted mini sphere swatch for the skin finish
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
                  skin.unlockAmount == 0
                      ? 'ปลดล็อกแล้ว'
                      : (unlocked
                            ? 'ปลดล็อกแล้ว'
                            : 'ครบ ${formatBaht(skin.unlockAmount)}'),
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

class _AccessoryChip extends StatelessWidget {
  const _AccessoryChip({
    super.key,
    required this.emoji,
    required this.label,
    required this.unlockAmount,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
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
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    fontSize: 16,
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
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                    if (unlockAmount > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (!unlocked) ...<Widget>[
                            Icon(
                              Icons.lock_rounded,
                              size: 11,
                              color: selected
                                  ? Colors.white70
                                  : PocketPigColors.textMuted,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            unlocked ? 'ปลดล็อกแล้ว' : formatBaht(unlockAmount),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.90)
                                  : (unlocked
                                        ? PocketPigColors.moneyGreenDark
                                        : PocketPigColors.textMuted),
                            ),
                          ),
                        ],
                      ),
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
