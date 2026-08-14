import 'package:flutter/material.dart';

/// Centralized color palette for the application.
class AppColors {
  // Brand & Theme Colors
  static const Color scaffoldBackground = Colors.blue; // Light blue
  static const Color backgroundDark = Color(0xFF0A1628); // Deeper navy blue
  static const Color surface = Color(0xFF112240); // Dark blue surface
  static const Color surfaceLight = Color(0xFF16213E); // Slightly lighter blue surface
  static const Color surfaceMuted = Color(0xFF0F2A5A); // Muted dark blue
  
  static const Color primary = Color(0xFF1565C0); // Royal blue
  static const Color primaryDark = Color(0xFF0D47A1); // Deep blue
  static const Color primaryLight = Color(0xFF4FC3F7); // Light accent blue
  static const Color primaryAccent = Color(0xFF0D3B8E); // Header/Banner blue
  
  // Game & Overlay Specific Blues
  static const Color gameBoxDark = Color(0xFF0A2A5E);
  static const Color deepFlatBlue = Color(0xFF1565C0);

  // Status & Feedback Colors
  static const Color success = Color(0xFF2E7D32); // Green
  static const Color error = Color(0xFFC62828); // Red
  static const Color warning = Color(0xFFFF9800); // Orange
  static const Color info = Color(0xFF039BE5); // Sky blue
  static const Color teal = Color(0xFF00897B); // Teal

  // Accents / Rewards
  static const Color gold = Color(0xFFFFD54F); // Gold/Coin yellow
  static const Color yellowAccent = Color(0xFFFFCA28); // Bright gold
  static const Color yellowLight = Color(0xFFFFE082); // Soft yellow
  static const Color brightYellow = Color(0xFFFFEB3B); // Laser yellow

  // Neutral Colors
  static const Color white = Colors.white;
  static const Color white70 = Colors.white70;
  static const Color white60 = Colors.white60;
  static const Color white54 = Colors.white54;
  static const Color white38 = Colors.white38;
  static const Color white30 = Colors.white30;
  static const Color white10 = Colors.white10;
  static const Color black = Colors.black;
  static const Color darkGrey = Color(0xFF333333);
  static const Color grey = Colors.grey;

  // Custom transparent/alpha colors
  static Color primaryLightAlpha(double alpha) => primaryLight.withValues(alpha: alpha);
  static Color primaryAlpha(double alpha) => primary.withValues(alpha: alpha);
  static Color primaryAccentAlpha(double alpha) => primaryAccent.withValues(alpha: alpha);
  static Color scaffoldBackgroundAlpha(double alpha) => scaffoldBackground.withValues(alpha: alpha);
}
