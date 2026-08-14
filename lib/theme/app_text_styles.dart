import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_dimensions.dart';

/// Centralized text styles using Google Fonts (Inter, Outfit, Bungee, RobotoMono).
class AppTextStyles {
  // --- Outfit Styles (Titles, Headers, Large UI texts) ---
  
  static TextStyle outfit({
    double fontSize = AppDimensions.fontMD,
    FontWeight fontWeight = FontWeight.normal,
    required Color color,
    double? letterSpacing,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle headingHeader({required Color color}) => outfit(
        fontSize: AppDimensions.fontHeader,
        fontWeight: FontWeight.bold,
        color: color,
      );

  static TextStyle headingTitle({required Color color}) => outfit(
        fontSize: AppDimensions.fontTitle,
        fontWeight: FontWeight.bold,
        color: color,
      );

  static TextStyle headingLarge({required Color color}) => outfit(
        fontSize: AppDimensions.fontXXL,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headingMedium({required Color color}) => outfit(
        fontSize: AppDimensions.fontXL,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headingSmall({required Color color}) => outfit(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.w500,
        color: color,
      );

  // --- Inter Styles (Body text, forms, details, tab bars) ---

  static TextStyle inter({
    double fontSize = AppDimensions.fontMD,
    FontWeight fontWeight = FontWeight.normal,
    required Color color,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle bodyLarge({required Color color}) => inter(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodyMedium({required Color color}) => inter(
        fontSize: AppDimensions.fontMD,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodySmall({required Color color}) => inter(
        fontSize: AppDimensions.fontSM,
        fontWeight: FontWeight.normal,
        color: color,
      );

  static TextStyle bodyExtraSmall({required Color color}) => inter(
        fontSize: AppDimensions.fontXS,
        fontWeight: FontWeight.normal,
        color: color,
      );

  // --- Special Font Families ---

  static TextStyle bungee({
    double fontSize = 32,
    required Color color,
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
    required Color color,
  }) {
    return GoogleFonts.robotoMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // --- Button & Helper Styles ---
  
  static TextStyle buttonText({required Color color}) => inter(
        fontSize: AppDimensions.fontLG,
        fontWeight: FontWeight.bold,
        color: color,
      );
}
