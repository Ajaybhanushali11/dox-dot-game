import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:vector_math/vector_math_64.dart' as vmath;

import '../component/audio_helper.dart';
import '../component/ripple_effect.dart';
import '../models/player.dart';
import '../provider/player_provider.dart';
import 'box.dart' show Box;
import 'computer_ai.dart';
import 'line.dart';

class DotsAndBoxesGame extends FlameGame with TapDetector {
  final VoidCallback onUpdateUI;
  bool isMultiplayerMode;
  bool isComputerMode;
  bool isPassAndPlayMode;
  final String? roomId;
  final IO.Socket? socket;
  final VoidCallback? onTutorialLineDrawn; //  Optional rakha hai
  final BuildContext context; // Add this

Player? player1;
Player? player2;
  DotsAndBoxesGame( {
    required this.onUpdateUI,
    this.onTutorialLineDrawn,
    required this.isComputerMode,
    this.isPassAndPlayMode = false,
    this.isMultiplayerMode = false,
    this.roomId,
    this.socket,
    required this.context,
    this.player1,
    this.player2,
    //  required this.onTutorialLineDrawn,
  });
  Offset? selectedDot; // Yeh store karega first dot
  List<Offset> allDots = []; // Sabhi dots ki list
  List<List<Offset>> drawnLines = []; // Jo lines draw ho chuki hain

  late List<vmath.Vector2> dots;
  late List<Line> lines;

 // late Player player1; // ye edit krna he online mode ke liye
  //late Player player2; // ye bhi edit krna he online mode ke liye

  List<Box> completedBoxes = [];

  bool isMyTurn = true; //control local  vs remote plqyer turn 7/2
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
  ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0); // Add this

// DotsAndBoxesGame me add kro
  ValueNotifier<int> playerScoreNotifier = ValueNotifier(0);
  ValueNotifier<int> computerScoreNotifier = ValueNotifier(0);
  String winnerText = "";
  bool showHandGuide = true; // ✅ First time hand guide
  int tutorialStep = 0; // Step tracking
  List<Offset> tutorialDotPairs = []; // Line guide
  Offset? handPosition; // Current hand position

  // Tap par call hota hai

  //  Offset to Vector2 converter
  vmath.Vector2 offsetToVector2(Offset offset) {
    return vmath.Vector2(offset.dx, offset.dy);
  }

  void handleTap(Offset position) {
    final tappedDot = findClosestDot(position);

    if (tappedDot != null) {
      if (selectedDot == null) {
        selectedDot = tappedDot;
      } else {
        if (isValidLine(
            offsetToVector2(selectedDot!), offsetToVector2(tappedDot))) {
          addLine(selectedDot!, tappedDot);

          /*  if (onTutorialLineDrawn != null) {
            onTutorialLineDrawn!();
            // 🔽 Move to next hand guide position if tutorialDotPairs exists
            if (tutorialDotPairs.length >= 2 &&
                Offset(selectedDot!.dx, selectedDot!.dy) ==
                    tutorialDotPairs[0] &&
                Offset(tappedDot.dx, tappedDot.dy) == tutorialDotPairs[1]) {
             
              // Hide or move hand after successful tutorial step
              handPosition = null; // Or update to next step if multi-step
            }
          }*/
        }

        selectedDot = null;
      }
    }
  }

  // Closest dot dhoondhne ke liye
  Offset? findClosestDot(Offset position) {
    const double threshold = 25.0;

    for (final dot in allDots) {
      if ((dot - position).distance <= threshold) {
        return dot;
      }
    }

    return null;
  }

  // Line add karo
  void addLine(Offset start, Offset end) {
    drawnLines.add([
      Offset(start.dx, start.dy),
      Offset(end.dx, end.dy),
    ]);
    //  String currentPlayer=isPlayer1Turn?"P1":"P2";
    print(" Turn: ${isPlayer1Turn ? "Player 1" : "Player 2 or Computer"}");

    AudioHelper.playLineTapSound(isPlayer1Turn);
    // Safely invoke the function only if it's not null
    // onTutorialLineDrawn?.call();

    // Yahan ham chahe to UI refresh ya score update bhi kar sakta hai
  }

  void updateScore() {
    scoreNotifier.value = scorePlayer +
        scoreComputer; // Update scoreNotifier when the score changes
  }

  Paint backgroundPaint() {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          // Colors.blue.shade800, // Dark Blue
          Colors.white10, //.shade400, // Light Blue
          Colors.white, // White Touch
        ],
      ).createShader(
          Rect.fromLTWH(0, 0, 400, 400)); // Change width/height as needed
  }

  @override
  Color backgroundColor() => Colors.transparent;
  /* void triggerRipple() {
    final ripple = StartEffect();
   // ripple.position = size / 2; // Screen Center
    add(ripple);
  }*/

  void startGame() {
    add(RestartEffect());
    // triggerRipple(); // Ripple on Start
    initializeGame();
    //  Start game logic
  }

  void restartGame() {
    add(RestartEffect());
    //  triggerRipple(); // Ripple on Restart
    initializeGame();

    //  Restart game logic
  }

  void initializePlayersFromProvider() {
    final provider = Provider.of<PlayerProvider>(context, listen: false);

    player1 = provider.currentPlayer!;
    if (isComputerMode) {
      player2 = Player.computer();
    } else {
      player2 = provider.opponentPlayer ??
          Player(
            id: 'guest',
            username: 'Guest',
            profileImage: 'assets/images/default_avatar.png',
            coins: 0,
            diamonds: 0,
            wins: 0,
            losses: 0,
            averageScore: 0.0,
            level: 1,
            xp: 0,
            totalScore: 0,
            gamesPlayed: 0,
          );
    }
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    initializeGame();
    initializePlayersFromProvider();

    if (isMultiplayerMode) {
      initializeSocket();
    }
    // ✅ RoomId already available via class property
    overlays.add("scoreOverlay"); //SCore Ui enable krna
    //  AudioManager.startBackgroundMusic(); //  Background music start
//ye back ke liye he
  }
  //jab game band hogi tab ye band ho jayega

  @override

  void onRemove() {
    // AudioManager.stopBackgroundMusic();
    super.onRemove();
  }

  void initializeSocket() {
    if (socket == null || roomId == null) return;

    socket!.onConnect((_) {
      print('✅ Connected to Socket Server');
      socket!.emit('join_room', roomId!);
    });

    socket!.on('receive_move', (data) {
      final from = data['move']['from'];
      final to = data['move']['to'];

      final fromDot = vmath.Vector2(from['x'], from['y']);
      final toDot = vmath.Vector2(to['x'], to['y']);

      lines.add(Line(
        start: fromDot,
        end: toDot,
        color: Colors.red,
      ));

      checkForCompletedBoxes("Opponent");
      isMyTurn = true;
      onUpdateUI();
    });

    socket!.onDisconnect((_) => print('❌ Disconnected from server'));
  }

  void initializeGame() {
    isGameActive = true;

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
    spacing = minDimension / (gridSize + 1); //  Adjust spacing dynamically
*/
    double offsetX = (size.x - boardWidth //(gridSize - 1) * spacing
        ) /
        2; //yha se with hota he left right
    double offsetY = (size.y - boardHeight //(gridSize - 1) * spacing
        ) /
        2; //yha se hight hota he uper niche

    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        dots.add(vmath.Vector2(offsetX + i * spacing, offsetY + j * spacing));
      }
    }

    /* /// Add this block AFTER dots generation
    if (showHandGuide) {
      final start = dots[0]; // Top-left
      final end = dots[1]; // Next right
      tutorialDotPairs = [
        Offset(start.x, start.y),
        Offset(end.x, end.y),
      ];
      handPosition = tutorialDotPairs[0];
    }*/

    overlays.clear(); //  Reset overlays
    overlays.add("scoreOverlay"); //  Score UI ko enable karo
  }

//  final Map<Box, int> animatedBoxes = {}; // Animation ke liye map
//  final Map<Box, double> animationTimers = {}; // Tracks elapsed time per step

  // ✅ 1. Pehle `update()` function (Game Logic update yahan hoga)

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final dotPaint = Paint()..color = Colors.black;

    //  Text Painter Setup
    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    for (final box in completedBoxes) {
      // 🟦 **Outer Box - Always White**
      final Paint outerPaint = Paint()..color = Colors.white;

      /*for (final box in completedBoxes) {
      final paint = Paint()
        ..color = (box.player == 'P' || box.player == 'P1')
            ? Colors.white//.withOpacity(0.5) // 🟦 Player 1 (Blue)
            : Colors.white//.withOpacity(0.5); // 🟥 Computer (Red)*/
//yha white try kro acha lag rha
      //  Outer Rounded Box
      final RRect outerRRect = RRect.fromRectAndRadius(
        Rect.fromPoints(box.topLeft.toOffset(), box.bottomRight.toOffset()),
        Radius.circular(12.0), //  Rounded corners
      );

      final shadowPaint = Paint()
        ..color = Colors.black.withOpacity(0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6.0);

      canvas.drawRRect(outerRRect, shadowPaint);
      canvas.drawRRect(outerRRect, outerPaint
          //paint
          );

      // ✅ Inner Box (With Padding)
      final double padding = 10.0; //  Adjust padding here
      final Rect innerRect = Rect.fromCenter(
        center: Offset(
          (box.topLeft.x + box.bottomRight.x) / 2,
          (box.topLeft.y + box.bottomRight.y) / 2,
        ),
        width: (box.bottomRight.x - box.topLeft.x) - (padding * 2),
        height: (box.bottomRight.y - box.topLeft.y) - (padding * 2),
      );

      final RRect innerRRect = RRect.fromRectAndRadius(
        innerRect,
        Radius.circular(8.0), // 📏 Inner Rounded Border
      );

      final Paint innerPaint = Paint()
        ..color = (box.player == 'P' || box.player == 'P1')
            ? Colors.green
            : Colors.red;
      //Colors.black.withOpacity(0.2);
      canvas.drawRRect(innerRRect, innerPaint);

      //  Player's Letter Inside Box ("P" or "C")
      textPainter.text = TextSpan(
        text: box.player, //  "P" or "C"
        style: TextStyle(
            color: Colors.white, //  Text color
            fontSize:
                (box.bottomRight.x - box.topLeft.x) / 3.5, //  Dynamic size
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                blurRadius: 3.0, //
                color: Colors.black.withOpacity(0.5),
                offset: Offset(1, 1),
              )
            ]),
      );
      textPainter.layout();

      //  Box Center Position
      final center = Offset(
        (box.topLeft.x + box.bottomRight.x) / 2 - textPainter.width / 2,
        (box.topLeft.y + box.bottomRight.y) / 2 -
            textPainter.height / 2 +
            4, //  Shift text slightly down
      );

      //  Draw Player's Letter at Center
      textPainter.paint(canvas, center);
    }

    for (final dot in dots) {
      canvas.drawCircle(Offset(dot.x, dot.y), 5, dotPaint);
    }

    for (final line in lines) {
      final linePaint = Paint()
        ..color = line.color
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(line.start.toOffset(), line.end.toOffset(), linePaint);
    }
    // Draw Dots **AFTER** Lines to Keep Them on Top
    for (final dot in dots) {
      // Outer Big Dot (Light Grey)
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        10, // 📏 Big dot
        Paint()..color = Colors.black.withOpacity(0.15),
      );

      // Inner Small Dot (Pure Black)
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        5, // 📏 Small dot
        Paint()..color = Colors.black,
      );
    }
    /* //  Draw Hand Guide Tutorial (If Enabled)
    if (showHandGuide && tutorialDotPairs.length >= 2) {
      // Highlight target dot
      final targetPaint = Paint()
        ..color = Colors.black.withOpacity(0.7)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(tutorialDotPairs[1], 15, targetPaint);

      // Hand position (start dot)
      final handPaint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.fill;

      canvas.drawCircle(tutorialDotPairs[0], 12, handPaint);

      // Draw guiding arrow or line
      final hintPaint = Paint()
        ..color = Colors.grey
        ..strokeWidth = 2;

      canvas.drawLine(tutorialDotPairs[0], tutorialDotPairs[1], hintPaint);
    }*/
  }

  @override
  void onTapDown(TapDownInfo info) {
    if (isAITurn) return;
    if (!isGameActive) return; //  Tap ignore when game is over

    if (isMultiplayerMode && !isMyTurn)
      return; // 👈 Only allow if it's your turn

    final touchPoint = info.eventPosition.global;
    final nearestLine = _findNearestLine(touchPoint);

    if (nearestLine != null &&
        !lineExists(nearestLine.start, nearestLine.end)) {
      Color lineColor = isPlayer1Turn ? Colors.green : Colors.red;
      lines.add(Line(
        start: nearestLine.start,
        end: nearestLine.end,
        color: lineColor,
      ));

      bool boxCompleted;
      if (isComputerMode) {
        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');
      } else {
        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');
      }

      //  Only play tap sound if box is NOT completed
      if (!boxCompleted) {
        AudioHelper.playLineTapSound(isPlayer1Turn);
      }

      /* //  Box Complete Sound
      if (boxCompleted) {
        Future.delayed(Duration(milliseconds: 50), () {
          AudioHelper.playBoxCompleteSound(isPlayer1Turn);
        });
      }
*/
      if (isMultiplayerMode && socket != null && roomId != null) {
        socket!.emit("make_move", {
          'roomId': roomId,
          'move': {
            'from': {'x': nearestLine.start.x, 'y': nearestLine.start.y},
            'to': {'x': nearestLine.end.x, 'y': nearestLine.end.y},
          }
        });

        isMyTurn = false;
      }

      if (!boxCompleted) {
        togglePlayerTurn();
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
                tolerance) || // Fix: Condition me ek tolerance factor add kre

        // Vertical line check
        (dot1.y == dot2.y &&
            (dx - spacing).abs() < tolerance); // Horizontal line check
  }

/*
  void togglePlayerTurn() {
    if (isComputerMode) {
      if (!isPlayer1Turn) {
        // AI ka turn ab player khelega 
        isPlayer1Turn = true;
        isAITurn = false; // Ai ab nhi khelega 

        turnMessage = "Player 1's Turn";
        onUpdateUI();
      } else {
//player ka turn ab ai ka tur
        isPlayer1Turn = false;
        isAITurn = true; //ai active 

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
    // ✅ Multiplayer Mode
    if (isMultiplayerMode) {
      turnMessage = isMyTurn ? "Your Turn" : "Opponent's Turn";
      onUpdateUI();
      return;
    }
    if (isComputerMode) {
      if (!isPlayer1Turn) {
        // AI ka turn tha ab player khelega
        isPlayer1Turn = true;
        isAITurn = false; // AI ab nhi khelega

        turnMessage = "Player 1's Turn";
        //  AudioManager
        //      .resumeBackgroundMusic(); // Player ke turn pe music resume karo

        onUpdateUI();
      } else {
        // player ak turn tha ab ai ka turn
        isPlayer1Turn = false;
        isAITurn = true; // ai ko active kiya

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
// **Pass-and-Play Mode (Same Device)**
  void _handlePassAndPlayTurn() {
    bool didCompleteBox = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');

    if (didCompleteBox) {
      print(
          " Box completed! ${isPlayer1Turn ? 'Player 1' : 'Player 2'} plays again.");
      onUpdateUI();
      return;
    }

    isPlayer1Turn = !isPlayer1Turn;
    turnMessage = isPlayer1Turn ? "Player 1's Turn" : "Player 2's Turn";
    print(" Turn Switched: ${isPlayer1Turn ? 'Player 1' : 'Player 2'}");
    onUpdateUI();
  }

  void _handleComputerTurn() {
    //   bool didCompleteBox = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');

    if (!isAITurn) return; //  Agar abhi AI ka turn nahi hai to kuch mat karo
    if (!isGameActive) return; //  Prevent AI from moving after game over

    print(" AI's Turn!");

    Future.delayed(Duration(milliseconds: 500), () {
      if (!hasValidMove()) {
        checkGameOver();
        return;
      }

      print(" AI is making a move...");
      bool boxCompleted = ComputerAI.makeMove(
          this); // AI move karega aur return karega agar box complete hua

      if (boxCompleted) {
        print(" AI completed a box! AI gets another move.");
        isAITurn = true; // AI ka ek aur move hoga
      } else {
        print("✅ AI did NOT complete a box, switching to Player 1.");
        isAITurn = false;
        isPlayer1Turn = true; // Player ka turn start hoga
      }

      onUpdateUI(); // UI update karo
    });
  }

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

    print(" Checking for completed boxes...");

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

          //  Improved Box Duplication Check
          bool alreadyExists = completedBoxes.any((box) {
            double dx = (box.center.x - boxCenter.x).abs();
            double dy = (box.center.y - boxCenter.y).abs();
            return dx < 0.001 &&
                dy < 0.001; //  Increased threshold for accuracy
          });

          if (!alreadyExists) {
            //        AudioManager.playBoxSound(isPlayer); // Player ya Computer ka box sound

            String currentPlayer = isComputerMode
                ? (isPlayer1Turn ? 'P' : 'C')
                : (isPlayer1Turn ? 'P1' : 'P2');

            Color boxColor = (currentPlayer == 'P' || currentPlayer == 'P1')
                ? Colors.green
                : Colors.red;

            completedBoxes.add(Box(
              topLeft: topLeft,
              bottomRight: bottomRight,
              center: boxCenter,
              player: currentPlayer,
              color: boxColor,
              borderRadius: 12.0,
              innerPadding: spacing * 0.2,
            ));
            print(
                " Box Completed at (${boxCenter.x}, ${boxCenter.y}) by $currentPlayer");

            ///  Play box complete sound here
            AudioHelper.playBoxCompleteSound(
                currentPlayer == 'P1' || currentPlayer == 'P');
            //  Fix: Score is updated correctly
            if (currentPlayer == 'P' || currentPlayer == 'P1') {
              scorePlayer++;
              scoreNotifier.value = scorePlayer;
            } else {
              scoreComputer++;
              computerScoreNotifier.value =
                  scoreComputer; //  AI score also updates properly
            }

            print(" Box completed at (${i}, ${j}) by $currentPlayer");
            print(
                " Updated Scores -> Player: $scorePlayer | AI: $scoreComputer");

            boxCompleted = true; //  Ensuring this stays true
          }
        }
      }
    }

    print(" Total Completed Boxes: ${completedBoxes.length}");
    print(" Final Box Completion Status: $boxCompleted");

    //  Corrected UI update position
    onUpdateUI();

    if (boxCompleted) {
      print(" Box completed! Player gets another turn.");
      //  Show confetti overlay only if game is over
      if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
        if (!overlays.isActive('confettiWinnerOverlay')) {
          overlays.add('confettiWinnerOverlay');
        }
      }
      return true; //  Player gets another turn
    } else {
      print("❌ No box completed. Switching turn.");
      return false; //  Turn switches
    }
  }

/*
  void checkGameOver() {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      String winner;
      String finalScoreText;
      if (isComputerMode) {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player Win!";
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
*/
  void checkGameOver() {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      isGameActive = false;

      String winner;
      bool showConfetti = false;
      bool isDraw = false;

      // Determine the winner
      if (isComputerMode) {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player Wins!";
          showConfetti = true;
        } else if (scoreComputer > scorePlayer) {
          winner = "🎉 Computer Wins!";
          showConfetti = true;
        } else {
          winner = "🤝 It's a Draw!";
          isDraw = true;
        }
      } else {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player 1 Wins!";
          showConfetti = true;
        } else if (scoreComputer > scorePlayer) {
          winner = "🎉 Player 2 Wins!";
          showConfetti = true;
        } else {
          winner = "🤝 It's a Draw!";
          isDraw = true;
        }
      }

      // Set winner text and update UI
      winnerText = winner;
      print("Winner Text: $winnerText");
      onUpdateUI();

      // Play winner sound after a short delay
      Future.delayed(Duration(milliseconds: 200), () {
        AudioHelper.playWinSound();
      });

      // Handle confetti overlay for winner
      if (showConfetti) {
        // Ensure confetti overlay is not already active before adding it
        if (!overlays.isActive('confettiWinnerOverlay')) {
          overlays.add('confettiWinnerOverlay');
        }

        // Remove confetti and show restart option after 2 seconds
        Future.delayed(Duration(seconds: 2), () {
          overlays.remove('confettiWinnerOverlay');

          // Add restart overlay only if it's not already active
          if (!overlays.isActive('restartOverlay')) {
            overlays.add('restartOverlay');
          }
        });
      }
      // Handle case for a draw
      else if (isDraw) {
        // Add confetti for a draw as well
        if (!overlays.isActive('confettiWinnerOverlay')) {
          overlays.add('confettiWinnerOverlay');
        }

        // Remove confetti and show restart option after 2 seconds
        Future.delayed(Duration(seconds: 2), () {
          overlays.remove('confettiWinnerOverlay');

          // Add restart overlay only if it's not already active
          if (!overlays.isActive('restartOverlay')) {
            overlays.add('restartOverlay');
          }
        });
      }
    }
  }
}
