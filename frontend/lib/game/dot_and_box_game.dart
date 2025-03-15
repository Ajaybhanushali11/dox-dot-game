import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;

class DotsAndBoxesGame extends FlameGame with TapDetector {
  late List<vmath.Vector2> dots;
  late List<Line> lines;
  List<Box> completedBoxes = [];
  bool isPlayer1Turn = true;
  String turnMessage = "Player 1's Turn";
  Random random = Random();
  int gridSize = 4;
  double spacing = 100;
  int scorePlayer = 0;
  int scoreComputer = 0;

  @override
  Color backgroundColor() => Colors.white;

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _initializeGame();
  }

  void _initializeGame() {
    dots = [];
    lines = [];
    completedBoxes = [];
    double offsetX = (size.x - (gridSize - 1) * spacing) / 2;
    double offsetY = (size.y - (gridSize - 1) * spacing) / 2;

    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        dots.add(vmath.Vector2(offsetX + i * spacing, offsetY + j * spacing));
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final dotPaint = Paint()..color = Colors.blue;

    for (final box in completedBoxes) {
      final paint = Paint()
        ..color = box.player == 'P'
            ? Colors.blue.withOpacity(0.5)
            : Colors.red.withOpacity(0.5);
      canvas.drawRect(
          Rect.fromPoints(box.topLeft.toOffset(), box.bottomRight.toOffset()),
          paint);
    }

    for (final dot in dots) {
      canvas.drawCircle(Offset(dot.x, dot.y), 5, dotPaint);
    }

    for (final line in lines) {
      final linePaint = Paint()
        ..color = line.color
        ..strokeWidth = 5;
      canvas.drawLine(line.start.toOffset(), line.end.toOffset(), linePaint);
    }

    for (final box in completedBoxes) {
      TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: box.player,
          style: TextStyle(
              fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
          canvas,
          Offset(box.center.x - textPainter.width / 2,
              box.center.y - textPainter.height / 2));
      TextPainter scorePainter = TextPainter(
        text: TextSpan(
          text: "Player: $scorePlayer    Computer: $scoreComputer",
          style: TextStyle(
              fontSize: 20, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      );
      scorePainter.layout();
      scorePainter.paint(canvas, Offset(10, 10));
    }
  }

  @override
  void onTapDown(TapDownInfo info) {
    if (!isPlayer1Turn) return;

    final touchPoint = info.eventPosition.global;
    final nearestLine = _findNearestLine(touchPoint);

    if (nearestLine != null &&
        !_lineExists(nearestLine.start, nearestLine.end)) {
      lines.add(Line(
          start: nearestLine.start, end: nearestLine.end, color: Colors.blue));

      bool boxCompleted = _checkForCompletedBoxes('P');
      if (!boxCompleted) {
        _togglePlayerTurn();
      }
    }
    // ✅ **Yahan Call Karo**
    _checkGameOver();
  }

  Line? _findNearestLine(vmath.Vector2 point) {
    const double threshold = 30.0;
    for (var dot1 in dots) {
      for (var dot2 in dots) {
        if (_isValidLine(dot1, dot2) &&
            !_lineExists(dot1, dot2) &&
            vmath.Vector2((dot1.x + dot2.x) / 2, (dot1.y + dot2.y) / 2)
                    .distanceTo(point) <
                threshold) {
          return Line(start: dot1, end: dot2, color: Colors.black);
        }
      }
    }
    return null;
  }

  bool _lineExists(vmath.Vector2 start, vmath.Vector2 end) {
    return lines.any((line) =>
        (line.start == start && line.end == end) ||
        (line.start == end && line.end == start));
  }

  bool _isValidLine(vmath.Vector2 dot1, vmath.Vector2 dot2) {
    double dx = (dot1.x - dot2.x).abs();
    double dy = (dot1.y - dot2.y).abs();
    const double tolerance = 1.0; // Small margin of error

    return (dot1.x == dot2.x &&
            (dy - spacing).abs() <
                tolerance) || //✅ Fix: Condition me ek tolerance factor add karo:

        // Vertical line check
        (dot1.y == dot2.y &&
            (dx - spacing).abs() < tolerance); // Horizontal line check
  }

  void _togglePlayerTurn() {
    if (isPlayer1Turn) {
      turnMessage = "Computer's Turn";
      isPlayer1Turn = false;
      Future.delayed(Duration(milliseconds: 500), _computerMove);
    } else {
      turnMessage = "Player 1's Turn";
      isPlayer1Turn = true;
    }
  }

  bool _checkForCompletedBoxes(String player) {
    bool boxCompleted = false;
    for (int i = 0; i < gridSize - 1; i++) {
      for (int j = 0; j < gridSize - 1; j++) {
        vmath.Vector2 topLeft = dots[i * gridSize + j];
        vmath.Vector2 topRight = dots[i * gridSize + j + 1];
        vmath.Vector2 bottomLeft = dots[(i + 1) * gridSize + j];
        vmath.Vector2 bottomRight = dots[(i + 1) * gridSize + j + 1];

        if (_lineExists(topLeft, topRight) &&
            _lineExists(topRight, bottomRight) &&
            _lineExists(bottomRight, bottomLeft) &&
            _lineExists(bottomLeft, topLeft)) {
          if (!completedBoxes.any((box) =>
              box.center ==
              vmath.Vector2((topLeft.x + bottomRight.x) / 2,
                  (topLeft.y + bottomRight.y) / 2))) {
            completedBoxes.add(Box(
                topLeft: topLeft,
                bottomRight: bottomRight,
                center: vmath.Vector2((topLeft.x + bottomRight.x) / 2,
                    (topLeft.y + bottomRight.y) / 2),
                player: player));

            // ✅ **Score Update Karo**
            if (player == 'P') {
              scorePlayer++; // Player ka score badhao
            } else {
              scoreComputer++; // Computer ka score badhao
            }

            boxCompleted = true;
          }
        }
      }
    }
    // ✅ **Yahan Call Karo**
    _checkGameOver();

    return boxCompleted;
  }

  void _checkGameOver() {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      String winner;
      if (scorePlayer > scoreComputer) {
        winner = "🎉 Player 1 Wins!";
      } else if (scoreComputer > scorePlayer) {
        winner = "🤖 Computer Wins!";
      } else {
        winner = "🤝 It's a Draw!";
      }

      showDialog(
        context: buildContext!,
        builder: (context) {
          return AlertDialog(
            title: Text("Game Over"),
            content: Text(
                "Final Score:\nPlayer 1: $scorePlayer\nComputer: $scoreComputer\n\n$winner"),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _initializeGame(); // Reset game
                },
                child: Text("Play Again"),
              ),
            ],
          );
        },
      );
    }
  }

  void _computerMove() {
    List<Line> bestMoves = [];

    List<Line> validLines = [];

    for (var dot1 in dots) {
      for (var dot2 in dots) {
        if (_isValidLine(dot1, dot2) && !_lineExists(dot1, dot2)) {
          validLines.add(Line(start: dot1, end: dot2, color: Colors.red));

          if (_checkForCompletedBoxes('C')) {
            bestMoves.add(Line(start: dot1, end: dot2, color: Colors.red));
          }
        }
      }
    }

    if (bestMoves.isNotEmpty) {
      lines.add(bestMoves[random.nextInt(bestMoves.length)]);
    } else if (validLines.isNotEmpty) {
      lines.add(validLines[random.nextInt(validLines.length)]);
    } else {
      return;
    }

    bool boxCompleted = _checkForCompletedBoxes('C');
    if (boxCompleted) {
      Future.delayed(Duration(milliseconds: 500), _computerMove);
    } else {
      _togglePlayerTurn();
    }
  }
}

class Line {
  final vmath.Vector2 start;
  final vmath.Vector2 end;
  final Color color;
  Line({required this.start, required this.end, required this.color});
}

class Box {
  final vmath.Vector2 topLeft;
  final vmath.Vector2 bottomRight;
  final vmath.Vector2 center;
  final String player;
  Box(
      {required this.topLeft,
      required this.bottomRight,
      required this.center,
      required this.player});
}
