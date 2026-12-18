import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;

class Box extends PositionComponent {
  final vmath.Vector2 topLeft;
  final vmath.Vector2 bottomRight;

  final String player;
  final Color color;
  final double borderRadius;
  final double innerPadding;
  final DateTime createdAt;
  final bool animate;

  Box({
    required this.topLeft,
    required this.bottomRight,
    required this.player,
    required this.color,
    this.borderRadius = 12.0,
    this.innerPadding = 10.0,
    this.animate = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
