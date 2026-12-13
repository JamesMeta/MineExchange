import 'package:flutter/material.dart';

/// Paired color tokens representing a cohesive semantic theme across the app.
class AppColorTheme {
  final Color primary;
  final Color light;
  final Color dark;
  final Color soft;

  const AppColorTheme({
    required this.primary,
    required this.light,
    required this.dark,
    required this.soft,
  });
}

/// Centralized palette of all colors used throughout EconomyCraft.
///
/// Organized by Minecraft-inspired brand accents, semantic status colors,
/// leaderboard tiers, and neutral surface/text tokens.
class AppColors {
  AppColors._();

  // ── Brand Accents: Diamond Blue (Primary App Accent) ───────────────────────

  static const Color diamondBlue = Color.fromARGB(255, 74, 237, 217);
  static const Color diamondBlueLight = Color.fromARGB(255, 229, 255, 252);
  static const Color diamondBlueSoft = Color.fromARGB(255, 201, 249, 255);
  static const Color diamondBlueBright = Color.fromARGB(255, 163, 255, 244);
  static const Color diamondBlueDark = Color.fromARGB(255, 0, 150, 136);

  // ── Brand Accents: Emerald Green (Secondary / Positive Accent) ─────────────

  static const Color emeraldGreen = Color.fromARGB(255, 23, 221, 97);
  static const Color emeraldGreenLight = Color.fromARGB(255, 229, 255, 239);
  static const Color emeraldGreenSoft = Color.fromARGB(255, 215, 250, 228);
  static const Color emeraldGreenMint = Color.fromARGB(255, 245, 255, 248);
  static const Color emeraldGreenBorder = Color.fromARGB(255, 165, 235, 195);
  static const Color emeraldGreenDark = Color.fromARGB(255, 16, 150, 66);
  static const Color emeraldForest = Color.fromARGB(255, 25, 109, 14);
  static const Color emeraldPositive = Color.fromARGB(255, 105, 199, 93);

  // ── Info & Water / Lapis Accents ───────────────────────────────────────────

  static const Color lapisBlue = Color.fromARGB(255, 0, 153, 255);
  static const Color skyBlue = Color.fromARGB(255, 0, 204, 255);
  static const Color aquaAccent = Color.fromARGB(255, 75, 210, 214);

  // ── Status: Warning / Amber / Variable Rate ────────────────────────────────

  static const Color warningAmber = Color.fromARGB(255, 255, 152, 0);
  static const Color warningAmberDark = Color.fromARGB(255, 230, 130, 0);
  static const Color warningAmberLight = Color.fromARGB(255, 255, 243, 224);
  static const Color warningPeachLight = Color.fromARGB(255, 255, 244, 236);
  static const Color goldHighlight = Color.fromARGB(255, 255, 193, 7);

  // ── Status: Error / Redstone / Negative ────────────────────────────────────

  static const Color errorRed = Color.fromARGB(255, 237, 74, 74);
  static const Color errorRedBright = Color.fromARGB(255, 250, 72, 72);
  static const Color errorRedDark = Color.fromARGB(255, 198, 40, 40);
  static const Color errorRedSoft = Color.fromARGB(255, 247, 121, 121);
  static const Color errorRedLight = Color.fromARGB(255, 255, 235, 238);

  // ── Leaderboard / Podium Tiers ─────────────────────────────────────────────

  static const Color rankGold = Color(0xFFFFD700);
  static const Color rankGoldLight = Color.fromARGB(255, 255, 252, 229);
  static const Color rankSilver = Color(0xFFC0C0C0);
  static const Color rankSilverLight = Color.fromARGB(255, 245, 245, 245);
  static const Color rankBronze = Color(0xFFCD7F32);
  static const Color rankBronzeLight = Color.fromARGB(255, 252, 242, 229);

  // ── Neutral Surfaces & Headers ─────────────────────────────────────────────

  static const Color surfaceWhite = Colors.white;
  static const Color surfaceLight = Color.fromARGB(255, 250, 250, 250);
  static const Color surfaceInput = Color.fromARGB(255, 248, 248, 248);
  static const Color surfaceMuted = Color.fromARGB(255, 244, 244, 244);
  static const Color surfaceHover = Color.fromARGB(255, 243, 245, 244);
  static const Color headerBackground = Color.fromARGB(255, 233, 233, 233);

  // ── Borders & Dividers ─────────────────────────────────────────────────────

  static const Color divider = Color.fromARGB(255, 235, 235, 235);
  static const Color borderSubtle = Color.fromARGB(255, 230, 230, 230);
  static const Color border = Color.fromARGB(255, 220, 220, 220);
  static const Color borderStrong = Color.fromARGB(255, 201, 201, 201);

  // ── Typography ─────────────────────────────────────────────────────────────

  static const Color textPrimary = Color.fromARGB(255, 50, 50, 50);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textMuted = Color(0xFF9E9E9E);

  // ── Shadows ────────────────────────────────────────────────────────────────

  static const Color shadowLight = Color.fromARGB(20, 0, 0, 0);
  static const Color shadowMedium = Color.fromARGB(30, 0, 0, 0);
  static const Color shadowCard = Color.fromARGB(255, 189, 189, 189);
  static const Color shadowWarm = Color.fromARGB(51, 70, 51, 51);
}

/// Named composite color themes and Material [ThemeData] for EconomyCraft.
class AppColorThemes {
  AppColorThemes._();

  /// Primary app-wide Diamond Blue theme (AppBars, default accents, buy listings, fixed-rate loans).
  static const AppColorTheme diamond = AppColorTheme(
    primary: AppColors.diamondBlue,
    light: AppColors.diamondBlueLight,
    dark: AppColors.diamondBlueDark,
    soft: AppColors.diamondBlueSoft,
  );

  /// Secondary Emerald Green theme (positive actions, prices, sell listings, completed states).
  static const AppColorTheme emerald = AppColorTheme(
    primary: AppColors.emeraldGreen,
    light: AppColors.emeraldGreenLight,
    dark: AppColors.emeraldGreenDark,
    soft: AppColors.emeraldGreenSoft,
  );

  /// Warning / Amber theme (partial fulfillment, variable-rate loans, alerts).
  static const AppColorTheme warning = AppColorTheme(
    primary: AppColors.warningAmber,
    light: AppColors.warningAmberLight,
    dark: AppColors.warningAmberDark,
    soft: AppColors.warningPeachLight,
  );

  /// Error / Redstone theme (missed payments, destructive actions, negative balances).
  static const AppColorTheme error = AppColorTheme(
    primary: AppColors.errorRed,
    light: AppColors.errorRedLight,
    dark: AppColors.errorRedDark,
    soft: AppColors.errorRedSoft,
  );

  /// Soft Redstone theme (problems worth flagging that the viewer isn't
  /// responsible for, e.g. an overdue order on the buyer's side).
  static const AppColorTheme errorSoft = AppColorTheme(
    primary: AppColors.errorRedSoft,
    light: AppColors.warningPeachLight,
    dark: AppColors.errorRed,
    soft: AppColors.errorRedLight,
  );

  /// Lapis Blue theme (fund transfers, informational highlights).
  static const AppColorTheme lapis = AppColorTheme(
    primary: AppColors.lapisBlue,
    light: AppColors.diamondBlueLight,
    dark: AppColors.lapisBlue,
    soft: AppColors.diamondBlueSoft,
  );

  /// Default Material [ColorScheme] built from EconomyCraft's core brand palette.
  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.diamondBlue,
    onPrimary: Colors.white,
    primaryContainer: AppColors.diamondBlueLight,
    onPrimaryContainer: AppColors.diamondBlueDark,
    secondary: AppColors.emeraldGreen,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.emeraldGreenLight,
    onSecondaryContainer: AppColors.emeraldGreenDark,
    error: AppColors.errorRed,
    onError: Colors.white,
    errorContainer: AppColors.errorRedLight,
    onErrorContainer: AppColors.errorRedDark,
    surface: AppColors.surfaceWhite,
    onSurface: AppColors.textPrimary,
    outline: AppColors.border,
  );

  /// Default Material [ThemeData] for EconomyCraft.
  static ThemeData get lightTheme => ThemeData(
    fontFamily: 'Minecraft',
    colorScheme: lightColorScheme,
    scaffoldBackgroundColor: AppColors.surfaceWhite,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.diamondBlueLight,
      foregroundColor: AppColors.textPrimary,
      centerTitle: true,
      elevation: 0,
    ),
  );
}
