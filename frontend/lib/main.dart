import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

void main() {
  runApp(GameWidget(game: DotsAndBoxesGame()));
}

class DotsAndBoxesGame extends FlameGame {
  late List<Vector2> dots;
  late List<Line> lines;

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _initializeGame();
  }

  void _initializeGame() {
    dots = [];
    lines = [];
    
    // Create a 4x4 grid of dots
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        dots.add(Vector2(i * 100 + 50, j * 100 + 50));
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final dotPaint = Paint()..color = Colors.blue;
    final linePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 5;

    // Draw dots
    for (final dot in dots) {
      canvas.drawCircle(Offset(dot.x, dot.y), 5, dotPaint);
    }

    // Draw lines
    for (final line in lines) {
      canvas.drawLine(line.start.toOffset(), line.end.toOffset(), linePaint);
   
    }
  }

  @override
  void onTapDown(TapDownInfo info) {
    final touchPoint = info.eventPosition.global;

    // Find the nearest dot
    final nearestDot = _findNearestDot(touchPoint);
    if (nearestDot != null) {
      final horizontalNeighbor = Vector2(nearestDot.x + 100, nearestDot.y);
      final verticalNeighbor = Vector2(nearestDot.x, nearestDot.y + 100);

      // Add a line if it connects two existing dots
      if (dots.contains(horizontalNeighbor)) {
        lines.add(Line(start: nearestDot, end: horizontalNeighbor));
      } else if (dots.contains(verticalNeighbor)) {
        lines.add(Line(start: nearestDot, end: verticalNeighbor));
      }
    }
  }

  Vector2? _findNearestDot(Vector2 point) {
    const double threshold = 20.0;
    for (final dot in dots) {
      if (dot.distanceTo(point) < threshold) {
        return dot;
      }
    }
    return null;
  }
}

class Line {
  final Vector2 start;
  final Vector2 end;

  Line({required this.start, required this.end});
}

extension Vector2Extension on Vector2 {
  Offset toOffset() => Offset(x, y);
}

// This code will render dots, allow you to tap to draw horizontal/vertical lines, and handle nearest-dot detection.
// Let me know if you want me to add box-completion logic or player turn tracking! 🎯