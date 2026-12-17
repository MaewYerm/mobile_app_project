import 'package:material_ui/material_ui.dart';

/// 3D piggy bank body finishes: free pastel colors inspired by the pastel
/// color chart plus special unlockable metallic finishes (Silver 10k, Gold 100k).
enum PigSkin {
  pink(
    id: 'skin_pink',
    label: 'ชมพูพาสเทล',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFD8E9),
    swatchMid: Color(0xFFF682B4),
    swatchDark: Color(0xFFD64F8A),
  ),
  milk(
    id: 'skin_milk',
    label: 'ขาวนม',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFFFFF),
    swatchMid: Color(0xFFF1F2F4),
    swatchDark: Color(0xFFC8CED6),
  ),
  peach(
    id: 'skin_peach',
    label: 'พีชคอรัล',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFDFD5),
    swatchMid: Color(0xFFF69987),
    swatchDark: Color(0xFFD66A58),
  ),
  apricot(
    id: 'skin_apricot',
    label: 'แอปริคอต',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFE7C7),
    swatchMid: Color(0xFFF7BC76),
    swatchDark: Color(0xFFD6893A),
  ),
  lemon(
    id: 'skin_lemon',
    label: 'เลมอนครีม',
    unlockAmount: 0,
    swatchLight: Color(0xFFFFFDD6),
    swatchMid: Color(0xFFF2EE94),
    swatchDark: Color(0xFFC9C34F),
  ),
  mint(
    id: 'skin_mint',
    label: 'มินต์พาสเทล',
    unlockAmount: 0,
    swatchLight: Color(0xFFD3FDE9),
    swatchMid: Color(0xFF8BF2C5),
    swatchDark: Color(0xFF47C490),
  ),
  aqua(
    id: 'skin_aqua',
    label: 'ฟ้าอควา',
    unlockAmount: 0,
    swatchLight: Color(0xFFCFF4F7),
    swatchMid: Color(0xFF5FBCC5),
    swatchDark: Color(0xFF358C97),
  ),
  lavender(
    id: 'skin_lavender',
    label: 'ลาเวนเดอร์',
    unlockAmount: 0,
    swatchLight: Color(0xFFF9D8FF),
    swatchMid: Color(0xFFE7A2F7),
    swatchDark: Color(0xFFBA6ACC),
  ),
  wisteria(
    id: 'skin_wisteria',
    label: 'ม่วงวิสทีเรีย',
    unlockAmount: 0,
    swatchLight: Color(0xFFE7DDF5),
    swatchMid: Color(0xFFA995C6),
    swatchDark: Color(0xFF79639A),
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

  bool get isSpecialUnlock => unlockAmount > 0;

  static List<PigSkin> get freePastelSkins =>
      values.where((PigSkin s) => !s.isSpecialUnlock).toList(growable: false);

  static List<PigSkin> get specialUnlockSkins =>
      values.where((PigSkin s) => s.isSpecialUnlock).toList(growable: false);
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

/// Immutable customization state currently equipped on a 3D piggy bank.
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
