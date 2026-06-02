import 'package:shared_preferences/shared_preferences.dart';

class TutorialHelper {
  static const String _firstTimeKey = 'first_time_computer_mode';

  /// ✅ Check karo ki ye first-time hai ya nahi
  static Future<bool> isFirstTimeComputerMode() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_firstTimeKey) ?? true; // Default: True (First Time)
  }

  /// ✅ Jab tutorial complete ho jaye to save karo
  static Future<void> setTutorialShown() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_firstTimeKey, false);
  }
}
/*import 'dart:math';

import 'package:flutter/material.dart';

import 'dot_and_box_game.dart';
import 'line.dart';

class ComputerAI {
  static final Random random = Random();

  static void makeMove(DotsAndBoxesGame game) {
    if (!game.hasValidMove()) {
      print("❌ No valid moves left for AI. Checking game over...");
      game.checkGameOver();
      return;
    }

    Line? bestMove;

    // 🔍 Step 1: Check for a move that completes a box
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
      game.onUpdateUI();

      Future.delayed(Duration(milliseconds: 500), () {
        bool boxCompleted = game.checkForCompletedBoxes('C');

        if (!boxCompleted) {
          print("✅ AI did NOT complete a box, switching to Player 1.");
          game.isPlayer1Turn = true;
        } else {
          print("🚀 AI completed a box! AI gets another move.");
        }

        game.onUpdateUI();

        // 🔁 Step 4: If AI still has the turn, play again
        if (!game.isPlayer1Turn) {
          Future.delayed(Duration(milliseconds: 500), () {
            makeMove(game);
          });
        }
      });
    }
  }
}
*/ /*
import 'dart:math';

import 'package:flutter/material.dart';

import 'dot_and_box_game.dart';
import 'line.dart';

class ComputerAI {
  static final Random random = Random();

  static void makeMove(DotsAndBoxesGame game) {
    if (!game.hasValidMove()) {
      print("❌ No valid moves left for AI. Checking game over...");
      game.checkGameOver();
      return;
    }

    Line? bestMove;

    // 🔍 Step 1: Check for a move that completes a box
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
      game.onUpdateUI();

      Future.delayed(Duration(milliseconds: 500), () {
        bool boxCompleted = game.checkForCompletedBoxes('C');

        if (boxCompleted) {
          print("🚀 AI completed a box! AI gets another move.");
          makeMove(game); // 🔁 AI plays again ONLY if it completed a box
        } else {
          print("✅ AI did NOT complete a box, switching to Player 1.");
          game.isPlayer1Turn = true;
          game.onUpdateUI();
        }
      });
    }
  }
}*//*
import 'dart:math';

import 'package:flutter/material.dart';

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
*/