// lib/models/menu_data.dart
//// is me ham store kar sakte he  data structure s(classes aur ye represent krta he objectts or entities ko)

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}

// Menu data (the list of menu items)
final List menuData = [
  MenuItem(
    icon: Icons.sports_esports_rounded,
    title: 'PLAY WITH MULTIPLAYER',
    subtitle: 'Quick online match',
    color: AppColors.primary,
  ),
  MenuItem(
    icon: Icons.people_alt_rounded,
    title: 'PLAY WITH FRIENDS',
    subtitle: 'Private room with friends',
    color: AppColors.primary,
  ),
  MenuItem(
    icon: Icons.computer,
    title: 'COMPUTER',
    subtitle: 'Single player',
    color: AppColors.primary,
  ),
  MenuItem(
    icon: Icons.gamepad,
    title: 'PASS & PLAY',
    subtitle: 'Local multiplayer',
    color: AppColors.primary,
  ),
];
