/*import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class Box extends PositionComponent {
  final Vector2 topLeft;
  final Vector2 bottomRight;
  final Vector2 center;
  final String player;
  final Color color;
  final double borderRadius;
  final double innerPadding;

  Box({
    required this.topLeft,
    required this.bottomRight,
    required this.center,
    required this.player,
    required this.color,
    this.borderRadius = 12.0,
    this.innerPadding = 10.0,
  });

  @override
  void render(Canvas canvas) {
    final Paint paint = Paint()..color = color;

    // ✅ Check if inner box dimensions are valid
    final double width = (bottomRight.x - topLeft.x) - (innerPadding * 2);
    final double height = (bottomRight.y - topLeft.y) - (innerPadding * 2);

    if (width <= 0 || height <= 0) {
      print("⚠️ Invalid Box Size -> Width: $width, Height: $height");
      return; // 🔥 Skip rendering if size is invalid
    }

    final Rect innerRect = Rect.fromCenter(
      center: Offset(center.x, center.y),
      width: width,
      height: height,
    );

    print("📦 Rendering Box -> Center: $center | Size: $width x $height");

    // ✅ Proper Rounded Rectangle
    final RRect rrect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(borderRadius),
    );

    canvas.drawRRect(rrect, paint);

    // ✅ Text Inside Box
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: player,
        style: TextStyle(
          color: Colors.white,
          fontSize: width / 3.5,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final Offset textOffset = Offset(
      center.x - textPainter.width / 2,
      center.y - textPainter.height / 2,
    );

    textPainter.paint(canvas, textOffset);
  }
}
*/
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class Box extends PositionComponent {
  final Vector2 topLeft;
  final Vector2 bottomRight;
  final Vector2 center;
  final String player;
  final Color color;
  final double borderRadius;
  final double innerPadding;

  Box({
    required this.topLeft,
    required this.bottomRight,
    required this.center,
    required this.player,
    required this.color,
    this.borderRadius = 12.0,
    this.innerPadding = 10.0,
 
 
  });

  /*@override
  void render(Canvas canvas) {
    final Paint paint = Paint()..color = color;

    // ✅ Outer Box (Rounded)
    final Rect outerRect = Rect.fromPoints(
      topLeft.toOffset(),
      bottomRight.toOffset(),
    );

    final RRect outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(borderRadius),
    );

    // 🔥 Shadow Effect for Outer Box
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.2)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6.0);

    canvas.drawRRect(outerRRect, shadowPaint);

    canvas.drawRRect(outerRRect, paint);

    // ✅ Inner Box (With Padding)
    final Rect innerRect = Rect.fromCenter(
      center: Offset(center.x, center.y),
      width: (bottomRight.x - topLeft.x) - (innerPadding * 2),
      height: (bottomRight.y - topLeft.y) - (innerPadding * 2),
    );

    final RRect innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(borderRadius * 0.7),//🔥 Smoother Inner Rounding
    );

    final Paint innerPaint = Paint()





    ..shader=LinearGradient(
      colors: [Colors.black.withOpacity(0.15),Colors.transparent],
begin: Alignment.topLeft,
end: Alignment.bottomRight   
    ).createShader(innerRect);
    canvas.drawRRect(innerRRect, innerPaint);

    // ✅ Text Inside Box
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: player,
        style: TextStyle(
          color: Colors.white,
          fontSize: (bottomRight.x - topLeft.x) / 3.5,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final Offset textOffset = Offset(
      center.x - textPainter.width / 2,
      center.y - textPainter.height / 2,
    );

    textPainter.paint(canvas, textOffset);
    
    // ✅ Big Dot on Top of Box (Smooth & Visible)
    final Paint dotPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.blueAccent, Colors.lightBlue.shade300],
      ).createShader(Rect.fromCircle(center: Offset(center.x, topLeft.y - 8), radius: 6));

    // 🔥 Soft Glow Effect Around Dot
    final Paint glowPaint = Paint()
      ..color = Colors.blueAccent.withOpacity(0.4)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12.0);

    canvas.drawCircle(Offset(center.x, topLeft.y - 8), 10, glowPaint);
   
   
    canvas.drawCircle(Offset(center.x, topLeft.y - 8), 6, dotPaint);

    // ✅ Circular Border Around Box (Smoother Stroke)
    final Paint borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawRRect(outerRRect, borderPaint);
  }
}
*/
}
