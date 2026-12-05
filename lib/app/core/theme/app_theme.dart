import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'text_styles.dart';

class AppTheme {
  static final light = ThemeData(
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.accentRose,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    textTheme: TextTheme(
      displayLarge: AppTextStyles.display,
      displayMedium: AppTextStyles.h1,
      displaySmall: AppTextStyles.h2,
      headlineMedium: AppTextStyles.h3,
      headlineSmall: AppTextStyles.h4,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.bodySm,
      // Teks tombol Material (outlined, text, filled, segmented, dialog);
      // warnanya tetap mengikuti `foregroundColor` tombol.
      labelLarge: AppTextStyles.poppinsBodyMedium,
      labelSmall: AppTextStyles.caption,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        textStyle: AppTextStyles.button,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
  );

  static final dark = ThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: const Color(0xFF121212),
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.accentRose,
      surface: Color(0xFF1E1E1E),
      error: AppColors.error,
    ),
    textTheme: TextTheme(
      displayLarge: AppTextStyles.display.copyWith(color: AppColors.surface),
      displayMedium: AppTextStyles.h1.copyWith(color: AppColors.surface),
      displaySmall: AppTextStyles.h2.copyWith(color: AppColors.surface),
      headlineMedium: AppTextStyles.h3.copyWith(color: AppColors.surface),
      headlineSmall: AppTextStyles.h4.copyWith(color: AppColors.surface),
      bodyLarge: AppTextStyles.body.copyWith(color: AppColors.surface),
      bodyMedium: AppTextStyles.bodySm.copyWith(color: AppColors.border),
      labelSmall: AppTextStyles.caption.copyWith(color: AppColors.border),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        textStyle: AppTextStyles.button,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
  );
}
