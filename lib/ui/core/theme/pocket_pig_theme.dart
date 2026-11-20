import 'package:material_ui/material_ui.dart';

/// Design tokens and theme for Pocket Pig:
/// Soft rounded pink minimalism contrasted with crisp banknote green
/// and gentle honey-yellow coin highlights.
abstract final class PocketPigColors {
  // Pink canvas & surfaces (dominant)
  static const Color canvasTop = Color(0xFFFFF5F8);
  static const Color canvasMid = Color(0xFFFFE7F0);
  static const Color canvasBottom = Color(0xFFFFD8E8);
  static const Color stageGlowCenter = Color(0xFFFFFFFF);
  static const Color stageGlowRim = Color(0xFFFFC1DA);

  static const Color surfaceGlass = Color(0xEBFFFFFF);
  static const Color surfaceTint = Color(0xFFFFF0F6);
  static const Color borderSoftPink = Color(0xFFF9CBE0);

  // Piggy & interactive pink accents
  static const Color pinkPrimary = Color(0xFFF26DA4);
  static const Color pinkBright = Color(0xFFFF96C2);
  static const Color pinkDeep = Color(0xFFD64480);
  static const Color pinkShadow = Color(0x28D44B86);

  // Contrasting banknote green accents
  static const Color moneyGreen = Color(0xFF28A46A);
  static const Color moneyGreenSoft = Color(0xFFE6F9EF);
  static const Color moneyGreenDark = Color(0xFF177649);

  // Touch of warm yellow coin accent
  static const Color coinYellow = Color(0xFFF3BA38);
  static const Color coinYellowSoft = Color(0xFFFFF6DC);
  static const Color coinInk = Color(0xFF6B4206);

  // Warm plum-rose typography (high contrast)
  static const Color textPrimary = Color(0xFF4A1D33);
  static const Color textSecondary = Color(0xFF8B4F6B);
  static const Color textMuted = Color(0xFFB57C96);
}

abstract final class PocketPigTheme {
  static const List<String> _fontFallback = <String>[
    'SF Pro Rounded',
    'Kanit',
    'Prompt',
    'Noto Sans Thai',
    'Segoe UI',
    'sans-serif',
  ];

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: PocketPigColors.pinkPrimary,
      brightness: Brightness.light,
      primary: PocketPigColors.pinkPrimary,
      secondary: PocketPigColors.moneyGreen,
      tertiary: PocketPigColors.coinYellow,
      surface: PocketPigColors.canvasTop,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: PocketPigColors.canvasTop,
      fontFamilyFallback: _fontFallback,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: PocketPigColors.textPrimary,
          fontFamilyFallback: _fontFallback,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: PocketPigColors.textPrimary,
          fontFamilyFallback: _fontFallback,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: PocketPigColors.textPrimary,
          fontFamilyFallback: _fontFallback,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: PocketPigColors.textSecondary,
          fontFamilyFallback: _fontFallback,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: PocketPigColors.textPrimary,
          fontFamilyFallback: _fontFallback,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PocketPigColors.surfaceGlass,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PocketPigColors.canvasTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
    );
  }
}

/// Formats an integer baht amount with thousands separators, e.g. `1,250`.
String formatBaht(int amount) {
  final raw = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    buffer.write(raw[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return amount < 0 ? '-฿$buffer' : '฿$buffer';
}
