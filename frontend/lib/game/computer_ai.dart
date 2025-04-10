/*import 'dart:math';

import 'package:flutter/material.dart';

import 'dot_and_box_game.dart';
import 'line.dart';

class ComputerAI {
  static final Random random = Random();

  static bool makeMove(DotsAndBoxesGame game) {
    //  game.currentPlayer = 'C'; // 🔥 AI चाल शुरू करते ही सेट करो

    if (!game.hasValidMove()) {
      game.checkGameOver();
      return false;
    }

    final completingMoves = _findSingleBoxCompletingMoves(game);
    if (completingMoves.isNotEmpty) {
      return _executeMove(
          game, completingMoves[random.nextInt(completingMoves.length)]);
    }

    final blockingMoves = _findBlockingMoves(game);
    if (blockingMoves.isNotEmpty) {
      return _executeMove(
          game, blockingMoves[random.nextInt(blockingMoves.length)]);
    }

    final safeMoves = _findSafeMoves(game);
    if (safeMoves.isNotEmpty) {
      return _executeMove(game, safeMoves.first);
    }

    final allMoves = _findAllValidMoves(game);
    if (allMoves.isNotEmpty) {
      return _executeMove(game, allMoves[random.nextInt(allMoves.length)]);
    }

    return false;
  }

  static bool _executeMove(DotsAndBoxesGame game, Line move) {
    print("🤖 AI playing move: ${move.start} -> ${move.end}");
    game.lines.add(move);
    // game.onUpdateUI();

    bool boxCompleted = game.checkForCompletedBoxes('C');
    print("🔥 AI Box Completion Status: $boxCompleted");

    if (boxCompleted) {
      print("🚀 AI completed a box! Taking another turn...");
      Future.delayed(Duration(milliseconds: 300), () {
        // ⏳ Delay to simulate AI thinking
        makeMove(game);
      });
      return true;
    } else {
      print("✅ AI did NOT complete a box, switching turn.");
      game.togglePlayerTurn();
      return false;
    }
  }

/*
  static bool _executeMove(DotsAndBoxesGame game, Line move) {
    print("🤖 AI playing move: ${move.start} -> ${move.end}");
    game.lines.add(move);
    game.onUpdateUI();

    bool boxCompleted = game.checkForCompletedBoxes('C');
    print("🔥 AI Box Completion Status: $boxCompleted"); // ✅ Debug Print

    if (boxCompleted) {
      print("🚀 AI completed a box! Taking another turn...");

      makeMove(game); // ✅ Only call if AI still has moves

      return true; // ✅ AI completed a box
    } else {
      print("✅ AI did NOT complete a box, switching turn.");

      // Future.delayed(Duration(milliseconds: 500), () {
      game.togglePlayerTurn();
      // });
      return boxCompleted; // ✅ No box completed
    }
    
  }
*/
  /* static bool _executeMove(DotsAndBoxesGame game, Line move) {
    print("🤖 AI playing move: ${move.start} -> ${move.end}");
    game.lines.add(move);
    game.onUpdateUI();

    bool boxCompleted = game.checkForCompletedBoxes('C');

    if (boxCompleted) {
      print("🚀 AI completed a box! Taking another turn...");
      Future.delayed(Duration(milliseconds: 500), () {
        makeMove(game); // Recursive call for another turn
      });
      return true; // ✅ Return true when box is completed
    } else {
      print("✅ AI did NOT complete a box, switching turn.");
      game.togglePlayerTurn();
      return false; // ✅ Return false when no box completed
    }
  }
*/
  static List<Line> _findSingleBoxCompletingMoves(DotsAndBoxesGame game) {
    final moves = <Line>[];
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          final move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          bool completesBox = game.checkForCompletedBoxes("C");
          game.lines.remove(move);

          if (completesBox) {
            moves.add(move);
          }
        }
      }
    }
    return moves;
  }

  static List<Line> _findBlockingMoves(DotsAndBoxesGame game) {
    final moves = <Line>[];
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          final move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          bool preventsOpponent = !game.checkForCompletedBoxes("P");
          game.lines.remove(move);

          if (preventsOpponent) {
            moves.add(move);
          }
        }
      }
    }
    return moves;
  }

  static List<Line> _findSafeMoves(DotsAndBoxesGame game) {
    final moves = <Line>[];
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          final move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          bool isSafe = !game.checkForCompletedBoxes("P");
          game.lines.remove(move);

          if (isSafe) {
            moves.add(move);
          }
        }
      }
    }
    return moves;
  }

  static List<Line> _findAllValidMoves(DotsAndBoxesGame game) {
    final moves = <Line>[];
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          moves.add(Line(start: dot1, end: dot2, color: Colors.red));
        }
      }
    }
    return moves;
  }
}
*/ // is code me turn me issu ho rha he
import 'dart:math';

import 'package:flutter/material.dart';

import '../component/audio_helper.dart';
import 'dot_and_box_game.dart';
import 'line.dart';

class ComputerAI {
  static final Random random = Random();

  static bool makeMove(DotsAndBoxesGame game) {
    if (!game.hasValidMove()) {
      print("❌ No valid moves left for AI. Checking game over...");
      game.checkGameOver();
      return false; // ✅ Return false if no move available
    }

    Line? bestMove;

    // 🔍 Step 1: Try to complete a box
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          bestMove = Line(start: dot1, end: dot2, color: Colors.red);
          break;
        }
      }
      if (bestMove != null) break;
    }

    // 🛠️ Step 2: If no box-closing move, play any valid move
    if (bestMove == null) {
      List<Line> validMoves = [];

      for (var dot1 in game.dots) {
        for (var dot2 in game.dots) {
          if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
            validMoves.add(Line(start: dot1, end: dot2, color: Colors.red));
          }
        }
      }
      if (validMoves.isNotEmpty) {
        bestMove = validMoves[random.nextInt(validMoves.length)];
      }
    }

    // 🎯 Step 3: Apply the best move and update the game
    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);

      AudioHelper.playLineTapSound(false); // false = player 2 / AI

      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');

      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(
              game); // ✅ AI dobara move lega jab tak box complete hota rahe
        });
      } else {
        game.togglePlayerTurn(); // ✅ AI box complete nahi kare to turn switch
      }

      return boxCompleted;
    }

    return false;
  }
}
