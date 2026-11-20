import 'package:material_ui/material_ui.dart';

/// Unlockable 3D piggy bank body finishes.
enum PigSkin {
  pink(
    id: 'skin_pink',
    label: 'หมูชมพู',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFD8E9),
    swatchMid: Color(0xFFF682B4),
    swatchDark: Color(0xFFD64F8A),
  ),
  silver(
    id: 'skin_silver',
    label: 'หมูสีเงิน',
    unlockAmount: 10000,
    swatchLight: Color(0xFFFFFFFF),
    swatchMid: Color(0xFFC9D5E4),
    swatchDark: Color(0xFF8393A8),
  ),
  gold(
    id: 'skin_gold',
    label: 'หมูสีทอง',
    unlockAmount: 100000,
    swatchLight: Color(0xFFFFFAE0),
    swatchMid: Color(0xFFFFD45A),
    swatchDark: Color(0xFFC98512),
  );

  const PigSkin({
    required this.id,
    required this.label,
    required this.unlockAmount,
    required this.swatchLight,
    required this.swatchMid,
    required this.swatchDark,
  });

  final String id;
  final String label;
  final int unlockAmount;
  final Color swatchLight;
  final Color swatchMid;
  final Color swatchDark;
}

/// Unlockable cute headwear accessories worn on the 3D piggy bank.
enum PigHeadwear {
  none(
    id: 'head_none',
    label: 'ไม่ใส่',
    unlockAmount: 0,
    badgeEmoji: '✕',
  ),
  flower(
    id: 'head_flower',
    label: 'ดอกไม้',
    unlockAmount: 100,
    badgeEmoji: '🌸',
  ),
  ribbon(
    id: 'head_ribbon',
    label: 'โบว์น่ารัก',
    unlockAmount: 500,
    badgeEmoji: '🎀',
  ),
  crown(
    id: 'head_crown',
    label: 'มงกุฎจิ๋ว',
    unlockAmount: 5000,
    badgeEmoji: '👑',
  );

  const PigHeadwear({
    required this.id,
    required this.label,
    required this.unlockAmount,
    required this.badgeEmoji,
  });

  final String id;
  final String label;
  final int unlockAmount;
  final String badgeEmoji;
}

/// Unlockable eyewear accessories worn on the 3D piggy bank.
enum PigEyewear {
  none(
    id: 'eye_none',
    label: 'ไม่ใส่',
    unlockAmount: 0,
    badgeEmoji: '✕',
  ),
  cuteGlasses(
    id: 'eye_cute_glasses',
    label: 'แว่นน่ารัก',
    unlockAmount: 300,
    badgeEmoji: '👓',
  ),
  sunglasses(
    id: 'eye_sunglasses',
    label: 'แว่นกันแดด',
    unlockAmount: 1000,
    badgeEmoji: '🕶️',
  );

  const PigEyewear({
    required this.id,
    required this.label,
    required this.unlockAmount,
    required this.badgeEmoji,
  });

  final String id;
  final String label;
  final int unlockAmount;
  final String badgeEmoji;
}

/// Immutable customization state currently equipped on the 3D piggy bank.
@immutable
class PigCustomization {
  const PigCustomization({
    this.skin = PigSkin.pink,
    this.headwear = PigHeadwear.none,
    this.eyewear = PigEyewear.none,
  });

  final PigSkin skin;
  final PigHeadwear headwear;
  final PigEyewear eyewear;

  PigCustomization copyWith({
    PigSkin? skin,
    PigHeadwear? headwear,
    PigEyewear? eyewear,
  }) {
    return PigCustomization(
      skin: skin ?? this.skin,
      headwear: headwear ?? this.headwear,
      eyewear: eyewear ?? this.eyewear,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PigCustomization &&
            other.skin == skin &&
            other.headwear == headwear &&
            other.eyewear == eyewear);
  }

  @override
  int get hashCode => Object.hash(skin, headwear, eyewear);
}
