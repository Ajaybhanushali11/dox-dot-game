import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;

import 'box.dart' show Box;
import 'computer_ai.dart';
import 'line.dart';

class DotsAndBoxesGame extends FlameGame with TapDetector {
  final VoidCallback onUpdateUI;
  bool isComputerMode;
  bool isPassAndPlayMode;

  DotsAndBoxesGame(this.onUpdateUI,
      {required this.isComputerMode, this.isPassAndPlayMode = false});

  late List<vmath.Vector2> dots;
  late List<Line> lines;
  List<Box> completedBoxes = [];
  bool isPlayer1Turn = true;
  bool isComputerTurn = false;
  bool isAITurn = false; // AI will take turns after Player
  bool isGameActive = true; // Game should be running
  String turnMessage = "Player 1's Turn";
  Random random = Random();
  int gridSize = 5;
  double spacing = 100;
  int scorePlayer = 0;
  int scoreComputer = 0;
  ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0); // ✅ Add this
// DotsAndBoxesGame क्लास में यह जोड़ें:
  ValueNotifier<int> playerScoreNotifier = ValueNotifier(0);
  ValueNotifier<int> computerScoreNotifier = ValueNotifier(0);
  void updateScore() {
    scoreNotifier.value = scorePlayer +
        scoreComputer; // ✅ Update scoreNotifier when the score changes
  }

  @override
  Color backgroundColor() => Colors.white.withOpacity(0.5);

  @override
  Future<void> onLoad() async {
    super.onLoad();
    initializeGame();
    overlays.add("scoreOverlay"); //SCore Ui enable krna
  }

  void initializeGame() {
    dots = [];
    lines = [];
    completedBoxes = [];
    scorePlayer = 0; //
    scoreComputer = 0; //
    isPlayer1Turn = true; //
    double minDimension = min(size.x, size.y);
    double padding =
        minDimension * 0.1; // Reserve space for UI elements (adjust as needed)
    double availableSize =
        minDimension - padding; // Reduce the available grid area
    spacing = availableSize / (gridSize - 0.5);

    // Calculate board size
    double boardWidth = spacing * (gridSize - 1);
    double boardHeight = spacing * (gridSize - 1);

//double gridHeight = size.y - reservedHeight; // Limit grid height
    // double gridWidth = size.x * 0.9; // Use 90% of screen width
    //  spacing = min(gridWidth, gridHeight) / (gridSize + 1);
/*
    double minDimension = min(size.x, size.y);
    spacing = minDimension / (gridSize + 1); // ✅ Adjust spacing dynamically
*/
    double offsetX = (size.x - boardWidth //(gridSize - 1) * spacing
        ) /
        2;
    double offsetY = (size.y - boardHeight //(gridSize - 1) * spacing
        ) /
        2;

    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        dots.add(vmath.Vector2(offsetX + i * spacing, offsetY + j * spacing));
      }
    }
    overlays.clear(); // ✅ Reset overlays
    overlays.add("scoreOverlay"); // ✅ Score UI ko enable karo
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final dotPaint = Paint()..color = Colors.blue;

    // 🎨 Text Painter Setup
    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    for (final box in completedBoxes) {
      final paint = Paint()
        ..color = (box.player == 'P' || box.player == 'P1')
            ? Colors.blue.withOpacity(0.5) // 🟦 Player 1 (Blue)
            : Colors.red.withOpacity(0.5); // 🟥 Computer (Red)
      canvas.drawRect(
          Rect.fromPoints(box.topLeft.toOffset(), box.bottomRight.toOffset()),
          paint);

      // 🏆 Player's Letter Inside Box ("P" or "C")
      textPainter.text = TextSpan(
        text: box.player, // ✅ "P" or "C"
        style: TextStyle(
          color: Colors.white, // 👀 Text color
          fontSize: 30, // 🔍 Adjust text size if needed
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();

      // 📍 Box Center Position
      final center = Offset(
        (box.topLeft.x + box.bottomRight.x) / 2 - textPainter.width / 2,
        (box.topLeft.y + box.bottomRight.y) / 2 - textPainter.height / 2,
      );

      // 🎯 Draw Player's Letter at Center
      textPainter.paint(canvas, center);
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
  }

  @override
/*void onTapDown(TapDownInfo info) {
  final touchPoint = info.eventPosition.global;
  final nearestLine = _findNearestLine(touchPoint);

  if (nearestLine != null && !lineExists(nearestLine.start, nearestLine.end)) {
    // ✅ Assign Correct Color
    Color lineColor = isPlayer1Turn ? Colors.blue : Colors.red;
    lines.add(Line(
        start: nearestLine.start, end: nearestLine.end, color: lineColor));

    // ✅ Fixed Line: Player and AI correctly check for completed boxes
    bool boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');

    onUpdateUI(); // ✅ UI Update Ensure

    if (!boxCompleted) {
      togglePlayerTurn(); // ✅ Switch Turn Properly
    }

    // ✅ AI Move Only If It's AI's Turn
    if (isComputerMode && !isPlayer1Turn) {
      Future.delayed(Duration(milliseconds: 500), () {
        _handleComputerTurn();
      });
    }
  }

  checkGameOver(); // ✅ Ensure game over check always runs
}

*/
  @override
  void onTapDown(TapDownInfo info) {
    if (isAITurn) return; // ❌ AI के टर्न पर प्लेयर की इनपुट ब्लॉक

    final touchPoint = info.eventPosition.global;
    final nearestLine = _findNearestLine(touchPoint);

    if (nearestLine != null &&
        !lineExists(nearestLine.start, nearestLine.end)) {
      Color lineColor = isPlayer1Turn ? Colors.blue : Colors.red;
      lines.add(Line(
          start: nearestLine.start, end: nearestLine.end, color: lineColor));

      bool boxCompleted;
      if (isComputerMode) {
        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');
      } else {
        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');
      }

      if (!boxCompleted) {
        togglePlayerTurn();
        // ✅ Corrected: Only trigger computer move if it's their turn
      }
    }
    checkGameOver();
  }

  Line? _findNearestLine(vmath.Vector2 point) {
    double threshold = spacing * 0.3;
    for (var dot1 in dots) {
      for (var dot2 in dots) {
        if (isValidLine(dot1, dot2) &&
            !lineExists(dot1, dot2) &&
            vmath.Vector2((dot1.x + dot2.x) / 2, (dot1.y + dot2.y) / 2)
                    .distanceTo(point) <
                threshold) {
          return Line(start: dot1, end: dot2, color: Colors.black);
        }
      }
    }
    return null;
  }

  bool lineExists(vmath.Vector2 start, vmath.Vector2 end) {
    return lines.any((line) =>
        (line.start == start && line.end == end) ||
        (line.start == end && line.end == start));
  }

  bool isValidLine(vmath.Vector2 dot1, vmath.Vector2 dot2) {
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

/*
  void togglePlayerTurn() {
    if (isComputerMode) {
      if (!isPlayer1Turn) {
        // AI का टर्न था, अब प्लेयर का टर्न होगा
        isPlayer1Turn = true;
        isAITurn = false; // ✅ AI अब नहीं खेलेगा

        turnMessage = "Player 1's Turn";
        onUpdateUI();
      } else {
        // प्लेयर का टर्न था, अब AI का टर्न होगा
        isPlayer1Turn = false;
        isAITurn = true; // ✅ AI को एक्टिव किया

        Future.delayed(Duration(milliseconds: 500), () {
          _handleComputerTurn();
        });
      }
    } else {
      _handlePassAndPlayTurn();
    }
  }
*/
  void togglePlayerTurn() {
    if (isComputerMode) {
      if (!isPlayer1Turn) {
        // AI का टर्न था, अब प्लेयर का टर्न होगा
        isPlayer1Turn = true;
        isAITurn = false; // ✅ AI अब नहीं खेलेगा

        turnMessage = "Player 1's Turn";
        onUpdateUI();
      } else {
        // प्लेयर का टर्न था, अब AI का टर्न होगा
        isPlayer1Turn = false;
        isAITurn = true; // ✅ AI को एक्टिव किया

        Future.delayed(Duration(milliseconds: 500), () {
          _handleComputerTurn();
        });
      }
    } else {
      _handlePassAndPlayTurn();
    }
  }

  /* void togglePlayerTurn() {
    if (isComputerMode) {
      _handleComputerTurn();
    } else {
      _handlePassAndPlayTurn();
    }
  }
*/
// 👫 **Pass-and-Play Mode (Same Device)**
  void _handlePassAndPlayTurn() {
    bool didCompleteBox = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');

    if (didCompleteBox) {
      print(
          "✅ Box completed! ${isPlayer1Turn ? 'Player 1' : 'Player 2'} plays again.");
      onUpdateUI();
      return;
    }

    isPlayer1Turn = !isPlayer1Turn;
    turnMessage = isPlayer1Turn ? "Player 1's Turn" : "Player 2's Turn";
    print("🔄 Turn Switched: ${isPlayer1Turn ? 'Player 1' : 'Player 2'}");
    onUpdateUI();
  }

/*
  void _handleComputerTurn() {
    print(
        "🔄 Handling Computer Turn. Current Turn: ${isPlayer1Turn ? 'Player 1' : 'Computer'}");

    bool boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');

    if (!boxCompleted) {
      onUpdateUI();

      if (!isPlayer1Turn) {
        Future.delayed(Duration(milliseconds: 500), () {
          if (!hasValidMove()) {
            checkGameOver();
            return;
          }

          print("🤖 AI is making a move...");
          ComputerAI.makeMove(this);

          // Switch turn to player after computer makes its move
          isPlayer1Turn = true;
          turnMessage = "Player 1's Turn";
          print("🌀 Turn Switched -> Player 1");
        });
      }
    }
  }
*/ /*
  void _handleComputerTurn() {
    if (!isAITurn) return; // ❌ अगर अभी AI का टर्न नहीं है तो कुछ मत करो

    print("🤖 AI's Turn!");

    Future.delayed(Duration(milliseconds: 500), () {
      if (!hasValidMove()) {
        checkGameOver();
        return;
      }

      print("🤖 AI is making a move...");
      ComputerAI.makeMove(this);

      // 🔄 Switch back to player's turn
      isAITurn = false; // AI turn is over
      isPlayer1Turn = true; // Player's turn starts again
      onUpdateUI();

      print("🔄 AI move complete. Player's turn now.");
    });
  }
*/
  void _handleComputerTurn() {
    if (!isAITurn) return; // ❌ Agar abhi AI ka turn nahi hai to kuch mat karo

    print("🤖 AI's Turn!");

    Future.delayed(Duration(milliseconds: 500), () {
      if (!hasValidMove()) {
        checkGameOver();
        return;
      }

      print("🤖 AI is making a move...");
      bool boxCompleted = ComputerAI.makeMove(
          this); // AI move karega aur return karega agar box complete hua

      if (boxCompleted) {
        print("🚀 AI completed a box! AI gets another move.");
        isAITurn = true; // AI ka ek aur move hoga
      } else {
        print("✅ AI did NOT complete a box, switching to Player 1.");
        isAITurn = false;
        isPlayer1Turn = true; // Player ka turn start hoga
      }

      onUpdateUI(); // UI update karo
    });
  }

/*
// In ComputerAI.makeMove (simplified for brevity):
  static void makeMove(DotsAndBoxesGame game) {
    // ... (existing code to select and add a line)

    bool boxCompleted = game.checkForCompletedBoxes('C');
    game.onUpdateUI();

    if (!boxCompleted) {
      game.isPlayer1Turn = true;
      game.turnMessage = "Player 1's Turn";
      print("✅ AI did NOT complete a box, switching to Player 1.");
    } else {
      print("🚀 AI completed a box! AI gets another move.");
      game._handleComputerTurn(); // Continue computer's turn
    }
  }
*/
  /*void _handleComputerTurn() {
    print("🤖 AI's Turn!");

    if (!checkForCompletedBoxes('C')) {
      isPlayer1Turn = true; // ✅ Switch Turn Only If No Box Was Completed
      turnMessage = "Player 1's Turn";
      print("✅ AI did NOT complete a box, switching to Player 1.");
    } else {
      print("🚀 AI completed a box! AI gets another move.");
      turnMessage = "Computer's Turn";
    }

    onUpdateUI();

    // ✅ If it's still AI's turn, make another move
    if (!isPlayer1Turn) {
      Future.delayed(Duration(milliseconds: 500), () {
        if (!hasValidMove()) {
          print("❌ No valid moves left. Checking game over...");
          checkGameOver();
          return;
        }

        print("🤖 AI is making a move...");
        ComputerAI.makeMove(this);
      });
    }
  }
*/
  bool hasValidMove() {
    for (var dot1 in dots) {
      for (var dot2 in dots) {
        if (isValidLine(dot1, dot2) && !lineExists(dot1, dot2)) {
          return true; // At least one valid move exists
        }
      }
    }
    return false; // No valid move left
  }

  bool checkForCompletedBoxes(String player) {
    if (!isGameActive) return false; // Prevent moves if game is inactive
    bool boxCompleted = false;

    print("🔍 Checking for completed boxes...");

    for (int i = 0; i < gridSize - 1; i++) {
      for (int j = 0; j < gridSize - 1; j++) {
        vmath.Vector2 topLeft = dots[i * gridSize + j];
        vmath.Vector2 topRight = dots[i * gridSize + j + 1];
        vmath.Vector2 bottomLeft = dots[(i + 1) * gridSize + j];
        vmath.Vector2 bottomRight = dots[(i + 1) * gridSize + j + 1];

        if (lineExists(topLeft, topRight) &&
            lineExists(topRight, bottomRight) &&
            lineExists(bottomRight, bottomLeft) &&
            lineExists(bottomLeft, topLeft)) {
          vmath.Vector2 boxCenter = vmath.Vector2(
              (topLeft.x + bottomRight.x) / 2, (topLeft.y + bottomRight.y) / 2);

          // 🛠️ Improved Box Duplication Check
          bool alreadyExists = completedBoxes.any((box) {
            double dx = (box.center.x - boxCenter.x).abs();
            double dy = (box.center.y - boxCenter.y).abs();
            return dx < 0.001 &&
                dy < 0.001; // 🔥 Increased threshold for accuracy
          });

          if (!alreadyExists) {
            String currentPlayer = isComputerMode
                ? (isPlayer1Turn ? 'P' : 'C')
                : (isPlayer1Turn ? 'P1' : 'P2');

            Color boxColor = (currentPlayer == 'P' || currentPlayer == 'P1')
                ? Colors.lightGreenAccent
                : Colors.red;

            completedBoxes.add(Box(
              topLeft: topLeft,
              bottomRight: bottomRight,
              center: boxCenter,
              player: currentPlayer,
              color: boxColor,
              borderRadius: 12.0,
              innerPadding: 20.0,
            ));

            // ✅ Fix: Score is updated correctly
            if (currentPlayer == 'P' || currentPlayer == 'P1') {
              scorePlayer++;
              scoreNotifier.value = scorePlayer;
            } else {
              scoreComputer++;
              computerScoreNotifier.value =
                  scoreComputer; // ✅ AI score also updates properly
            }

            print("✅ Box completed at (${i}, ${j}) by $currentPlayer");
            print(
                "🎯 Updated Scores -> Player: $scorePlayer | AI: $scoreComputer");

            boxCompleted = true; // ✅ Ensuring this stays true
          }
        }
      }
    }

    print("📦 Total Completed Boxes: ${completedBoxes.length}");
    print("🔄 Final Box Completion Status: $boxCompleted");

    // ✅ Corrected UI update position
    onUpdateUI();

    if (boxCompleted) {
      print("🚀 Box completed! Player gets another turn.");
      return true; // ✅ Player gets another turn
    } else {
      print("❌ No box completed. Switching turn.");
      return false; // ✅ Turn switches
    }
  }

  void checkGameOver() {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      String winner;
      String finalScoreText;
      if (isComputerMode) {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player 1 Wins!";
        } else if (scoreComputer > scorePlayer) {
          winner = "🤖 Computer Wins!";
        } else {
          winner = "🤝 It's a Draw!";
        }
        finalScoreText =
            "Final Score:\nPlayer: $scorePlayer\nComputer: $scoreComputer\n\n$winner";
      } else {
        // In Pass-and-Play mode, use "Player 1" and "Player 2"
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player 1 Wins!";
        } else if (scoreComputer > scorePlayer) {
          winner = "🎉 Player 2 Wins!";
        } else {
          winner = "🤝 It's a Draw!";
        }

        finalScoreText =
            "Final Score:\nPlayer 1: $scorePlayer\nPlayer 2: $scoreComputer\n\n$winner";
      }

      showDialog(
        context: buildContext!,
        builder: (context) {
          return AlertDialog(
            title: Text("Game Over"),
            content: Text(finalScoreText),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  initializeGame(); // Reset game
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
