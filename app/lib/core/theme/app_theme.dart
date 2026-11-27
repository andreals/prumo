import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Builds a ThemeData from whatever AppColors currently resolves to (light
/// or dark — see AppColors.isDark). Call this fresh on every rebuild rather
/// than caching it; main.dart's ValueListenableBuilder on
/// AppColors.darkModeNotifier is what makes "fresh" actually happen when the
/// toggle flips.
class AppTheme {
  static ThemeData current() {
    return ThemeData(
      useMaterial3: true,
      brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accent,
        brightness: AppColors.isDark ? Brightness.dark : Brightness.light,
        primary: AppColors.accent,
        surface: AppColors.surface,
      ),
      textTheme: TextTheme(bodyMedium: AppTextStyles.body()),
      dividerColor: AppColors.border,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
        titleTextStyle: AppTextStyles.screenTitle(),
      ),
    );
  }
}
