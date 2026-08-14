import 'package:flutter/material.dart';

/// Centralized color palette. Can be referenced by theme definitions.
class AppColors {
  // --- Dark Mode Palette ---
  static const Color darkScaffoldBackground = Color(0xFF0A192F); // Dark navy blue
  static const Color darkBackgroundDeep = Color(0xFF0A1628); // Deeper navy blue
  static const Color darkSurface = Color(0xFF112240); // Dark blue surface
  static const Color darkSurfaceLight = Color(0xFF16213E); // Slightly lighter surface
  static const Color darkSurfaceMuted = Color(0xFF0F2A5A); // Muted dark blue
  static const Color darkPrimary = Color(0xFF1565C0); // Royal blue
  static const Color darkPrimaryDark = Color(0xFF0D47A1); // Deep blue
  static const Color darkPrimaryLight = Color(0xFF4FC3F7); // Light accent blue
  static const Color darkPrimaryAccent = Color(0xFF0D3B8E); // Header/Banner blue
  
  // --- Light Mode Palette ---
  static const Color lightScaffoldBackground = Color(0xFFF4F6F9); // Light slate/blue grey
  static const Color lightBackgroundDeep = Color(0xFFE2E8F0); // Deeper light grey
  static const Color lightSurface = Color(0xFFFFFFFF); // Pure white surface
  static const Color lightSurfaceLight = Color(0xFFF8FAFC); // Off-white surface
  static const Color lightSurfaceMuted = Color(0xFFE2E8F0); // Muted light grey
  static const Color lightPrimary = Color(0xFF1565C0); // Royal blue
  static const Color lightPrimaryDark = Color(0xFF0D47A1); // Deep blue
  static const Color lightPrimaryLight = Color(0xFF03A9F4); // Light blue
  static const Color lightPrimaryAccent = Color(0xFFB3E5FC); // Soft sky blue

  // --- Shared Colors (Accents, Status, Neutral) ---
  static const Color gold = Color(0xFFFFD54F); // Gold/Coin yellow
  static const Color yellowAccent = Color(0xFFFFCA28); // Bright gold
  static const Color yellowLight = Color(0xFFFFE082); // Soft yellow
  static const Color brightYellow = Color(0xFFFFEB3B); // Laser yellow
  
  static const Color success = Color(0xFF2E7D32); // Green
  static const Color error = Color(0xFFC62828); // Red
  static const Color warning = Color(0xFFFF9800); // Orange
  static const Color info = Color(0xFF039BE5); // Sky blue
  static const Color teal = Color(0xFF00897B); // Teal

  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color darkGrey = Color(0xFF333333);
  static const Color lightGrey = Color(0xFFE0E0E0);
  static const Color white70 = Colors.white70;
  static const Color white60 = Colors.white60;
  static const Color white54 = Colors.white54;
  static const Color white30 = Colors.white30;
  static const Color white10 = Colors.white10;

  // --- Static Defaults (for non-context usage) ---
  static const Color scaffoldBackground = Colors.blue;
  static const Color primary = darkPrimary;
  static const Color primaryDark = darkPrimaryDark;
  static const Color primaryLight = darkPrimaryLight;
  static const Color primaryAccent = darkPrimaryAccent;

  static const List<Color> avatarPalette = [
    Color(0xFFE57373), // red
    Color(0xFFF06292), // pink
    Color(0xFFBA68C8), // purple
    Color(0xFF9575CD), // deep purple
    Color(0xFF7986CB), // indigo
    Color(0xFF64B5F6), // blue
    Color(0xFF4FC3F7), // light blue
    Color(0xFF4DD0E1), // cyan
    Color(0xFF4DB6AC), // teal
    Color(0xFF81C784), // green
    Color(0xFFAED581), // light green
    Color(0xFFFF8A65), // deep orange
    Color(0xFFA1887F), // brown
    Color(0xFF90A4AE), // blue grey
  ];

  // Custom transparent/alpha colors
  static Color primaryLightAlpha(double alpha) => primaryLight.withValues(alpha: alpha);
  static Color primaryAlpha(double alpha) => primary.withValues(alpha: alpha);
  static Color primaryAccentAlpha(double alpha) => primaryAccent.withValues(alpha: alpha);
  static Color scaffoldBackgroundAlpha(double alpha) => scaffoldBackground.withValues(alpha: alpha);
}

