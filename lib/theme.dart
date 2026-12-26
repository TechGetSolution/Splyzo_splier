import 'package:flutter/material.dart';

/// Splyzo Fresh Green theme — customer app jaisa hi (2026-12-26 ko Mohd
/// ne chuna): primary fresh halka hara, gradient #147A38 -> #4CC96F,
/// accent garam orange, background halka cream, safed cards.
/// Sirf splash/login par logo ke peeche logo ka navy #062158 aata hai,
/// taaki logo ka background screen se match kare. Baaki poori app mein
/// purana hard navy theme nahi hai. SUPPLIER badge orange rehta hai,
/// usi se supplier app ki pehchan banti hai.
class AppColors {
  static const Color primary = Color(0xFF1E9E4A); // fresh halka hara
  static const Color primaryLight = Color(0xFF4CC96F); // gradient halka sira
  static const Color primaryDark = Color(0xFF147A38); // gradient gehra sira
  static const Color logoNavy = Color(0xFF062158); // logo ka exact navy
  static const Color orange = Color(0xFFFF7A00); // garam amber-orange accent
  static const Color accentSoft = Color(0xFFFFEEDD);
  static const Color background = Color(0xFFF6FBF3); // halka cream
  static const Color mintSoft = Color(0xFFE3F5E5);
  static const Color textDark = Color(0xFF1B3320);
  static const Color textGrey = Color(0xFF5F7263);
  static const Color green = Color(0xFF16A34A);
  static const Color border = Color(0xFFDCEEDC);
  static const Color shadow = Color(0x141E9E4A);

  /// Header/earnings cards ka Fresh Green gradient.
  static const LinearGradient freshGradient = LinearGradient(
    colors: <Color>[primaryDark, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildAppTheme() {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.orange,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primary,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.primary,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.mintSoft.withValues(alpha: 0.65),
      hintStyle: const TextStyle(color: AppColors.textGrey, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.orange, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary,
      labelStyle: const TextStyle(color: AppColors.primary, fontSize: 13),
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.orange,
      foregroundColor: Colors.white,
    ),
  );
}
