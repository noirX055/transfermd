import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ночная палитра transfer.md: угольный холст и тёплое золото маршрута.
abstract final class AppColors {
  static const canvas = Color(0xFF090B10);
  static const card = Color(0xFF141821);
  static const cardHigh = Color(0xFF1C2330);
  static const gold = Color(0xFFF0C14A);
  static const goldDeep = Color(0xFFC9962A);
  static const goldInk = Color(0xFF1A1404);
  static const mist = Color(0xFFB7C0D0);
  static const line = Color(0x33FFFFFF);
}

class FadeUpPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeUpPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.045),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.gold,
    brightness: Brightness.dark,
    primary: AppColors.gold,
    onPrimary: AppColors.goldInk,
    primaryContainer: const Color(0xFF3A2E10),
    onPrimaryContainer: const Color(0xFFFFE7A8),
    secondary: const Color(0xFF8EBCFF),
    onSecondary: const Color(0xFF041426),
    secondaryContainer: const Color(0xFF1A3354),
    onSecondaryContainer: const Color(0xFFD6E8FF),
    tertiary: const Color(0xFF7DDCB0),
    onTertiary: const Color(0xFF042016),
    tertiaryContainer: const Color(0xFF14382C),
    onTertiaryContainer: const Color(0xFFD5F6E6),
    error: const Color(0xFFFF6B6B),
    onError: const Color(0xFF2A0707),
    surface: AppColors.canvas,
    onSurface: const Color(0xFFF4F6FA),
    onSurfaceVariant: AppColors.mist,
    outline: const Color(0xFF3A4254),
    outlineVariant: const Color(0xFF2A3142),
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: InkSparkle.splashFactory,
  );

  final manropeFamily = GoogleFonts.manrope().fontFamily;
  final outfitFamily = GoogleFonts.outfit().fontFamily;
  final manrope = base.textTheme.apply(fontFamily: manropeFamily);
  final textTheme = manrope.copyWith(
    headlineMedium: manrope.headlineMedium?.copyWith(
      fontFamily: outfitFamily,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
    ),
    headlineSmall: manrope.headlineSmall?.copyWith(
      fontFamily: outfitFamily,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
    ),
    titleLarge: manrope.titleLarge?.copyWith(
      fontFamily: outfitFamily,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
    ),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: AppColors.canvas.withValues(alpha: 0.92),
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card.withValues(alpha: 0.94),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFF161B26),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF222838),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.goldInk,
        textStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: const BorderSide(color: AppColors.line),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: const StadiumBorder(),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.gold,
      foregroundColor: AppColors.goldInk,
      elevation: 6,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.cardHigh,
      selectedColor: AppColors.gold,
      disabledColor: AppColors.card,
      labelStyle: textTheme.labelLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
      secondaryLabelStyle: textTheme.labelLarge?.copyWith(
        color: AppColors.goldInk,
        fontWeight: FontWeight.w800,
      ),
      side: const BorderSide(color: AppColors.line),
      shape: const StadiumBorder(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.55),
      thickness: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cardHigh.withValues(alpha: 0.9),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
      ),
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const FadeUpPageTransitionsBuilder(),
      },
    ),
  );
}
