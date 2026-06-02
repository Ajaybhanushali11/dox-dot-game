import 'dart:math';
import 'package:flame/extensions.dart';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/events.dart';

import 'package:flutter/material.dart';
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

class DotsAndBoxesGame extends FlameGame with TapCallbacks {
  final VoidCallback onUpdateUI;

  bool isMultiplayerMode;

  bool isComputerMode;
  bool isPassAndPlayMode;

  final String? roomId;

  final IO.Socket? socket;

  final VoidCallback? onTutorialLineDrawn; //  Optional rakha hai

  final BuildContext context; // Add this

  final Color opponentLineColor;

  final Color localLineColor;

  Player? player1;

  Player? player2;

  // yha ser multiplayer ke liye property he 4  5

  // Add these new properties for multiplayer

  String? _localPlayerId;

  String? _opponentId;

  //bool isLocalPlayerTurn = true;
  // ❌ OLD: bool isLocalPlayerTurn = true;
// ✅ NEW FIX: Assume it's NOT our turn until the server says so.
  bool isLocalPlayerTurn = false;
  final bool? initialTurn; // Added for initial turn state from server

  DotsAndBoxesGame({
    required this.onUpdateUI,
    this.onTutorialLineDrawn,
    required this.isComputerMode,
    this.isPassAndPlayMode = false,
    this.isMultiplayerMode = false,
    this.socket,
    this.roomId,
    required this.context,
    this.player2,
    this.player1,
    this.initialTurn, // Optional parameter for multiplayer initial turn
    Color? opponentLineColor,
    Color? localLineColor,
    int? rows,
    int? cols,
    int gridSize = 5,

//  required this.onTutorialLineDrawn,

// if (isMultiplayerMode)
  })  : gridSize = gridSize,
        rows = rows ?? gridSize,
        cols = cols ?? gridSize,
        opponentLineColor = opponentLineColor ?? Colors.red.shade500, // Red 500

        localLineColor = localLineColor ??
            Colors.green
                .shade500; /* {

    assert(socket != null, 'socket is required in multiplayer mode');

    assert(roomId != null, 'roomId is required in multiplayer mode');

  }*/

  //Offset? selectedDot; // Yeh store karega first dot

  // List<Offset> allDots = []; // Sabhi dots ki list

  //List<List<Offset>> drawnLines = []; // Jo lines draw ho chuki hain

  List<vmath.Vector2> dots = [];

  late List<Line> lines;

  // late Player player1; // ye edit krna he online mode ke liye

  //late Player player2; // ye bhi edit krna he online mode ke liye

  List<Box> completedBoxes = [];

  // bool isMyTurn = true; //control local  vs remote plqyer turn 7/2

//bool isPlayer1Turn = true;

  bool isComputerTurn = false;

  bool isAITurn = false; // AI will take turns after Player
  bool isGameActive = true; // Game should be running

  String turnMessage = "Player 1's Turn";

  Random random = Random();

  int gridSize = 5;
  int rows = 5;
  int cols = 5;
  double spacing = 100;

  int scorePlayer = 0;

  int scoreComputer = 0;

  int player1Timeouts = 0;
  int player2Timeouts = 0;
  bool? p1WonByTimeout;
  static const int maxTimeouts = 5;

  // 🛑 CRITICAL FIX: Add offsetX and offsetY as class members
  double offsetX = 0.0;
  double offsetY = 0.0;

  ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0); // Add this

// DotsAndBoxesGame me add kro

  ValueNotifier<int> playerScoreNotifier = ValueNotifier(0);

  ValueNotifier<int> computerScoreNotifier = ValueNotifier(0);

  String winnerText = "";
  bool showHandGuide = true; // ✅ First time hand guide

  int tutorialStep = 0; // Step trackin
  List<Offset> tutorialDotPairs = []; // Line guide

  Offset? handPosition; // Current hand positio
// Tap par call hota hai
//  Offset to Vector2 converte
  vmath.Vector2 offsetToVector2(Offset offset) {
    return vmath.Vector2(offset.dx, offset.dy);
  }

  Offset vector2ToOffset(vmath.Vector2 vector) {
    return Offset(vector.x, vector.y);
  }

/*
  Offset? findClosestDot(Offset position) {
    const double threshold = 25.0;

    for (final dot in dots) {
      if ((dot.toOffset() - position).distance <= threshold) {
        return dot.toOffset();
      }
    }

    return null;
  }
*/
  void addLine(Offset start, Offset end) {
    if (!isGameActive || (isMultiplayerMode && !isLocalPlayerTurn)) return;
    final line = Line(
      start: offsetToVector2(start),
      end: offsetToVector2(end),
      color: isMultiplayerMode
          ? localLineColor
          : (isLocalPlayerTurn ? Colors.green.shade500 : Colors.red.shade500),
    );

    if (isMultiplayerMode) {
      // Send raw coordinates without offset to server
      final rawStart = offsetToVector2(start);
      final rawEnd = offsetToVector2(end);

      print('🔥 DEBUG: Sending move to server');
      print('🔥 DEBUG: Room ID: $roomId');
      print(
          '🔥 DEBUG: Raw start: (${rawStart.x - offsetX}, ${rawStart.y - offsetY})');
      print(
          '🔥 DEBUG: Raw end: (${rawEnd.x - offsetX}, ${rawEnd.y - offsetY})');
      print('🔥 DEBUG: Player ID: $_localPlayerId');

      socket!.emit('make_move', {
        'roomId': roomId,
        'move': {
          'from': {'x': rawStart.x - offsetX, 'y': rawStart.y - offsetY},
          'to': {'x': rawEnd.x - offsetX, 'y': rawEnd.y - offsetY},
          'playerId': _localPlayerId,
        },
      });

      print('🔥 DEBUG: Move sent to server');
    } else {
      lines.add(line);

      final boxCompleted =
          checkForCompletedBoxes(isLocalPlayerTurn ? "P1" : "P2");
      if (!boxCompleted) togglePlayerTurn();
    }
    onUpdateUI();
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

//  Start game logic
  }

  void restartGame() {
    add(RestartEffect());

    //  triggerRipple(); // Ripple on Restart

    initializeGame();

    //  Restart game logic
  }

  void initializePlayersFromProvider() {
    final provider = Provider.of<PlayerProvider>(context, listen: false);

    player1 ??= provider.currentPlayer!;

    if (isComputerMode) {
      player2 ??= Player.computer();
    } else {
      player2 ??= provider.opponentPlayer ??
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

//
//

//ye code deepseek ka he  to vha hi dekhna
  @override
  Future<void> onLoad() async {
    super.onLoad();

    initializeGame();

    initializePlayersFromProvider();

//initializeSocket(); // ✅ yahin call karna

    if (isMultiplayerMode) {
      _setupMultiplayer();
    }
    overlays.add("scoreOverlay");
  }

// Initialize socket connection before multiplayer setup
// DotsAndBoxesGame.dart (REPLACE the entire _setupMultiplayer method)

  void _setupMultiplayer() {
    // 1. Critical Check: Ensure essential data and player objects are present
    if (socket == null ||
        roomId == null ||
        roomId!.isEmpty ||
        player1 == null ||
        player2 == null) {
      // We require player1 and player2 objects which contain the necessary IDs.
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              "Game room not properly initialized or player data missing!")));
      return;
    }

    // 2. CRITICAL FIX: Set Local and Opponent IDs directly from the instance variables.
    // player1 and player2 were passed from _PlayWithMultiplayerState and contain the correct IDs.
    _localPlayerId = player1!.id;
    _opponentId = player2!
        .id; // ✅ This uses the opponent ID which should now be non-null.

    // Add this simple connection check
    if (!socket!.connected) {
      socket!.connect();
    }

    print('🔁 Multiplayer setup: local=$_localPlayerId, opp=$_opponentId');

    // Initialize socket listeners
    _initializeSocketListeners();

    // Server automatically sends turn_update when game starts via start_game event
    // No need to request starting player separately

    socket!.on('move_rejected', (data) {
      // ... (existing move_rejected logic) ...
      if (lines.isNotEmpty &&
          lines.last.start.x == data['from']['x'] &&
          lines.last.start.y == data['from']['y']) {
        lines.removeLast();
        onUpdateUI();
      }
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Invalid move: ${data['reason']}")));
    });
  }

  @override
  void onRemove() {
// AudioManager.stopBackgroundMusic();

    super.onRemove();
  }

  void applyOpponentMove(Map<String, dynamic> moveData) {
    final line = Line(
      start: vmath.Vector2(
        moveData['from']['x'].toDouble(),
        moveData['from']['y'].toDouble(),
      ),
      end: vmath.Vector2(
        moveData['to']['x'].toDouble(),
        moveData['to']['y'].toDouble(),
      ),
      color: opponentLineColor,
    );

    if (!lineExists(line.start, line.end)) {
      lines.add(line);

      final boxCompleted = checkForCompletedBoxes("Opponent");

      if (!boxCompleted) {
        isLocalPlayerTurn = true;
        turnMessage = "Your turn";
      }
      onUpdateUI();
    } else {
      print('Line already exists - ignoring duplicate move');
    }
  }

  void initializeGame() {
    isGameActive = true;

    dots = [];

    lines = [];
    completedBoxes = [];

    scorePlayer = 0; //

    scoreComputer = 0; //

    player1Timeouts = 0;
    player2Timeouts = 0;
    p1WonByTimeout = null;

    // ✅ CRITICAL FIX: Offline modes MUST start with Player 1's turn!
    if (!isMultiplayerMode) {
      isLocalPlayerTurn = true;
      isAITurn = false;
      turnMessage = "Player 1's Turn";
    } else {
      isLocalPlayerTurn = initialTurn ?? false; // Use the provided initial turn
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";
    }

    recalculateBoardLayout();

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

    overlays.clear(); //  Reset overlays
    overlays.add("scoreOverlay"); //  Score UI ko enable karo
  }

//  final Map<Box, int> animatedBoxes = {}; // Animation ke liye map

//  final Map<Box, double> animationTimers = {}; // Tracks elapsed time per step

// ✅ 1. Pehle `update()` function (Game Logic update yahan hoga)

  // @override
  ///---------------- multiplay mode issu
  /* void render(Canvas canvas) {
    super.render(canvas);
    print("🖊️ Render invoked, linesCount=${lines.length}");

    final dotPaint = Paint()..color = Colors.black;

    //  Text Painter Setup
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

      //  Outer Rounded Box
      final RRect outerRRect = RRect.fromRectAndRadius(
        Rect.fromPoints(box.topLeft.toOffset(), box.bottomRight.toOffset()),
        Radius.circular(12.0), //  Rounded corners
      );
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const BlurFilter.normal(5.0)
        ..blurRadius = 6.0;
      canvas.drawRRect(outerRRect, shadowPaint);
      canvas.drawRRect(outerRRect, outerPaint //paint
          );
      // ✅ Inner Box (With Padding)
      final double padding = 10.0; //  Adjust padding here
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

//  Player's Letter Inside Box ("P" or "C")

      textPainter.text = TextSpan(
        text: box.player, //  "P" or "C"

        style: TextStyle(
            color: Colors.white, //  Text color

            fontSize:
                (box.bottomRight.x - box.topLeft.x) / 2.5, //  Dysnamic size
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                blurRadius: 3.0, //
                color: Colors.black.withValues(alpha: 0.5),
                offset: Offset(1, 1),
              )
            ]),
      );
      textPainter.layout();

//  Box Center Position

      final center = Offset(
          (box.topLeft.x + box.bottomRight.x) / 2 - textPainter.width / 2,
          (box.topLeft.y + box.bottomRight.y) / 2 - textPainter.height / 2 // +
          // 4, //  Shift text slightly down
          );
//  Draw Player's Letter at Center

      textPainter.paint(canvas, center);
    }
    for (final dot in dots) {
      canvas.drawCircle(Offset(dot.x, dot.y), 5, dotPaint);
    }
    for (final line in lines) {
      print(
          '🖊️ Render line: (${line.start.x},${line.start.y}) ➝ (${line.end.x},${line.end.y}), color=${line.color}');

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

        Paint()..color = Colors.black.withValues(alpha: 0.15),
      );

// Inner Small Dot (Pure Black)
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        5, // 📏 Small dot
        Paint()..color = Colors.black,
      );
    }

/* //  Draw Hand Guide Tutorial (If Enabled)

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
*/
  /////----------------11/10
  ///

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    print(
        "🖊️ RENDER START - Lines: ${lines.length}, Boxes: ${completedBoxes.length}, Dots: ${dots.length}");

    // 1. Draw completed boxes FIRST
    for (final box in completedBoxes) {
      print(
          "  🎨 Rendering box for player: ${box.player} at (${box.topLeft.x},${box.topLeft.y})");

      // Outer Box (White border) with circular radius
      // Margin 2.0 makes it touch the line perfectly without leaving a gap
      final double boxMargin = 2.0;
      final Rect outerRect = Rect.fromPoints(
        Offset(box.topLeft.x + boxMargin, box.topLeft.y + boxMargin),
        Offset(box.bottomRight.x - boxMargin, box.bottomRight.y - boxMargin),
      );
      final RRect outerRRect =
          RRect.fromRectAndRadius(outerRect, const Radius.circular(12.0));

      final shadowPaint = Paint()
        ..color = Colors.black.withAlpha(51)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
      canvas.drawRRect(outerRRect, shadowPaint);

      final outerPaint = Paint()..color = Colors.white;
      canvas.drawRRect(outerRRect, outerPaint);

      // Inner colored box with circular radius
      final double padding = 8.0; // Reduced padding to make inner box bigger
      final Rect innerRect = Rect.fromCenter(
        center: Offset(
          (box.topLeft.x + box.bottomRight.x) / 2,
          (box.topLeft.y + box.bottomRight.y) / 2,
        ),
        width: (box.bottomRight.x - box.topLeft.x) - (padding * 2),
        height: (box.bottomRight.y - box.topLeft.y) - (padding * 2),
      );
      final RRect innerRRect =
          RRect.fromRectAndRadius(innerRect, const Radius.circular(8.0));

      final Paint innerPaint = Paint()..color = box.color;
      canvas.drawRRect(innerRRect, innerPaint);

      // Player text
      String displayText = _getDisplayLetter(box.player);

      final textPainter = TextPainter(
        text: TextSpan(
          text: displayText,
          style: TextStyle(
            color: Colors.white,
            fontSize: (box.bottomRight.x - box.topLeft.x) / 2.5,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                blurRadius: 3.0,
                color: Colors.black.withValues(alpha: 0.5),
                offset: Offset(1, 1),
              )
            ],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();
      final centerX =
          (box.topLeft.x + box.bottomRight.x) / 2 - textPainter.width / 2;
      final centerY =
          (box.topLeft.y + box.bottomRight.y) / 2 - textPainter.height / 2;
      textPainter.paint(canvas, Offset(centerX, centerY));
    }

    // 2. Draw lines
    for (final line in lines) {
      final linePaint = Paint()
        ..color = line.color
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;

      /*canvas.drawLine(line.start.toOffset(), line.end.toOffset(), linePaint);
   
   */
      canvas.drawLine(
        Offset(line.start.x, line.start.y),
        Offset(line.end.x, line.end.y),
        linePaint,
      );
    }

    // 3. Draw dots on top
    for (final dot in dots) {
      // Outer dot
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        10,
        Paint()..color = Colors.black.withValues(alpha: 0.15),
      );

      // Inner dot
      canvas.drawCircle(
        Offset(dot.x, dot.y),
        5,
        Paint()..color = Colors.black,
      );
    }

    print("✅ RENDER COMPLETED");
  }

  bool handleBoxCompletion() {
    final tag = isComputerMode
        ? (isLocalPlayerTurn ? 'P' : 'C')
        : (isMultiplayerMode
            ? (isLocalPlayerTurn ? 'P1' : 'P2') //multiplayer
            : (isLocalPlayerTurn ? 'P1' : 'P2')); //paas and paas
    return checkForCompletedBoxes(tag);
  }

// --- Code to ADD to  ---
  /* void onTapDown(TapDownInfo info) {
// Early returns for invalid states

    if (isAITurn || !isGameActive) return;

    /* if (isMultiplayerMode && !_isLocalPlayerTurn) {

      print('✋ Ignoring tap—Not your turn');

      return;

    }*/ // Improved multiplayer turn check
    // 💡 ADDED: Multiplayer turn check - if it's not your turn, stop immediately.
    if (isMultiplayerMode && !isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Wait for your turn!")));
      return;
    } //10/8

    // Check socket connection
    if (isMultiplayerMode && !socket!.connected) {
      print('⚠️ Cannot move - socket disconnected');
      turnMessage = "Connection lost - reconnecting...";
      onUpdateUI();
      reconnectSocket();
      return;
    }

    // Get tapped line

    final tapOffset = info.eventPosition.global;

    final tapPoint = vmath.Vector2(tapOffset.x, tapOffset.y);

    final nearestLine = findNearestLine(tapPoint);

    if (nearestLine == null || lineExists(nearestLine.start, nearestLine.end)) {
      return;
    }

    if (isMultiplayerMode) {
      // ✅ CRITICAL CHANGE: Only send the request. The server adds the line.
      handleMultiplayerMove(nearestLine);

      // 💡 OPTIONAL: You can add a temporary, semi-transparent line here for
      // responsiveness, but ensure you remove it if the server sends 'move_error'.

      return; // Stop execution here and wait for server response!
    } //10/8

    // Add line immediately for responsiveness

    lines.add(Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: isMultiplayerMode
          ? localLineColor
          : (isLocalPlayerTurn ? Colors.green.shade600 : Colors.red.shade600),
    ));

    onUpdateUI(); // Immediate UI feedback

    // Check for box completion

    bool boxCompleted = handleBoxCompletion();

    if (!boxCompleted) {
      AudioHelper.playLineTapSound(isLocalPlayerTurn);
    } else {
      AudioHelper.playBoxCompleteSound(isLocalPlayerTurn);
    }

    if (isMultiplayerMode) {
      handleMultiplayerMove(nearestLine);
    } else if (!boxCompleted) {
      togglePlayerTurn();
    }

    checkGameOver();
  }
*/
  @override
  void onTapDown(TapDownEvent event) {
    if (isAITurn || !isGameActive) return;

    // 💡 ADDED: Multiplayer turn check
    if (isMultiplayerMode && !isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Wait for your turn!")));
      return;
    }

    final vmath.Vector2 tapPoint =
        vmath.Vector2(event.localPosition.x, event.localPosition.y);

    final nearestLine = findNearestLine(tapPoint);

    if (nearestLine == null || lineExists(nearestLine.start, nearestLine.end)) {
      return;
    }

    if (isMultiplayerMode) {
      handleMultiplayerMove(nearestLine);
      return;
    }

    if (isComputerMode) {
      handleComputerMove(nearestLine);
      return;
    }

    if (isPassAndPlayMode) {
      handlePassAndPlayMove(nearestLine);
      return;
    }

    // Default fallback
    lines.add(Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: isLocalPlayerTurn ? localLineColor : opponentLineColor,
    ));

    bool boxCompleted = handleBoxCompletion();

    checkGameOver();

    if (!boxCompleted && isGameActive) togglePlayerTurn();

    onUpdateUI();
  }

  void handleComputerMove(Line nearestLine) {
// We already checked for isLocalPlayerTurn in handleTap, so we can be sure it's the player's turn.
    final line = Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: localLineColor,
    );

    lines.add(line);

    bool boxCompleted = checkForCompletedBoxes('P');

    checkGameOver();

    if (!boxCompleted && isGameActive) {
      togglePlayerTurn(); // Switch to the AI's turn.
    }

    onUpdateUI();
  }

  void handlePassAndPlayMove(Line nearestLine) {
    final line = Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: isLocalPlayerTurn ? localLineColor : opponentLineColor,
    );

    lines.add(line);

    bool boxCompleted = checkForCompletedBoxes(isLocalPlayerTurn ? 'P1' : 'P2');

    checkGameOver();

    if (!boxCompleted && isGameActive) {
      togglePlayerTurn(); // Switch to the other local player's turn.
    }
    onUpdateUI();
  }

  /* void handleMultiplayerMove(Line line) {
    if (!isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));
      return;
    }

    // ✅ FIX: Convert to exact grid positions before sending
    final exactStart = findExactGridPosition(line.start.toOffset());
    final exactEnd = findExactGridPosition(line.end.toOffset());

    // Remove offset for server
    final serverStartX = exactStart.dx - offsetX;
    final serverStartY = exactStart.dy - offsetY;
    final serverEndX = exactEnd.dx - offsetX;
    final serverEndY = exactEnd.dy - offsetY;

    print('✅ SENDING EXACT COORDINATES:');
    print(
        '  Local -> From: (${exactStart.dx}, ${exactStart.dy}) To: (${exactEnd.dx}, ${exactEnd.dy})');
    print(
        '  Server -> From: ($serverStartX, $serverStartY) To: ($serverEndX, $serverEndY)');

    final moveData = {
      'roomId': roomId,
      'move': {
        'from': {'x': serverStartX, 'y': serverStartY},
        'to': {'x': serverEndX, 'y': serverEndY},
        'playerId': _localPlayerId,
      },
    };

    socket!.emit('make_move', moveData);
  }
*/
  void handleMultiplayerMove(Line line) {
    if (!isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));
      return;
    }

    // 🛑 CRITICAL: Immediately disable local turn to prevent double-taps.
    // The server's turn_update/receive_move will set it back if needed.
    isLocalPlayerTurn = false;
    turnMessage = "Opponent's Turn";
    onUpdateUI();

    // 1. Calculate raw offset-free values (Absolute screen pixel - Centering Offset)
    final double rawStartX = line.start.x - offsetX;
    final double rawStartY = line.start.y - offsetY;
    final double rawEndX = line.end.x - offsetX;
    final double rawEndY = line.end.y - offsetY;

    // 🛑 CRITICAL FIX: Convert local spacing to Server's 100-based spacing
    final double normalizedStartX = (rawStartX / spacing).round() * 100.0;
    final double normalizedStartY = (rawStartY / spacing).round() * 100.0;
    final double normalizedEndX = (rawEndX / spacing).round() * 100.0;
    final double normalizedEndY = (rawEndY / spacing).round() * 100.0;

    print('✅ SENDING NORMALIZED MOVE:');
    print(
        '  Start: (${normalizedStartX.toStringAsFixed(2)}, ${normalizedStartY.toStringAsFixed(2)})');

    final moveData = {
      'roomId': roomId,
      'move': {
        // ✅ Send the CLEANED, normalized coordinates
        'from': {'x': normalizedStartX, 'y': normalizedStartY},
        'to': {'x': normalizedEndX, 'y': normalizedEndY},
        'playerId': _localPlayerId,
      },
    };

    socket!.emit('make_move', moveData);
  }

// ✅ NEW: Find exact grid position from tap
  /* Offset findExactGridPosition(Offset position) {
    double minDistance = double.infinity;
    Offset nearestDot = position;

    for (final dot in dots) {
      final distance = (dot.toOffset() - position).distance;
      if (distance < minDistance) {
        minDistance = distance;
        nearestDot = dot.toOffset();
      }
    }

    return nearestDot;
  }*/
  Offset findExactGridPosition(Offset position) {
    double minDistance = double.infinity;
    Offset nearestDot = position;

    for (final dot in dots) {
      final Offset dotOffset = Offset(dot.x, dot.y);

      final distance = (dotOffset - position).distance;
      if (distance < minDistance) {
        minDistance = distance;
        nearestDot = dotOffset;
      }
    }

    return nearestDot;
  }

// --- Corrected _handleMultiplayerMove method ---

  /* void handleMultiplayerMove(Line line) {
    // 1. Validate it's our turn before sending

    if (!isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));
      return;
    }
    // Debug logging
    print(
        '🔄 SENDING - Local: (${line.start.x}, ${line.start.y}) -> (${line.end.x}, ${line.end.y})');
    print(
        '🔄 SENDING - Server: (${line.start.x - offsetX}, ${line.start.y - offsetY}) -> (${line.end.x - offsetX}, ${line.end.y - offsetY})');
// 2. Create the move object
/*
    final moveData = {
      'roomId': roomId,
      'move': {
        'from': {'x': line.start.x, 'y': line.start.y},
        'to': {'x': line.end.x, 'y': line.end.y},
        'playerId': _localPlayerId,
      },
      //'boxCompleted': boxCompleted,
    };*/

    final moveData = {
      'roomId': roomId,
      'move': {
// 🛑 CRITICAL FIX: Remove the screen offset (offsetX, offsetY)
        'from': {'x': line.start.x - offsetX, 'y': line.start.y - offsetY},
        'to': {'x': line.end.x - offsetX, 'y': line.end.y - offsetY},
        'playerId': _localPlayerId,
      },
    };

// 3. Send to server

    // This is the ONLY action the client should take in this method.

    socket!.emit('make_move', moveData);

// ❌ Do NOT add the line locally here.
// The line will be added in _initializeSocketListeners when the server sends 'receive_move'.
// 4. Handle potential errors

    // You can keep these listeners, but they should ideally be handled once per connection,
// not once per move. The 'receive_move' handler should be sufficient.

// We'll trust the 'receive_move' event for all updates.
  }
*/
//------------------------------------------------//
/*
  void handleMultiplayerMove(Line line) {
// 1. Validate it's our turn before sending
    if (!isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));
      return;
    }

    // 1. Calculate offset-free values
    final double rawStartX = line.start.x - offsetX;
    final double rawStartY = line.start.y - offsetY;
    final double rawEndX = line.end.x - offsetX;
    final double rawEndY = line.end.y - offsetY;

    // 🛑 CRITICAL FIX: Round to the nearest multiple of SPACING (100)
    final double roundedStartX = (rawStartX / spacing).round() * spacing;
    final double roundedStartY = (rawStartY / spacing).round() * spacing;
    final double roundedEndX = (rawEndX / spacing).round() * spacing;
    final double roundedEndY = (rawEndY / spacing).round() * spacing;

    // Debug logging to show the clean values being sent
    print('✅ SENDING CLEANED MOVE:');
    print(
        '  Start: (${roundedStartX.toStringAsFixed(2)}, ${roundedStartY.toStringAsFixed(2)})');
    print(
        '  End:   (${roundedEndX.toStringAsFixed(2)}, ${roundedEndY.toStringAsFixed(2)})');

    // 2. Create the move object with rounded coordinates
    final moveData = {
      'roomId': roomId,
      'move': {
// ✅ Send the CLEANED, rounded coordinates to the server
        'from': {'x': roundedStartX, 'y': roundedStartY},
        'to': {'x': roundedEndX, 'y': roundedEndY},

        'playerId': _localPlayerId,
      },
    };

    // 3. Send to server
    socket!.emit('make_move', moveData);
  }
*/
  ///---------------------------
// Add this new, correct function

  // --- Corrected _initializeSocketListeners method ---
/*//10/10 nichevala code me hm server ke liye edit kr rhe he  vo witchout server ke sath se but is working
  void _initializeSocketListeners() {
    print('📡 Setting up socket listeners');

    socket!.on('receive_move', (data) {
      print('⬅️ Received receive_move event: $data');
      if (!isGameActive) return;

      final moveData = data['move'];
      final playerId = data['playerId'];
      final boxCompleted = data['boxCompleted'] ?? false;

      final lineStart =
          vmath.Vector2(moveData['from']['x'], moveData['from']['y']);
      final lineEnd = vmath.Vector2(moveData['to']['x'], moveData['to']['y']);

      if (lineExists(lineStart, lineEnd)) {
        print('Line already exists, ignoring duplicate move from server.');
        return;
      }

      final line = Line(
        start: lineStart,
        end: lineEnd,
        color:
            (playerId == _localPlayerId) ? localLineColor : opponentLineColor,
      );
      lines.add(line); // ✅ Line added here from server response.

      checkForCompletedBoxes(playerId == _localPlayerId ? 'P1' : 'P2');

      if (boxCompleted) {
        AudioHelper.playBoxCompleteSound(playerId == _localPlayerId);
      } else {
        AudioHelper.playLineTapSound(playerId == _localPlayerId);
      }
      checkGameOver();

      onUpdateUI();
    });

    socket!.on('turn_update', (data) {
      isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";
      onUpdateUI();
    });

    socket!.on('move_error', (data) {
      print('❌ Server move error: ${data['error']}');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: ${data['error']}")));
    });
  }
*/

//this code is connect in a server to box and scorebord
// DotsAndBoxesGame.dart (Inside DotsAndBoxesGame class)
//---------------------------------
  /*void _initializeSocketListeners() {
    print('📡 Setting up socket listeners');

    socket!.on('receive_move', (data) {
      print('⬅️ Received receive_move event: $data');
      if (!isGameActive) return;

      final moveData = data['move'];
      final playerId = data['playerId'];
      final boxCompleted = data['boxCompleted'] ?? false;

      // 🛑 FIX 1: Server से Scores प्राप्त करें
      final serverScores = Map<String, int>.from(data['scores'] ?? {});

      // 🛑 CRITICAL FIX: Add OFFSET BACK when defining lineStart/lineEnd (1/3)
      // //10/10
      final lineStart = vmath.Vector2(
          moveData['from']['x'] + offsetX, // <--- Add Offset
          moveData['from']['y'] + offsetY // <--- Add Offset
          );
      final lineEnd = vmath.Vector2(
          moveData['to']['x'] + offsetX, // <--- Add Offset
          moveData['to']['y'] + offsetY // <--- Add Offset
          );
      print(
          '🔄 RECEIVING - Local: (${lineStart.x}, ${lineStart.y}) -> (${lineEnd.x}, ${lineEnd.y})');

      if (lineExists(lineStart, lineEnd)) {
        print('Line already exists, ignoring duplicate move from server.');
        return;
      }

      final line = Line(
        start: lineStart,
        end: lineEnd,
        color:
            (playerId == _localPlayerId) ? localLineColor : opponentLineColor,
      );
      lines.add(line); // Line added here from server response.

      // 🛑 FIX 2A: Score को सर्वर के डेटा से अपडेट करें
      scorePlayer = serverScores[_localPlayerId] ?? scorePlayer;
      scoreComputer = serverScores[_opponentId] ?? scoreComputer;

      playerScoreNotifier.value = scorePlayer;
      computerScoreNotifier.value = scoreComputer;

      // 🛑 FIX 2B: Box Completion को हैंडल करें
      if (boxCompleted) {
        // checkForCompletedBoxes को केवल Box UI में 'P1'/'P2' टेक्स्ट डालने के लिए कॉल करें।
        // स्कोरिंग का काम यह फ़ंक्शन नहीं करेगा (हमने लोकल स्कोरिंग लॉजिक हटा दिया है)।
        checkForCompletedBoxes(playerId == _localPlayerId ? 'P1' : 'P2');
        AudioHelper.playBoxCompleteSound(playerId == _localPlayerId);
      } else {
        AudioHelper.playLineTapSound(playerId == _localPlayerId);
      }
      checkGameOver();

      onUpdateUI();
    });

    socket!.on('turn_update', (data) {
      isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";
      onUpdateUI();
    });

    socket!.on('move_error', (data) {
      print('❌ Server move error: ${data['error']}');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: ${data['error']}")));
    });
  }
*/ // this code working proper ly
//-------------------------------------
  //  this code working
  void _initializeSocketListeners() {
    print('📡 Setting up socket listeners');

    socket!.on('receive_move', (data) {
      print('🔥 DEBUG: receive_move event received!');
      print('⬅️ Received receive_move event: $data');
      if (!isGameActive) {
        print('🔥 DEBUG: Game not active, ignoring move');
        return;
      }

      final moveData = data['move'];
      final playerId = data['playerId'];
      final boxCompleted = data['boxCompleted'] ?? false;
      final serverScores = Map<String, int>.from(data['scores'] ?? {});

      // ✅ Convert exact grid coordinates (multiples of 100) back to local spacing
      final double gridColStart =
          (moveData['from']['x'] as num).toDouble() / 100.0;
      final double gridRowStart =
          (moveData['from']['y'] as num).toDouble() / 100.0;
      final double gridColEnd = (moveData['to']['x'] as num).toDouble() / 100.0;
      final double gridRowEnd = (moveData['to']['y'] as num).toDouble() / 100.0;

      final lineStart = vmath.Vector2(
        (gridColStart * spacing) + offsetX,
        (gridRowStart * spacing) + offsetY,
      );
      final lineEnd = vmath.Vector2(
        (gridColEnd * spacing) + offsetX,
        (gridRowEnd * spacing) + offsetY,
      );

      print('🔄 COORDINATE HANDLING:');
      print(
          '  Server -> From: (${moveData['from']['x']}, ${moveData['from']['y']})');
      print('  Server -> To: (${moveData['to']['x']}, ${moveData['to']['y']})');
      print('  Local  -> From: (${lineStart.x}, ${lineStart.y})');
      print('  Local  -> To: (${lineEnd.x}, ${lineEnd.y})');

      if (lineExists(lineStart, lineEnd)) {
        print('⚠️ Line already exists, ignoring duplicate move from server.');
        return;
      }

      final line = Line(
        start: lineStart,
        end: lineEnd,
        color:
            (playerId == _localPlayerId) ? localLineColor : opponentLineColor,
      );
      lines.add(line);

      // Update scores
      scorePlayer = serverScores[_localPlayerId] ?? scorePlayer;
      scoreComputer = serverScores[_opponentId] ?? scoreComputer;
      playerScoreNotifier.value = scorePlayer;
      computerScoreNotifier.value = scoreComputer;

      print(
          '📊 Scores updated - Player: $scorePlayer, Opponent: $scoreComputer');

      if (boxCompleted) {
        print('🎯 Server reported box completion, checking locally...');
        final localBoxCompleted =
            checkForCompletedBoxes(playerId == _localPlayerId ? 'P1' : 'P2');
        print(
            '📦 Local box completion: $localBoxCompleted, Total boxes: ${completedBoxes.length}');
        AudioHelper.playBoxCompleteSound(playerId == _localPlayerId);

        // 🛑 CRITICAL: When box is completed, the same player gets another turn.
        // The server does NOT send turn_update in this case, so we must
        // re-enable the turn locally.
        if (playerId == _localPlayerId) {
          isLocalPlayerTurn = true;
          turnMessage = "Your Turn (bonus!)";
          print('🎉 Box completed by us! We get another turn.');
        } else {
          isLocalPlayerTurn = false;
          turnMessage = "Opponent's Turn (bonus!)";
          print('😔 Box completed by opponent. They get another turn.');
        }
      } else {
        AudioHelper.playLineTapSound(playerId == _localPlayerId);
        // Turn will be set by the turn_update event from the server
      }

      checkGameOver();

      // Force UI update
      onUpdateUI();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        onUpdateUI();
      });
    });

    socket!.on('turn_update', (data) {
      print('🔄 turn_update received: $data');
      isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";
      print('🎯 isLocalPlayerTurn = $isLocalPlayerTurn (localId=$_localPlayerId)');
      onUpdateUI();
    });

    socket!.on('move_error', (data) {
      print('❌ Server move error: ${data['error']}');
      // 🛑 Restore turn on error — the move was rejected, so it's still our turn
      isLocalPlayerTurn = true;
      turnMessage = "Your Turn";
      onUpdateUI();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: ${data['error']}")));
    });
  }

// ✅ NEW: Convert server coordinates to exact grid positions
  vmath.Vector2 convertServerToExactGridPosition(
      double serverX, double serverY) {
    // Server coordinates are without offset, convert to exact grid multiples
    final double gridX = (serverX / spacing).round() * spacing;
    final double gridY = (serverY / spacing).round() * spacing;

    // Add offset for local rendering
    return vmath.Vector2(gridX + offsetX, gridY + offsetY);
  }

  String _getDisplayLetter(String boxPlayerTag) {
    if (boxPlayerTag == 'P1' || boxPlayerTag == 'P') {
      if (player1 != null && player1!.username.isNotEmpty) {
        return player1!.username[0].toUpperCase();
      }
      return 'P';
    } else if (boxPlayerTag == 'P2') {
      if (player2 != null && player2!.username.isNotEmpty) {
        return player2!.username[0].toUpperCase();
      }
      return 'P';
    } else if (boxPlayerTag == 'C') {
      return 'C';
    }
    return boxPlayerTag.isNotEmpty ? boxPlayerTag[0].toUpperCase() : '';
  }

  void reconnectSocket() {
    int retries = 0;
    const maxRetries = 5;
    const retryDelay = Duration(seconds: 2);
    Future.doWhile(() async {
      if (retries >= maxRetries) return false;
      await Future.delayed(retryDelay);
      try {
        if (!socket!.connected) await socket!.connect();
        socket!.emit(
            'rejoin_room', {'roomId': roomId, 'playerId': _localPlayerId});
        print('✅ Reconnected');

        return false;
      } catch (err) {
        retries++;

        print('🔄 Retry $retries/$maxRetries failed: $err');
        return true;
      }
    });
  }

  Line? findNearestLine(vmath.Vector2 point) {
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
    const double tolerance = 2.0; // Reduced tolerance for exact matching

    return lines.any((line) {
      final matchForward = (line.start - start).length < tolerance &&
          (line.end - end).length < tolerance;

      final matchReverse = (line.start - end).length < tolerance &&
          (line.end - start).length < tolerance;

      return matchForward || matchReverse;
    });
  }

/*
  bool lineExists(vmath.Vector2 start, vmath.Vector2 end) {
    return lines.any((line) =>
        (line.start == start && line.end == end) ||
        (line.start == end && line.end == start));
  }
*/
  bool isValidLine(vmath.Vector2 dot1, vmath.Vector2 dot2) {
    double dx = (dot1.x - dot2.x).abs();

    double dy = (dot1.y - dot2.y).abs();

    const double tolerance = 5.0; // Small margin of error
    return (dot1.x == dot2.x &&
            (dy - spacing).abs() <
                tolerance) || // Fix: Condition me ek tolerance factor add kre

        // Vertical line check
        (dot1.y == dot2.y &&
            (dx - spacing).abs() < tolerance); // Horizontal line check
  }

// 1. ये नई मेथड togglePlayerTurn() के ऊपर डालें

  bool get isMyValidTurn {
    if (!isMultiplayerMode) return true;

    return isLocalPlayerTurn && (socket?.connected ?? false);
  }

  void togglePlayerTurn() {
    // ✅ Multiplayer Mode
    if (isMultiplayerMode) {
      // Server manages turns exclusively via turn_update events.
      // Do NOT toggle locally or emit turn updates from client.
      print('⏳ Move sent. Waiting for server turn_update...');
      return;
    }

    if (isComputerMode) {
      if (!isLocalPlayerTurn) {
        // AI ka turn tha ab player khelega

        isLocalPlayerTurn = true;
        isAITurn = false; // AI ab nhi khelega
        turnMessage = "Player 1's Turn";
        //  AudioManager
//      .resumeBackgroundMusic(); // Player ke turn pe music resume karo
        onUpdateUI();
      } else {
        // player ak turn tha ab ai ka turn
        isLocalPlayerTurn = false;
        isAITurn = true; // ai ko active kiya
        turnMessage = "Computer's Turn";
        onUpdateUI();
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
    bool didCompleteBox =
        checkForCompletedBoxes(isLocalPlayerTurn ? 'P1' : 'P2');

    if (didCompleteBox) {
      print(
          " Box completed! ${isLocalPlayerTurn ? 'Player 1' : 'Player 2'} plays again.");
      onUpdateUI();
      return;
    }
    isLocalPlayerTurn = !isLocalPlayerTurn;

    turnMessage = isLocalPlayerTurn ? "Player 1's Turn" : "Player 2's Turn";

    print(" Turn Switched: ${isLocalPlayerTurn ? 'Player 1' : 'Player 2'}");

    onUpdateUI();
  }

  void _handleComputerTurn() {
    if (!isAITurn) return; //  Agar abhi AI ka turn nahi hai to kuch mat karo
    if (!isGameActive) return; //  Prevent AI from moving after game over

    Future.delayed(Duration(milliseconds: 500), () {
      if (!hasValidMove()) {
        checkGameOver();
        return;
      }

      print(" AI is making a move...");
      // ComputerAI.makeMove karega aur delays ke sath turn toggle karega.
      ComputerAI.makeMove(this);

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

  // ye code perfect he
//10/10  me multiplayr ke box me thora issu he
  /* bool checkForCompletedBoxes(String player) {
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

          //  Improved Box Duplication Check

          bool alreadyExists = completedBoxes.any((box) {
            double dx = (box.center.x - boxCenter.x).abs();

            double dy = (box.center.y - boxCenter.y).abs();

            return dx < 0.001 &&
                dy < 0.001; //  Increased threshold for accuracy
          });

          if (!alreadyExists) {
            //        AudioManager.playBoxSound(isPlayer); // Player ya Computer ka box sound

            String currentPlayer = isComputerMode
                ? (isLocalPlayerTurn ? 'P' : 'C')
                : (isLocalPlayerTurn ? 'P1' : 'P2');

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

            ///  Play box complete sound here

            AudioHelper.playBoxCompleteSound(
                currentPlayer == 'P1' || currentPlayer == 'P');
//  Fix: Score is updated correctly
            if (currentPlayer == 'P' || currentPlayer == 'P1') {
              scorePlayer++;

              scoreNotifier.value = scorePlayer;
            } else {
              scoreComputer++;
              computerScoreNotifier.value =
                  scoreComputer; //  AI score also updates properly
            }

            print(" Box completed at (${i}, ${j}) by $currentPlayer");

            print(
                " Updated Scores -> Player: $scorePlayer | AI: $scoreComputer");

            boxCompleted = true; //  Ensuring this stays true
          }
        }
      }
    }

    print(" Total Completed Boxes: ${completedBoxes.length}");

    print(" Final Box Completion Status: $boxCompleted");

    //  Corrected UI update position

    onUpdateUI();

    if (boxCompleted) {
      print(" Box completed! Player gets another turn.");

      //  Show confetti overlay only if game is over

      if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
        if (!overlays.isActive('confettiWinnerOverlay')) {
          overlays.add('confettiWinnerOverlay');
        }
      }

      return true; //  Player gets another turn
    } else {
      print("❌ No box completed. Switching turn.");
      return false; //  Turn switches
    }
  }
*/
  //uper vala code thik  he mini issu he
  bool checkForCompletedBoxes(String player) {
    if (!isGameActive) return false;
    bool boxCompleted = false;

    print("🔍 Checking for completed boxes for: $player");
    print(
        "  Current lines: ${lines.length}, Completed boxes: ${completedBoxes.length}");

    String boxOwnerTag;
    if (isMultiplayerMode) {
      boxOwnerTag = player;
    } else if (isComputerMode) {
      boxOwnerTag = isLocalPlayerTurn ? 'P' : 'C';
    } else {
      boxOwnerTag = isLocalPlayerTurn ? 'P1' : 'P2';
    }

    for (int i = 0; i < gridSize - 1; i++) {
      for (int j = 0; j < gridSize - 1; j++) {
        vmath.Vector2 topLeft = dots[i * gridSize + j];
        vmath.Vector2 topRight = dots[i * gridSize + j + 1];
        vmath.Vector2 bottomLeft = dots[(i + 1) * gridSize + j];
        vmath.Vector2 bottomRight = dots[(i + 1) * gridSize + j + 1];

        // Check all four sides
        bool topLine = lineExists(topLeft, topRight);
        bool rightLine = lineExists(topRight, bottomRight);
        bool bottomLine = lineExists(bottomRight, bottomLeft);
        bool leftLine = lineExists(bottomLeft, topLeft);

        print(
            "  Box [$i,$j] - Top: $topLine, Right: $rightLine, Bottom: $bottomLine, Left: $leftLine");

        if (topLine && rightLine && bottomLine && leftLine) {
          // ✅ FIX: Use proper box identification (not just center)
          bool alreadyExists = completedBoxes.any((box) {
            return box.topLeft == topLeft && box.bottomRight == bottomRight;
          });

          if (!alreadyExists) {
            Color boxColor = (boxOwnerTag == 'P' || boxOwnerTag == 'P1')
                ? Colors.green
                : Colors.red;
            completedBoxes.add(Box(
              topLeft: topLeft,
              bottomRight: bottomRight,
              player: boxOwnerTag,
              color: boxColor,
            ));

            print("🎉 BOX COMPLETED at [$i,$j] by $boxOwnerTag");
            print(
                "  Position: (${topLeft.x},${topLeft.y}) to (${bottomRight.x},${bottomRight.y})");

            // Play sound and mark completion
            AudioHelper.playBoxCompleteSound(
                boxOwnerTag == 'P1' || boxOwnerTag == 'P');
            boxCompleted = true;

            // Update scores locally for single-player/pass-and-play
            if (!isMultiplayerMode) {
              if (boxOwnerTag == 'P' || boxOwnerTag == 'P1') {
                scorePlayer++;
                playerScoreNotifier.value = scorePlayer;
              } else {
                scoreComputer++;
                computerScoreNotifier.value = scoreComputer;
              }
              updateScore();
            }

            // ✅ CRITICAL: Immediately update UI
            onUpdateUI();
          } else {
            print("📌 Box [$i,$j] already exists in completedBoxes");
          }
        }
      }
    }

    print(
        "📦 Box check completed - New: $boxCompleted, Total: ${completedBoxes.length}");
    return boxCompleted;
  }

  void checkGameOver() {
    if (completedBoxes.length == (gridSize - 1) * (gridSize - 1)) {
      isGameActive = false;
      String winner;

      // Determine the winner
      if (isComputerMode) {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player Wins!";
        } else if (scoreComputer > scorePlayer) {
          winner = "🎉 Computer Wins!";
        } else {
          winner = "🤝 It's a Draw!";
        }
      } else {
        if (scorePlayer > scoreComputer) {
          winner = "🎉 Player 1 Wins!";
        } else if (scoreComputer > scorePlayer) {
          winner = "🎉 Player 2 Wins!";
        } else {
          winner = "🤝 It's a Draw!";
        }
      }

      // Set winner text and update UI
      winnerText = winner;
      print("Winner Text: $winnerText");
      onUpdateUI();

      // Play winner sound after a short delay
      Future.delayed(const Duration(milliseconds: 200), () {
        AudioHelper.playWinSound();
      });

      // Show the complete detailed Game Over UI immediately
      if (!overlays.isActive('restartOverlay')) {
        overlays.add('restartOverlay');
      }
    }
  }

  void handlePlayerTimeout({required bool isPlayer1}) {
    if (!isGameActive) return;

    if (isPlayer1) {
      player1Timeouts++;
      print("Player 1 timed out! Total timeouts: $player1Timeouts");
      if (player1Timeouts >= maxTimeouts) {
        // Player 2 wins by timeout!
        p1WonByTimeout = false;
        triggerTimeoutGameOver(
            winnerLabel:
                isComputerMode ? "🎉 Computer Wins!" : "🎉 Player 2 Wins!");
        return;
      }
    } else {
      player2Timeouts++;
      print("Player 2 timed out! Total timeouts: $player2Timeouts");
      if (player2Timeouts >= maxTimeouts) {
        // Player 1 wins by timeout!
        p1WonByTimeout = true;
        triggerTimeoutGameOver(winnerLabel: "🎉 Player 1 Wins!");
        return;
      }
    }

    // Toggle turn if game is still active
    togglePlayerTurn();
    onUpdateUI();
  }

  void triggerTimeoutGameOver({required String winnerLabel}) {
    isGameActive = false;
    winnerText = winnerLabel;
    print("Game Over by Timeout! Winner: $winnerText");
    onUpdateUI();

    Future.delayed(const Duration(milliseconds: 200), () {
      AudioHelper.playWinSound();
    });

    if (!overlays.isActive('restartOverlay')) {
      overlays.add('restartOverlay');
    }
  }

  void recalculateBoardLayout() {
    const double scoreboardHeight = 200.0; // ScoreOverlay height
    const double buttonsHeight = 76.0; // FAB button (56) + bottom: 20
    const double gap = 25.0; // Gap between UI elements and grid

    double topStart = scoreboardHeight + gap;
    double bottomEnd = size.y - buttonsHeight - gap;

    double availableHeight = bottomEnd - topStart;
    double availableWidth = size.x * 0.80; // 80% width — 10% padding each side

    if (availableHeight < 100) availableHeight = 100;

    double minDimension = min(availableWidth, availableHeight);

    spacing = minDimension / (gridSize - 1);

    double boardWidth = spacing * (gridSize - 1);
    double boardHeight = spacing * (gridSize - 1);

    offsetX = (size.x - boardWidth) / 2;
    double extraVertical = availableHeight - boardHeight;
    offsetY = topStart + (extraVertical > 0 ? extraVertical / 2 : 0);

    dots = [];
    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        dots.add(vmath.Vector2(offsetX + i * spacing, offsetY + j * spacing));
      }
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // Recalculate layout dynamically to match the correct canvas size.
    // Use addPostFrameCallback to avoid calling setState() during a build phase.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isGameActive && dots.isNotEmpty) {
        recalculateBoardLayout();
        onUpdateUI();
      }
    });
  }
}
