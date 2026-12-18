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

/// Visual style category for organizing wardrobe accessories.
enum AccessoryStyle {
  cute(
    id: 'style_cute',
    label: 'น่ารัก',
    emoji: '🌸',
    pillBackground: Color(0xFFFFEAF3),
    pillForeground: Color(0xFFD64F8A),
  ),
  cool(
    id: 'style_cool',
    label: 'เท่',
    emoji: '⚡',
    pillBackground: Color(0xFFE6F4FF),
    pillForeground: Color(0xFF1F6FA8),
  ),
  fantasy(
    id: 'style_fantasy',
    label: 'แฟนตาซี',
    emoji: '✨',
    pillBackground: Color(0xFFF3E8FF),
    pillForeground: Color(0xFF7C3AED),
  );

  const AccessoryStyle({
    required this.id,
    required this.label,
    required this.emoji,
    required this.pillBackground,
    required this.pillForeground,
  });

  final String id;
  final String label;
  final String emoji;
  final Color pillBackground;
  final Color pillForeground;
}

/// Unlockable headwear accessories worn on the 3D piggy bank (10 styles + none).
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
    style: AccessoryStyle.cute,
  ),
  sprout(
    id: 'head_sprout',
    label: 'ต้นอ่อน',
    unlockAmount: 200,
    badgeEmoji: '🌱',
    style: AccessoryStyle.cute,
  ),
  ribbon(
    id: 'head_ribbon',
    label: 'โบว์น่ารัก',
    unlockAmount: 500,
    badgeEmoji: '🎀',
    style: AccessoryStyle.cute,
  ),
  strawberryBeret(
    id: 'head_strawberry_beret',
    label: 'เบเรต์สตรอว์เบอร์รี',
    unlockAmount: 1200,
    badgeEmoji: '🍓',
    style: AccessoryStyle.cute,
  ),
  catHeadset(
    id: 'head_cat_headset',
    label: 'หูฟังแมว RGB',
    unlockAmount: 2000,
    badgeEmoji: '🎧',
    style: AccessoryStyle.cool,
  ),
  bucketHat(
    id: 'head_bucket_hat',
    label: 'หมวกบักเก็ตสตรีท',
    unlockAmount: 3000,
    badgeEmoji: '🧢',
    style: AccessoryStyle.cool,
  ),
  crown(
    id: 'head_crown',
    label: 'มงกุฎจิ๋ว',
    unlockAmount: 5000,
    badgeEmoji: '👑',
    style: AccessoryStyle.fantasy,
  ),
  wizardHat(
    id: 'head_wizard_hat',
    label: 'หมวกพ่อมดดวงดาว',
    unlockAmount: 8000,
    badgeEmoji: '🧙',
    style: AccessoryStyle.fantasy,
  ),
  devilHorns(
    id: 'head_devil_horns',
    label: 'เขาปีศาจจิ๋ว',
    unlockAmount: 12000,
    badgeEmoji: '😈',
    style: AccessoryStyle.cool,
  ),
  angelHalo(
    id: 'head_angel_halo',
    label: 'วงแหวนนางฟ้า',
    unlockAmount: 25000,
    badgeEmoji: '😇',
    style: AccessoryStyle.fantasy,
  );

  const PigHeadwear({
    required this.id,
    required this.label,
    required this.unlockAmount,
    required this.badgeEmoji,
    this.style,
  });

  final String id;
  final String label;
  final int unlockAmount;
  final String badgeEmoji;
  final AccessoryStyle? style;
}

/// Unlockable eyewear accessories worn on the 3D piggy bank (10 styles + none).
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
    style: AccessoryStyle.cute,
  ),
  heartGlasses(
    id: 'eye_heart_glasses',
    label: 'แว่นหัวใจ',
    unlockAmount: 600,
    badgeEmoji: '💖',
    style: AccessoryStyle.cute,
  ),
  sunglasses(
    id: 'eye_sunglasses',
    label: 'แว่นกันแดด',
    unlockAmount: 1000,
    badgeEmoji: '🕶️',
    style: AccessoryStyle.cool,
  ),
  starShades(
    id: 'eye_star_shades',
    label: 'แว่นดาวซุปตาร์',
    unlockAmount: 1800,
    badgeEmoji: '⭐',
    style: AccessoryStyle.cute,
  ),
  pixelShades(
    id: 'eye_pixel_shades',
    label: 'แว่นพิกเซล',
    unlockAmount: 2500,
    badgeEmoji: '👾',
    style: AccessoryStyle.cool,
  ),
  catEyeGlasses(
    id: 'eye_cat_eye',
    label: 'แว่นแคทอาย',
    unlockAmount: 3500,
    badgeEmoji: '🐱',
    style: AccessoryStyle.cute,
  ),
  aviatorShades(
    id: 'eye_aviator',
    label: 'แว่นนักบิน',
    unlockAmount: 6000,
    badgeEmoji: '✈️',
    style: AccessoryStyle.cool,
  ),
  cyberVisor(
    id: 'eye_cyber_visor',
    label: 'ไซเบอร์ไวเซอร์',
    unlockAmount: 10000,
    badgeEmoji: '🤖',
    style: AccessoryStyle.fantasy,
  ),
  steampunkGoggles(
    id: 'eye_steampunk',
    label: 'แว่นสตีมพังก์',
    unlockAmount: 15000,
    badgeEmoji: '⚙️',
    style: AccessoryStyle.fantasy,
  ),
  royalMonocle(
    id: 'eye_monocle',
    label: 'โมโนเคิลเวทมนตร์',
    unlockAmount: 30000,
    badgeEmoji: '🧐',
    style: AccessoryStyle.fantasy,
  );

  const PigEyewear({
    required this.id,
    required this.label,
    required this.unlockAmount,
    required this.badgeEmoji,
    this.style,
  });

  final String id;
  final String label;
  final int unlockAmount;
  final String badgeEmoji;
  final AccessoryStyle? style;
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
