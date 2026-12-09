import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  static const forest = Color(0xFF264736);
  static const leaf = Color(0xFF3E7458);
  static const tomato = Color(0xFF7C1A0F);
  static const darkMaroon = Color(0xFF360C07);
  static const canvas = Color(0xFFFAF9F6);
  static const cream = Color(0xFFF9F7F1);
  static const heroMiddle = Color(0xFFDCEBDF);
  static const heroEnd = Color(0xFFB5D3BD);
  static const surface = Colors.white;
  static const ink = Color(0xFF27231F);
  static const muted = Color(0xFF71655F);
  static const border = Color(0xFFE7E2D8);
}

abstract final class AppSpacing {
  /// Default screen gutter for phone layouts (logical pixels).
  static const page = 20.0;
  static const section = 24.0;
  static const content = 16.0;
  static const item = 12.0;
  static const compact = 8.0;
}

abstract final class AppRadius {
  static const card = 20.0;
  static const control = 14.0;
  static const pill = 28.0;
}

abstract final class AppTextStyles {
  static final TextTheme _base = ThemeData.light().textTheme.apply(
    fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
  );

  static final TextTheme theme = _base.copyWith(
    displayLarge: GoogleFonts.montserrat(textStyle: _base.displayLarge)
        .copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          height: 1.15,
          color: AppColors.ink,
        ),
    displayMedium: GoogleFonts.montserrat(textStyle: _base.displayMedium)
        .copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: AppColors.ink,
        ),
    headlineLarge: GoogleFonts.montserrat(textStyle: _base.headlineLarge)
        .copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: AppColors.ink,
        ),
    headlineMedium: GoogleFonts.montserrat(textStyle: _base.headlineMedium)
        .copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: AppColors.ink,
        ),
    headlineSmall: GoogleFonts.montserrat(textStyle: _base.headlineSmall)
        .copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: AppColors.ink,
        ),
    titleLarge: GoogleFonts.montserrat(textStyle: _base.titleLarge).copyWith(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: AppColors.ink,
    ),
    titleMedium: GoogleFonts.montserrat(textStyle: _base.titleMedium).copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: AppColors.ink,
    ),
    bodyLarge: GoogleFonts.plusJakartaSans(textStyle: _base.bodyLarge)
        .copyWith(fontSize: 16, height: 1.5, color: AppColors.ink),
    bodyMedium: GoogleFonts.plusJakartaSans(textStyle: _base.bodyMedium)
        .copyWith(fontSize: 14, height: 1.5, color: AppColors.ink),
    bodySmall: GoogleFonts.plusJakartaSans(textStyle: _base.bodySmall)
        .copyWith(fontSize: 12, height: 1.4, color: AppColors.muted),
    labelLarge: GoogleFonts.plusJakartaSans(
      textStyle: _base.labelLarge,
    ).copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink),
  );

  static final pageTitle = GoogleFonts.montserrat(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppColors.ink,
  );

  static final sectionTitle = GoogleFonts.montserrat(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.forest,
  );

  static final subtitle = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    height: 1.45,
    color: AppColors.muted,
  );
}

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      primary: AppColors.forest,
      secondary: AppColors.leaf,
      surface: AppColors.surface,
      error: AppColors.tomato,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: AppTextStyles.theme,
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.pageTitle,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.content,
          vertical: 14,
        ),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: Colors.white,
          backgroundColor: AppColors.forest,
          textStyle: AppTextStyles.theme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.forest,
          side: const BorderSide(color: AppColors.border),
          textStyle: AppTextStyles.theme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.forest,
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }
}
