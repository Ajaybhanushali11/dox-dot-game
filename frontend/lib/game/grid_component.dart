import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class GridComponent extends PositionComponent {
  List<List<int>> horizontalLines;
  List<List<int>> verticalLines;
  List<List<int>> boxes;
  FlameGame? game;

  GridComponent({
    required this.horizontalLines,
    required this.verticalLines,
    required this.boxes,
    this.game,
    required camera,
  }) {
    size = Vector2(500, 500);
  }

  @override
  void render(Canvas canvas) {
    final dotPaint = Paint()..color = Colors.black;
    final playerLinePaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 5;
    final computerLinePaint = Paint()
      ..color = Colors.red
      ..strokeWidth = 5;

    // Grid lines and dots
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        // Draw dots
        canvas.drawCircle(Offset(j * 100 + 50, i * 100 + 50), 8, dotPaint);

        // Horizontal lines with bounds check
        if (i < horizontalLines.length && j < horizontalLines[i].length) {
          if (j < 4 && horizontalLines[i][j] != 0) {
            canvas.drawLine(
              Offset(j * 100 + 50, i * 100 + 50),
              Offset((j + 1) * 100 + 50, i * 100 + 50),
              horizontalLines[i][j] == 1 ? playerLinePaint : computerLinePaint,
            );
          }
        }

        // Vertical lines with bounds check
        if (i < verticalLines.length && j < verticalLines[i].length) {
          if (i < 4 && verticalLines[i][j] != 0) {
            canvas.drawLine(
              Offset(j * 100 + 50, i * 100 + 50),
              Offset(j * 100 + 50, (i + 1) * 100 + 50),
              verticalLines[i][j] == 1 ? playerLinePaint : computerLinePaint,
            );
          }
        }
      }
    }
  }

  void updateGrid(List<List<int>> newHorizontalLines,
      List<List<int>> newVerticalLines, List<List<int>> newBoxes) {
    horizontalLines = newHorizontalLines;
    verticalLines = newVerticalLines;
    boxes = newBoxes;

    // Force re-render by triggering a resize
    refresh();
  }

  void refresh() {
    if (game != null) {
      game?.camera.viewfinder.visibleGameSize = Vector2(500, 500);
      game?.camera.viewfinder.position = Vector2.zero();

      game?.onGameResize(game!.size);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // This method can be used to adjust the game size or reset the grid
    if (game != null) {
      game?.camera.viewport.position = Vector2.zero();
    }
  }
}
