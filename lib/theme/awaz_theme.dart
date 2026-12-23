import 'package:material_ui/material_ui.dart';

class AwazTheme {
  static const Color canvas = Color(0xFFF3F6F4);
  static const Color surface = Colors.white;
  static const Color ink = Color(0xFF0E1B18);
  static const Color mutedInk = Color(0xFF5A6B66);
  static const Color divider = Color(0xFFE2E9E6);

  static const Color emeraldDark = Color(0xFF064E3B);
  static const Color emerald = Color(0xFF059669);
  static const Color mint = Color(0xFF34D399);
  static const Color gold = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);
  static const Color heroNight = Color(0xFF0A241E);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.light,
      surface: surface,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: divider),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerColor: divider,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: heroNight,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
