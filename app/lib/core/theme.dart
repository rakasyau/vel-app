import 'package:flutter/material.dart';

/// Design tokens from PRD section 8.2 / the 7-screen mockup.
abstract final class VelColors {
  static const hutan = Color(0xFF0F3D2E);
  static const daun = Color(0xFF1F6B4F);
  static const bambu = Color(0xFFFFC247);
  static const ijuk = Color(0xFF4A3B2F);
  static const kabut = Color(0xFFF3F8F4);
  static const mint = Color(0xFF7FE3B5);
  /// Reserved for borders and hairlines (PRD: "Tepi input").
  static const garis = Color(0xFF7C9486);
  static const kamera = Color(0xFF14231D);

  /// Contrast-safe secondary text on light surfaces (>= 6:1 on white and kabut).
  static const teksSekunder = Color(0xFF4B6358);
  /// Contrast-safe secondary text on dark surfaces (>= 7:1 on kamera/darkCard).
  static const teksSekunderGelap = Color(0xFFB3CCC0);

  static const bambuDark = Color(0xFFD99E1B);
  static const hutanSoft = Color(0xFF175943);
  static const mintSoft = Color(0xFFDDF7EA);
  static const darkCard = Color(0xFF1A3027);
  static const darkBorder = Color(0xFF335244);
  static const danger = Color(0xFFB3261E);
  static const dangerDark = Color(0xFFFF8A80);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color cardOf(BuildContext context) =>
      isDark(context) ? darkCard : Colors.white;

  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? kamera : kabut;

  static Color borderOf(BuildContext context) =>
      isDark(context) ? darkBorder : const Color(0x1A0F3D2E);

  static Color mutedOf(BuildContext context) =>
      isDark(context) ? teksSekunderGelap : teksSekunder;

  static Color onSurfaceOf(BuildContext context) =>
      isDark(context) ? kabut : hutan;

  static Color accentTextOf(BuildContext context) =>
      isDark(context) ? mint : daun;
}

abstract final class VelRadius {
  static const card = 20.0;
  static const cardLarge = 24.0;
  static const sheet = 32.0;
  static const button = 28.0;
  static const chip = 999.0;
}

abstract final class VelSpace {
  static const screen = 24.0;
  static const sheetPadding = 24.0;
  /// Android Material minimum touch target (48 dp).
  static const touch = 48.0;
}

TextTheme _buildTextTheme(Color primaryColor) {
  const family = 'PlusJakartaSans';
  TextStyle t(double size, FontWeight weight, {Color? color, double? height}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        color: color ?? primaryColor,
        height: height ?? 1.35,
        letterSpacing: size >= 22 ? -0.4 : 0,
      );

  return TextTheme(
    displayLarge: t(30, FontWeight.w800, height: 1.15),
    displayMedium: t(26, FontWeight.w800, height: 1.18),
    headlineLarge: t(24, FontWeight.w800, height: 1.2),
    headlineMedium: t(22, FontWeight.w800, height: 1.22),
    titleLarge: t(18, FontWeight.w800),
    titleMedium: t(16, FontWeight.w600),
    bodyLarge: t(15, FontWeight.w400, height: 1.5),
    bodyMedium: t(14, FontWeight.w400, height: 1.5),
    bodySmall: t(12, FontWeight.w400, height: 1.45),
    labelLarge: t(15, FontWeight.w800),
    labelMedium: t(12, FontWeight.w600, height: 1.25),
    labelSmall: t(11, FontWeight.w600, height: 1.25),
  );
}

ThemeData buildVelTheme() {
  const family = 'PlusJakartaSans';
  final textTheme = _buildTextTheme(VelColors.hutan);

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: VelColors.daun,
      brightness: Brightness.light,
      primary: VelColors.hutan,
      secondary: VelColors.bambu,
      surface: VelColors.kabut,
      onSurface: VelColors.hutan,
    ),
    scaffoldBackgroundColor: VelColors.kabut,
    fontFamily: family,
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: VelColors.kabut,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 20),
      iconTheme: const IconThemeData(color: VelColors.hutan),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0x1A0F3D2E),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: textTheme.bodyLarge?.copyWith(color: VelColors.teksSekunder),
      labelStyle: textTheme.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: VelColors.daun,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.garis, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.garis, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.hutan, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.danger, width: 1.6),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.danger, width: 2),
      ),
    ),
  );
}

ThemeData buildVelDarkTheme() {
  const family = 'PlusJakartaSans';
  final textTheme = _buildTextTheme(VelColors.kabut);

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: VelColors.mint,
      brightness: Brightness.dark,
      primary: VelColors.mint,
      secondary: VelColors.bambu,
      surface: VelColors.kamera,
      onSurface: VelColors.kabut,
    ),
    scaffoldBackgroundColor: VelColors.kamera,
    fontFamily: family,
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: VelColors.kamera,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 20),
      iconTheme: const IconThemeData(color: VelColors.kabut),
    ),
    dividerTheme: const DividerThemeData(
      color: VelColors.darkBorder,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VelColors.darkCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: textTheme.bodyLarge?.copyWith(color: VelColors.teksSekunderGelap),
      labelStyle: textTheme.bodySmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: VelColors.mint,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.darkBorder, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.darkBorder, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.mint, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.dangerDark, width: 1.6),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelColors.dangerDark, width: 2),
      ),
    ),
  );
}
