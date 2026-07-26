import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralised spacing scale so padding/margins stay consistent app-wide.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radius = 14;
  static const double maxContentWidth = 560;
}

/// Deep-sea "viewport" theme for The Pirate Portal — a single dark ocean theme
/// so the app always reads like a submarine console.
class AppTheme {
  const AppTheme._();

  static ThemeData ocean() {
    const ColorScheme scheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.sonarCyan,
      onPrimary: Color(0xFF00232B),
      primaryContainer: Color(0xFF063243),
      onPrimaryContainer: AppColors.sonarCyan,
      secondary: AppColors.sonarBlue,
      onSecondary: Color(0xFF001622),
      secondaryContainer: Color(0xFF04283C),
      onSecondaryContainer: Color(0xFF9BDcFF),
      tertiary: AppColors.sonarPulse,
      onTertiary: Color(0xFF00201A),
      tertiaryContainer: Color(0xFF05372E),
      onTertiaryContainer: AppColors.sonarPulse,
      error: AppColors.statusLoss,
      onError: Colors.white,
      errorContainer: Color(0xFF3A0D0D),
      onErrorContainer: Color(0xFFFFB4AB),
      surface: AppColors.oceanVoid,
      onSurface: Color(0xFFEAF3F9),
      onSurfaceVariant: Color(0xFFA7BECC),
      surfaceContainerHighest: AppColors.oceanSurface,
      outline: AppColors.oceanBorder,
      outlineVariant: Color(0xFF1E4A66),
    );

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.oceanVoid,
      // Bigger icons across the app (client feedback).
      iconTheme: const IconThemeData(size: 26),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFDCEAF2),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.oceanDeep.withValues(alpha: 0.72),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.oceanBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.oceanMid,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.oceanBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.oceanBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: const BorderSide(color: AppColors.sonarCyan, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.sonarCyan,
          foregroundColor: const Color(0xFF00232B),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.oceanDeep,
        indicatorColor: AppColors.sonarCyan.withValues(alpha: 0.18),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        iconTheme: WidgetStateProperty.all(const IconThemeData(size: 27)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.oceanBorder),
    );

    // Bigger fonts across the app (client feedback).
    return base.copyWith(
      textTheme: base.textTheme.apply(fontSizeFactor: 1.12),
    );
  }
}
