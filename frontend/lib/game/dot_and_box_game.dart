/*
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/src/components/core/component.dart';
import 'package:flutter/material.dart';

class DotsAndBoxesGame extends FlameGame with TapDetector {
  final int gridSize = 5;
  final List<Vector2> dots = [];
  final List<CustomLineComponent> lines = [];

  @override
  Future<void> onLoad() async {
    add(BoardComponent(gridSize: gridSize) as Component);
  }

  @override
  void onTapDown(TapDownDetails details) {
    final tappedPosition = details.localPosition;
    final nearestDot = findNearestDot(Vector2(tappedPosition.dx, tappedPosition.dy));

    if (nearestDot != null) {
      final closestLine = findNearestLine(nearestDot);
      if (closestLine != null) {
        addLine(closestLine);
      }
    }
  }

  Vector2? findNearestDot(Vector2 position) {
    return dots.reduce((a, b) => a.distanceTo(position) < b.distanceTo(position) ? a : b);
  }

  CustomLineComponent? findNearestLine(Vector2 dot) {
    final horizontalNeighbor = dots.firstWhereOrNull((d) => (d.x - dot.x).abs() == 50 && d.y == dot.y);
    final verticalNeighbor = dots.firstWhereOrNull((d) => (d.y - dot.y).abs() == 50 && d.x == dot.x);

    if (horizontalNeighbor != null) {
      return CustomLineComponent(
        start: dot,
        end: horizontalNeighbor,
        paint: Paint()..color = Colors.blue,
      );
    } else if (verticalNeighbor != null) {
      return CustomLineComponent(
        start: dot,
        end: verticalNeighbor,
        paint: Paint()..color = Colors.blue,
      );
    }
    return null;
  }

  void addLine(CustomLineComponent line) {
    if (!lines.contains(line)) {
      lines.add(line);
      add(line);
    }
  }
}

class BoardComponent extends Component with HasGameRef<DotsAndBoxesGame> {
  final int gridSize;

  BoardComponent({required this.gridSize});

  @override
  Future<void> onLoad() async {
    final double dotSpacing = 50.0;
    final double dotSize = 10.0;

    final screenCenter = gameRef.size / 2;
    final offsetX = (gridSize - 1) * dotSpacing / 2;
    final offsetY = (gridSize - 1) * dotSpacing / 2;

    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        final position = screenCenter + Vector2(i * dotSpacing - offsetX, j * dotSpacing - offsetY);
        gameRef.dots.add(position);
        add(DotComponent(position: position, size: dotSize));
      }
    }
  }
}

class DotComponent extends CircleComponent {
  DotComponent({required Vector2 position, required double size})
      : super(
          radius: size / 2,
          position: position,
          paint: Paint()..color = Colors.green,
        );
}

class CustomLineComponent extends Component {
  final Vector2 start;
  final Vector2 end;
  final Paint paint;

  CustomLineComponent({required this.start, required this.end, required this.paint});

  @override
  void render(Canvas canvas) {
    canvas.drawLine(start.toOffset(), end.toOffset(), paint);
  }
}

extension ListUtils<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

// Ab ye code Flutter Flame ke version 1.22.0 ke liye ready hai! 🚀
*/