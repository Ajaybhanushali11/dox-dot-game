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
/*import 'dart:math';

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
*/

//
//
///
///isme 3 line vala logic work  kr rha he
/*import 'dart:math';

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
      return false;
    }

    Line? bestMove = _findLineThatCompletesBox(game);

    // 🔍 Step 1: Try to complete a box if possible
    if (bestMove == null) {
      bestMove = _findSafeMove(game);
    }

    // 🔍 Step 2: Fallback - random valid move
    if (bestMove == null) {
      List<Line> allMoves = _findAllValidMoves(game);
      if (allMoves.isNotEmpty) {
        bestMove = allMoves[random.nextInt(allMoves.length)];
      }
    }

    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);
      AudioHelper.playLineTapSound(false); // false = AI
      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');

      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(game);
        });
      } else {
        game.togglePlayerTurn();
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          Line move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          bool causesBox = game.checkForCompletedBoxes("P");
          game.lines.remove(move);

          if (!causesBox) return move;
        }
      }
    }
    return null;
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
*/
/// is  me rendo move bi leta he
/*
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
      return false;
    }

    Line? bestMove = _findLineThatCompletesBox(game);

    // 🔍 Step 1: Try to complete a box if possible
    if (bestMove == null) {
      bestMove = _findSafeMove(game);
    }

    // 🔍 Step 2: Advanced logic - avoid giving boxes in future
    if (bestMove == null) {
      bestMove = _findSmartAdvanceMove(game);
    }

    // 🔍 Step 3: Fallback - truly random valid move
    if (bestMove == null) {
      List<Line> allMoves = _findAllValidMoves(game);
      if (allMoves.isNotEmpty) {
        allMoves.shuffle();
        bestMove = allMoves.first;
      }
    }

    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);
      AudioHelper.playLineTapSound(false); // false = AI
      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');

      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(game);
        });
      } else {
        game.togglePlayerTurn();
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
          bool causesBox = game.checkForCompletedBoxes("P");
          game.lines.remove(move);

          if (!causesBox) safeMoves.add(move);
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
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
        ];

        List<Line> missing = [];
        for (var line in boxSides) {
          if (!game.lineExists(line.start, line.end)) {
            missing.add(line);
          }
        }

        if (missing.length >= 2) {
          potentialLines.addAll(missing);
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
*/
///
////// import 'dart:math';
/*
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
      return false;
    }

    Line? bestMove = _findLineThatCompletesBox(game);

    // 🔍 Step 1: Try to complete a box if possible
    if (bestMove == null) {
      bestMove = _findSafeMove(game);
    }

    // 🔍 Step 2: Smart move - avoid 3rd line of a box if not needed
    if (bestMove == null) {
      bestMove = _avoidCreatingThirdLine(game);
    }

    // 🔍 Step 3: Random fallback
    if (bestMove == null) {
      List<Line> allMoves = _findAllValidMoves(game);
      if (allMoves.isNotEmpty) {
        allMoves.shuffle();
        bestMove = allMoves.first;
      }
    }

    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);
      AudioHelper.playLineTapSound(false); // false = AI
      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');

      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(game);
        });
      } else {
        game.togglePlayerTurn();
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
          bool causesBox = game.checkForCompletedBoxes("P");
          game.lines.remove(move);

          if (!causesBox) safeMoves.add(move);
        }
      }
    }
    if (safeMoves.isNotEmpty) {
      safeMoves.shuffle();
      return safeMoves.first;
    }
    return null;
  }

  static Line? _avoidCreatingThirdLine(DotsAndBoxesGame game) {
    List<Line> potentialLines = [];
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
        ];

        List<Line> missing = [];
        for (var line in boxSides) {
          if (!game.lineExists(line.start, line.end)) {
            missing.add(line);
          }
        }

        if (missing.length == 3) continue; // avoid creating 3rd line
        if (missing.length >= 2) {
          potentialLines.addAll(missing);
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
*/

///
//////
/// all logic are work profesnal
///
/*import 'dart:math';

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
      return false;
    }

    Line? bestMove = _findLineThatCompletesBox(game);

    // 🔍 Step 1: Try to complete a box if possible
    if (bestMove == null) {
      bestMove = _findSafeMove(game);
    }

    // 🔍 Step 2: Avoid giving opponent a box
    if (bestMove == null) {
      bestMove = _findSmartAdvanceMove(game);
    }

    // 🔍 Step 3: Fallback - random valid move (but avoids risky 3rd line moves)
    if (bestMove == null) {
      List<Line> allMoves = _findFilteredRandomMoves(game);
      if (allMoves.isNotEmpty) {
        allMoves.shuffle();
        bestMove = allMoves.first;
      }
    }

    if (bestMove != null) {
      print("🤖 AI playing move: ${bestMove.start} -> ${bestMove.end}");
      game.lines.add(bestMove);
      AudioHelper.playLineTapSound(false); // false = AI
      game.onUpdateUI();

      bool boxCompleted = game.checkForCompletedBoxes('C');

      if (boxCompleted) {
        print("🚀 AI completed a box! Taking another turn...");
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(game);
        });
      } else {
        game.togglePlayerTurn();
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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

  static List<Line> _findFilteredRandomMoves(DotsAndBoxesGame game) {
    final filtered = <Line>[];

    for (var dot1 in game.dots) {
      for (var dot2 in game.dots) {
        if (game.isValidLine(dot1, dot2) && !game.lineExists(dot1, dot2)) {
          Line move = Line(start: dot1, end: dot2, color: Colors.red);

          game.lines.add(move);
          int riskBoxes = _countBoxesWithLine(game, move);
          game.lines.remove(move);

          if (riskBoxes <= 1) {
            filtered.add(move);
          }
        }
      }
    }

    return filtered;
  }

  static int _countBoxesWithLine(DotsAndBoxesGame game, Line newLine) {
    int count = 0;
    game.lines.add(newLine);

    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var sides = [
          [topLeft, topRight],
          [topRight, bottomRight],
          [bottomRight, bottomLeft],
          [bottomLeft, topLeft],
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
*/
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
        Future.delayed(Duration(milliseconds: 500), () {
          makeMove(game);
        });
      } else {
        game.togglePlayerTurn();
      }
      return boxCompleted;
    }

    return false;
  }

  static Line? _findLineThatCompletesBox(DotsAndBoxesGame game) {
    for (int i = 0; i < game.gridSize - 1; i++) {
      for (int j = 0; j < game.gridSize - 1; j++) {
        var topLeft = game.dots[i * game.gridSize + j];
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var boxSides = [
          Line(start: topLeft, end: topRight, color: Colors.red),
          Line(start: topRight, end: bottomRight, color: Colors.red),
          Line(start: bottomRight, end: bottomLeft, color: Colors.red),
          Line(start: bottomLeft, end: topLeft, color: Colors.red),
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
        var topRight = game.dots[i * game.gridSize + j + 1];
        var bottomLeft = game.dots[(i + 1) * game.gridSize + j];
        var bottomRight = game.dots[(i + 1) * game.gridSize + j + 1];

        var sides = [
          [topLeft, topRight],
          [topRight, bottomRight],
          [bottomRight, bottomLeft],
          [bottomLeft, topLeft],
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
