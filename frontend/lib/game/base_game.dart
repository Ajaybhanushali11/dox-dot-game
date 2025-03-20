import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;
import 'box.dart';
import 'line.dart';

abstract class BaseDotsAndBoxesGame extends FlameGame {
  late List<vmath.Vector2> dots;
  late List<Line> lines;
  List<Box> completedBoxes = [];
  int gridSize = 5;
  double spacing = 100;
  int scorePlayer = 0;
  int scoreOpponent = 0;
  ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0);

  void initializeGame() {
    dots = [];
    lines = [];
    completedBoxes = [];
    scorePlayer = 0;
    scoreOpponent = 0;
    double minDimension = min(size.x, size.y);
    double padding = minDimension * 0.1;
    double availableSize = minDimension - padding;
    spacing = availableSize / (gridSize - 0.5);

    double boardWidth = spacing * (gridSize - 1);
    double boardHeight = spacing * (gridSize - 1);
    double offsetX = (size.x - boardWidth) / 2;
    double offsetY = (size.y - boardHeight) / 2;

    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        dots.add(vmath.Vector2(offsetX + i * spacing, offsetY + j * spacing));
      }
    }
  }

  void updateScore() {
    scoreNotifier.value = scorePlayer;
  }

  void checkGameOver(BuildContext context) {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      String winner = (scorePlayer > scoreOpponent)
          ? "🎉 Player Wins!"
          : (scoreOpponent > scorePlayer)
              ? "🤖 Computer Wins!"
              : "🤝 It's a Draw!";

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text("Game Over"),
            content: Text("Final Score:\nPlayer: $scorePlayer\nOpponent: $scoreOpponent\n\n$winner"),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  initializeGame();
                },
                child: Text("Play Again"),
              ),
            ],
          );
        },
      );
    }
  }
}
