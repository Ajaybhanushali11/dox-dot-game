import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';

/// Centralized text styles using Google Fonts (Inter, Outfit, Bungee, RobotoMono).
class AppTextStyles {
  // --- Outfit Styles (Titles, Headers, Large UI texts) ---
  
  static TextStyle outfit({
    double fontSize = AppDimensions.fontMD,
    FontWeight fontWeight = FontWeight.normal,
    Color color = AppColors.white,
    double? letterSpacing,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle headingHeader({Color color = AppColors.white}) => outfit(
        fontSize: AppDimensions.fontHeader,
        fontWeight: FontWeight.bold,
        color: color,
      );

  static TextStyle headingTitle({Color color = AppColors.white}) => outfit(
        fontSize: AppDimensions.fontTitle,
        fontWeight: FontWeight.bold,
        color: color,
      );

  static TextStyle headingLarge({Color color = AppColors.white}) => outfit(
        fontSize: AppDimensions.fontXXL,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headingMedium({Color color = AppColors.white}) => outfit(
        fontSize: AppDimensions.fontXL,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headingSmall({Color color = AppColors.white}) => outfit(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.w500,
        color: color,
      );

  // --- Inter Styles (Body text, forms, details, tab bars) ---

  static TextStyle inter({
    double fontSize = AppDimensions.fontMD,
    FontWeight fontWeight = FontWeight.normal,
    Color color = AppColors.white,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle bodyLarge({Color color = AppColors.white}) => inter(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodyMedium({Color color = AppColors.white}) => inter(
        fontSize: AppDimensions.fontMD,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodySmall({Color color = AppColors.white70}) => inter(
        fontSize: AppDimensions.fontSM,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodyExtraSmall({Color color = AppColors.white54}) => inter(
        fontSize: AppDimensions.fontXS,
        fontWeight: FontWeight.normal,
        color: color,
      );

  // --- Special Font Families ---

  static TextStyle bungee({
    double fontSize = 32,
    Color color = AppColors.white,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.bungee(
      fontSize: fontSize,
      color: color,
      shadows: shadows,
    );
  }

  static TextStyle robotoMono({
    double fontSize = AppDimensions.fontMD,
    FontWeight fontWeight = FontWeight.normal,
    Color color = AppColors.white,
  }) {
    return GoogleFonts.robotoMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // --- Button & Helper Styles ---
  
  static TextStyle buttonText({Color color = AppColors.white}) => inter(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.bold,
        color: color,
      );
}
