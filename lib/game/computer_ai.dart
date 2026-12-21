import 'dart:math';

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;
import 'dot_and_box_game.dart';
import '../component/audio_helper.dart';
import 'line.dart';

class ComputerAI {
  static final Random random = Random();

  static bool makeMove(DotsAndBoxesGame game) {
    if (!game.hasValidMove()) {
      print("❌ No valid moves left for AI. Checking game over...");
      game.checkGameOver();
      return false;
    }

    Line? bestMove = _findLineThatCompletesBox(game);

    if (bestMove == null) {
      bestMove = _findSafeMove(game);
    }

    if (bestMove == null) {
      bestMove = _findSmartAdvanceMove(game);
    }

    if (bestMove == null) {
      List<Line> allMoves = _findAllValidMoves(game);
      if (allMoves.isNotEmpty) {
        allMoves.shuffle();
        for (final move in allMoves) {
          game.lines.add(move);
          int risk = _countBoxesWithLine(game, move);
          game.lines.remove(move);

          if (risk <= 1) {
            bestMove = move;
            break;
          }
        }
        bestMove ??= allMoves.first; // fallback to any
      }
    }

    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);
      AudioHelper.playLineTapSound(false);
      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');
      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        game.resetTurnTimer();
        game.uiUpdateNotifier.value++;
        game.onUpdateUI();
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (game.isGameActive && game.isAITurn) {
            makeMove(game);
          }
        });
      } else {
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (game.isGameActive && game.isAITurn) {
            game.togglePlayerTurn();
          }
        });
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var bottomLeft = game.dots[i * game.gridSize + j + 1];
        var topRight = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomLeft, end: bottomRight, color: Colors.red),
          Line(start: topLeft, end: bottomLeft, color: Colors.red),
        ];

        int existingLines = 0;
        Line? missingLine;

        for (var line in boxSides) {
          if (game.lineExists(line.start, line.end)) {
            existingLines++;
          } else {
            missingLine = line;
          }
        }

        if (existingLines == 3 && missingLine != null) {
          return missingLine;
        }
      }
    }
    return null;
  }

  static Line? _findSafeMove(DotsAndBoxesGame game) {
    List<Line> safeMoves = [];
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          Line move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          int danger = _countBoxesWithLine(game, move);
          game.lines.remove(move);

          if (danger == 0) safeMoves.add(move);
        }
      }
    }
    if (safeMoves.isNotEmpty) {
      safeMoves.shuffle();
      return safeMoves.first;
    }
    return null;
  }

  static Line? _findSmartAdvanceMove(DotsAndBoxesGame game) {
    List<Line> potentialLines = [];
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var bottomLeft = game.dots[i * game.gridSize + j + 1];
        var topRight = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomLeft, end: bottomRight, color: Colors.red),
          Line(start: topLeft, end: bottomLeft, color: Colors.red),
        ];

        List<Line> missing = [];
        for (var line in boxSides) {
          if (!game.lineExists(line.start, line.end)) {
            missing.add(line);
          }
        }

        if (missing.length == 2) {
          for (var line in missing) {
            game.lines.add(line);
            int risk = _countBoxesWithLine(game, line);
            game.lines.remove(line);
            if (risk == 0) potentialLines.add(line);
          }
        }
      }
    }
    if (potentialLines.isNotEmpty) {
      potentialLines.shuffle();
      return potentialLines.first;
    }
    return null;
  }

  static List<Line> _findAllValidMoves(DotsAndBoxesGame game) {
    final allMoves = <Line>[];

    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          allMoves.add(Line(start: dot1, end: dot2, color: Colors.red));
        }
      }
    }

    return allMoves;
  }

  static int _countBoxesWithLine(DotsAndBoxesGame game, Line newLine) {
    int count = 0;
    game.lines.add(newLine);

    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var bottomLeft = game.dots[i * game.gridSize + j + 1];
        var topRight = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var sides = [
          [topLeft, topRight],
          [topRight, bottomRight],
          [bottomLeft, bottomRight],
          [topLeft, bottomLeft],
        ];

        int present = 0;
        for (var pair in sides) {
          if (game.lineExists(pair[0], pair[1])) present++;
        }

        if (present == 3) {
          count++;
        }
      }
    }

    game.lines.remove(newLine);
    return count;
  }
}
