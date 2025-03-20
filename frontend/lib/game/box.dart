import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class Box extends PositionComponent {
  final Vector2 topLeft;
  final Vector2 bottomRight;
  final Vector2 center;
  final String player;
  final Color color;
  final double borderRadius;
  final double innerPadding; // Inner Padding for small box

  Box({
    required this.topLeft,
    required this.bottomRight,
    required this.center,
    required this.player,
    required this.color,
    this.borderRadius = 10.0, // Make border radius smooth
    this.innerPadding = 15.0,
  });

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = color;

    // ✅ Inner Box Padding (Increase to shrink)
    final innerRect = Rect.fromPoints(
      Offset(topLeft.x + innerPadding / 2, topLeft.y + innerPadding / 2),
      Offset(
          bottomRight.x - innerPadding / 2, bottomRight.y - innerPadding / 2),
    );

    final rrect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(borderRadius),
    );

    canvas.drawRRect(rrect, paint);

    // ✅ Draw Player Name (Centered)
    final textPainter = TextPainter(
      text: TextSpan(
        text: player,
        style: TextStyle(
          color: Colors.white,
          fontSize: (innerRect.width) / 3.0, // Smaller Font
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final textOffset = Offset(
      center.x - textPainter.width / 2,
      center.y - textPainter.height / 2,
    );

    textPainter.paint(canvas, textOffset);
  }
}
