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
    Color? opponentLineColor,
    Color? localLineColor,

//  required this.onTutorialLineDrawn,

// if (isMultiplayerMode)
  })  :

// These will always have values due to null checks

        opponentLineColor = opponentLineColor ?? Colors.red.shade500, // Red 500

        localLineColor = localLineColor ??
            Colors.green
                .shade500; /* {

    assert(socket != null, 'socket is required in multiplayer mode');

    assert(roomId != null, 'roomId is required in multiplayer mode');

  }*/

  Offset? selectedDot; // Yeh store karega first dot

  // List<Offset> allDots = []; // Sabhi dots ki list

  //List<List<Offset>> drawnLines = []; // Jo lines draw ho chuki hain

  late List<vmath.Vector2> dots;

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
  double spacing = 100;

  int scorePlayer = 0;

  int scoreComputer = 0;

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

/* void handleTap(Offset position) {

    if (!isGameActive) return;



    // Add this multiplayer-specific check

    if (isMultiplayerMode) {

      if (!socket!.connected) {

        ScaffoldMessenger.of(context)

            .showSnackBar(SnackBar(content: Text("Connecting to server...")));

        return;

      }

      if (!isLocalPlayerTurn) {

        ScaffoldMessenger.of(context)

            .showSnackBar(SnackBar(content: Text("Wait for your turn!")));

        return;

      }

    }



    final tappedDot = findClosestDot(position);

    if (tappedDot == null) return;



    if (selectedDot == null) {

      selectedDot = tappedDot;

      onUpdateUI(); // Visual feedback

      return;

    }



    final start = offsetToVector2(selectedDot!);

    final end = offsetToVector2(tappedDot);



    if (isValidLine(start, end) && !lineExists(start, end)) {

      // Changed this section for multiplayer compatibility

      final newLine = Line(

        start: start,

        end: end,

        color: isMultiplayerMode

            ? localLineColor

            : (isLocalPlayerTurn ? Colors.green : Colors.red),

      );



      lines.add(newLine); // Immediate local feedback



      bool boxCompleted = checkForCompletedBoxes(isMultiplayerMode

          ? "P1"

          : (isComputerMode

              ? (isLocalPlayerTurn ? "P" : "C")

              : (isLocalPlayerTurn ? "P1" : "P2")));



      if (isMultiplayerMode) {

        // Only emit move after local validation

        socket!.emit('make_move', {

          'roomId': roomId,

          'move': {

            'from': {'x': start.x, 'y': start.y},

            'to': {'x': end.x, 'y': end.y},

            'playerId': _localPlayerId,

          },

          'boxCompleted': boxCompleted,

        });



        if (!boxCompleted) {

          isLocalPlayerTurn = false;

          turnMessage = "Opponent's turn";

        }

      } else if (!boxCompleted) {

        togglePlayerTurn(); // Original logic for other modes

      }



      AudioHelper.playLineTapSound(isLocalPlayerTurn);

      onUpdateUI();

    }



    selectedDot = null;

  }

*/

/*void handleTap(Offset position) {

    if (!isGameActive) return;

    if (isMultiplayerMode && !_isLocalPlayerTurn) {

      ScaffoldMessenger.of(context)

          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));

      return;

    }

    final tapped = findClosestDot(position);

    if (tapped == null) return;

    if (selectedDot == null) {

      selectedDot = tapped;

    } else {

      final start = offsetToVector2(selectedDot!);

      final end = offsetToVector2(tapped);

      if (isValidLine(start, end) && !lineExists(start, end)) {

        if (isMultiplayerMode) {

          _handleMultiplayerMove(start, end);

        } else if (isComputerMode) {

          _handleComputerTurn(start, end);

        } else if (isPassAndPlayMode) {

          _handlePassAndPlayTurn(start, end);

        }

      }

      selectedDot = null;

    }

  }

*/

/*void handleTap(Offset position) {

    if (!isGameActive) return;

    final tappedDot = findClosestDot(position);



    if (tappedDot != null) {

      if (selectedDot == null) {

        selectedDot = tappedDot;

      } else {

        if (isValidLine(

            offsetToVector2(selectedDot!), offsetToVector2(tappedDot))) {

          addLine(selectedDot!, tappedDot);



          /*  if (onTutorialLineDrawn != null) {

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

  */

  Offset? findClosestDot(Offset position) {
    const double threshold = 25.0;

    for (final dot in dots) {
      if ((dot.toOffset() - position).distance <= threshold) {
        return dot.toOffset();
      }
    }

    return null;
  }

//

//

// ye nicher vala code he jisme hmne alldots deawline lka use kiya he but dublication ke karan me use commnet kr rhs h u

/*// Closest dot dhoondhne ke liye

  Offset? findClosestDot(Offset position) {

    const double threshold = 25.0;



    for (final dot in allDots) {

      if ((dot - position).distance <= threshold) {

        return dot;

      }

    }



    return null;

  }

*/

// Line add karo
/*void addLine(Offset start, Offset end) {
  drawnLines.add([
    Offset(start.dx, start.dy),
    Offset(end.dx, end.dy),

    ]);

    //  String currentPlayer=isPlayer1Turn?"P1":"P2";

    print(" Turn: ${isPlayer1Turn ? "Player 1" : "Player 2 or Computer"}");



    AudioHelper.playLineTapSound(isPlayer1Turn);

    // Safely invoke the function only if it's not null

    // onTutorialLineDrawn?.call();



    // Yahan ham chahe to UI refresh ya score update bhi kar sakta hai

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
      socket!.emit('make_move', {
        'roomId': roomId,
        'from': {'x': start.dx, 'y': start.dy},
        'to': {'x': end.dx, 'y': end.dy},
        'playerId': _localPlayerId,
      });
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

    // Request server to determine starting player (This uses the correct IDs now)
    socket!.emit('request_starting_player', {
      'roomId': roomId,
      'playerIds': [_localPlayerId, _opponentId],
    });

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
  /* void _setupMultiplayer() {
    // Add this at the start

    // ये नया कोड ADD करो

    if (socket == null || roomId == null || roomId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Game room not properly initialized!")));

      return;
    }

    final provider = Provider.of<PlayerProvider>(context, listen: false);

    _localPlayerId = provider.currentPlayer?.id;
    _opponentId = provider.opponentPlayer?.id;

    // Add this simple connection check

    if (!socket!.connected) {
      socket!.connect();
    }

    print('🔁 Multiplayer setup: local=$_localPlayerId, opp=$_opponentId');
// Initialize socket listeners

    _initializeSocketListeners();

// Request server to determine starting player

    socket!.emit('request_starting_player', {
      'roomId': roomId,
      'playerIds': [_localPlayerId, _opponentId],
    });

    // Determine starting player

    //  _isLocalPlayerTurn = _localPlayerId!.compareTo(_opponentId!) < 0;

    socket!.on('move_rejected', (data) {
      // Remove the last line if server rejects it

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
*/ //10/8
/*  void _initializeSocketListeners() {

    print('📡 Setting up socket listeners');

 // Connection status

  socket!.on('connect', (_) {

    print('✅ Socket connected');

    turnMessage = _isLocalPlayerTurn ? "Your turn" : "Opponent's turn";

    onUpdateUI();

  });

    // Handle connection errors

    socket!.on('error', (err) {

      print('❌ Socket error: $err');

      turnMessage = "Connection error";

      onUpdateUI();

    });

    // Handle disconnections

    socket!.on('disconnect', (_) {

      print('🔌 Socket disconnected');

      turnMessage = "Reconnecting...";

      onUpdateUI();

      _reconnectSocket();

    });



    // Handle incoming moves with proper state locking

    socket!.on('receive_move', (data) {

      if (!isGameActive) return;



      final move = data['move'];

      final boxCompleted = data['boxCompleted'] ?? false;



      // Just modify the state directly

      lines.add(Line(

        start: Vector2(move['from']['x'], move['from']['y']),

        end: Vector2(move['to']['x'], move['to']['y']),

        color: _opponentLineColor,

      ));



      if (!boxCompleted) {

        _isLocalPlayerTurn = true;

        turnMessage = "Your turn";

      }



      // Flame will automatically re-render

      onUpdateUI(); // If you have custom UI updates

    });



    // Enhanced turn update handling

    socket!.on('turn_update', (data) {

      _isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;

      turnMessage = _isLocalPlayerTurn ? "Your turn" : "Opponent's turn";

      onUpdateUI();

    });



    // Add game state synchronization

    socket!.on('game_state', (data) {

      lines = (data['lines'] as List)

          .map((l) => Line(

                start: Vector2(l['from']['x'], l['from']['y']),

                end: Vector2(l['to']['x'], l['to']['y']),

                color: l['playerId'] == _localPlayerId

                    ? _localLineColor

                    : _opponentLineColor,

              ))

          .toList();

      onUpdateUI();

    });

  }

*/

//ye niche vala code use krna ham is me alag kiye the initializesocket ko initializesocketlistner me dal ke combine kr diya he

  /* void _initializeSocketListeners() {

    print('📡 Socket listeners being set up');



    socket!.on('move_acknowledged', (data) {

      if (data['valid'] == false) {

        // Revert invalid move

        lines.removeLast();

        _isLocalPlayerTurn = true;

        turnMessage = "Invalid move - try again";

        onUpdateUI();

        return;

      }



      // Only update turn if no box was completed

      if (!data['completedBox']) {

        _isLocalPlayerTurn = false;

        turnMessage = "Opponent's turn";

      }



      onUpdateUI();

    });

    // Handle incoming moves

    socket!.on('receive_move', (data) {

      print('⬅️ Received receive_move: $data');

      print('🔁 BEFORE adding, lines.count = ${lines.length}');



      final move = data['move'];

      lines.add(Line(

        start: Vector2(move['from']['x'], move['from']['y']),

        end: Vector2(move['to']['x'], move['to']['y']),

        color: _opponentLineColor,

      ));

      print("    After add: lines.length = ${lines.length}");



      _isLocalPlayerTurn = true;



      turnMessage = "Your turn!";

      onUpdateUI();



      // checkForCompletedBoxes(_isLocalPlayerTurn ? 'P1' : 'P2');

      //checkGameOver();

    });



    // Handle turn updates

    socket!.on('turn_update', (data) {

      _isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;

      turnMessage = _isLocalPlayerTurn ? "Your turn!" : "Opponent's turn!";

      onUpdateUI();

    });



    // Handle disconnections

    socket!.onDisconnect((_) {

      turnMessage = "Opponent disconnected!";

      isGameActive = false;

      onUpdateUI();

    });

  }

*/

//7/14

  //bhai niche vale code me turning ka issow he multiplayer me to dhyan se

//

/*

  @override

 Future<void> onLoad() async {

    super.onLoad();

    initializeGame();

    initializePlayersFromProvider();



    if (isMultiplayerMode) {

      _setupMultiplayer();

      // initializeSocket();

    }

    // ✅ RoomId already available via class property

    overlays.add("scoreOverlay"); //SCore Ui enable krna

    //  AudioManager.startBackgroundMusic(); //  Background music start

//ye back ke liye he

  }



  void _setupMultiplayer() {

    final provider = Provider.of<PlayerProvider>(context, listen: false);

    _localPlayerId = provider.currentPlayer?.id;

    _opponentId = provider.opponentPlayer?.id;





    // Simple way to determine who starts first

    _isLocalPlayerTurn = _localPlayerId!.compareTo(_opponentId!) < 0;

    socket!.on('receive_move', (data) {

      final move = data['move'];

      lines.add(Line(

        start: vmath.Vector2(move['from']['x'], move['from']['y']),

        end: vmath.Vector2(move['to']['x'], move['to']['y']),

        color: _opponentLineColor, // ensure this is used

      ));

      _isLocalPlayerTurn = true;

      onUpdateUI();

    });



    socket!.on('turn_update', (data) {

      _isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;

      onUpdateUI();

    });

  }

  /*socket!.on('receive_move', (data) {

      final move = data['move'];

      drawnLines.add([

        Offset(move['from']['x'], move['from']['y']),

        Offset(move['to']['x'], move['to']['y']),

      ]);

      //checkForCompletedBoxes("Opponent");

      _isLocalPlayerTurn = true;

      onUpdateUI();

    });

    socket!.on('turn_update', (data) {

      _isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;

      onUpdateUI();

    });

  }*/



  //jab game band hogi tab ye band ho jayega

*/

  @override
  void onRemove() {
// AudioManager.stopBackgroundMusic();

    super.onRemove();
  }

/* void initializeSocket() {
    if (!isMultiplayerMode) return;

    // Listen for opponent moves

    socket?.on('receive_move', (moveData) {

      print('✅ Opponent move received: $moveData');



      applyOpponentMove(moveData);

      _isLocalPlayerTurn = true;

      turnMessage = "Your turn!";

      onUpdateUI(); // update the UI after applying

    });



    socket?.on('turn_update', (data) {

      _isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;

      turnMessage = _isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";

      onUpdateUI();

    });

    socket?.onDisconnect((_) => print('❌ Disconnected from server'));

  }

*/

/*oid _submitMove(Line line, bool boxCompleted) {

    // Local update first

    lines.add(line);

    onUpdateUI();



    // Server update

    socket!.emit('make_move', {

      'roomId': roomId,

      'move': {

        'from': {'x': line.start.x, 'y': line.start.y},

        'to': {'x': line.end.x, 'y': line.end.y},

      },

      'playerId': _localPlayerId,

      'completedBox': boxCompleted,

    });



    if (!boxCompleted) {

      _isLocalPlayerTurn = false;

      turnMessage = "Opponent's turn";

      onUpdateUI();

    }

  }*/

  void applyOpponentMove(Map<String, dynamic> moveData) {
    final line = Line(
      start: Vector2(moveData['from']['x'], moveData['from']['y']),
      end: Vector2(moveData['to']['x'], moveData['to']['y']),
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

//

// nicevala code kro use 28/7

/* void applyOpponentMove(Map<String, dynamic> moveData) {

    print('✅ applyOpponentMove called with: $moveData');



    // Customize this based on how you're representing moves

    final from = moveData['from'];

    final to = moveData['to'];

    print('Coordinates received – from: $from, to: $to');



    final fromDot = Vector2(from['x'], from['y']);

    final toDot = Vector2(to['x'], to['y']);



    // Add the line to your list of lines

    lines.add(Line(start: fromDot, end: toDot, color: opponentLineColor));

    print('➕ Line added — total now: ${lines.length}');



    onUpdateUI();

    // Re-check boxes, switch turn, etc.

    checkForCompletedBoxes("Opponent");

    isMyTurn = true;

  }

*/

  void initializeGame() {
    isGameActive = true;

    dots = [];

    lines = [];
    completedBoxes = [];

    scorePlayer = 0; //

    scoreComputer = 0; //

// isPlayer1Turn = true; //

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

//  spacing = min(gridWidth, gridHeight) / (gridSize + 1);

/*

    double minDimension = min(size.x, size.y);

    spacing = minDimension / (gridSize + 1); //  Adjust spacing dynamically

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

    overlays.clear(); //  Reset overlays
    overlays.add("scoreOverlay"); //  Score UI ko enable karo
  }

//  final Map<Box, int> animatedBoxes = {}; // Animation ke liye map

//  final Map<Box, double> animationTimers = {}; // Tracks elapsed time per step

// ✅ 1. Pehle `update()` function (Game Logic update yahan hoga)

  @override
  void render(Canvas canvas) {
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
        ..color = Colors.black.withOpacity(0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6.0);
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
                (box.bottomRight.x - box.topLeft.x) / 3.5, //  Dynamic size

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

//  Box Center Position

      final center = Offset(
        (box.topLeft.x + box.bottomRight.x) / 2 - textPainter.width / 2,
        (box.topLeft.y + box.bottomRight.y) / 2 -
            textPainter.height / 2 +
            4, //  Shift text slightly down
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

        Paint()..color = Colors.black.withOpacity(0.15),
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

  /*void onTapDown(TapDownInfo info) {

 

    if (isAITurn) return;

    if (!isGameActive) return; //  Tap ignore when game is over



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



      //  Only play tap sound if box is NOT completed

      if (!boxCompleted) {

        AudioHelper.playLineTapSound(isPlayer1Turn);

      }



      /* //  Box Complete Sound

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

 */

//

//

// uper vala code main he to use kuch mat kr na

//

//

// Helper to decide tag correctly based on mode

  bool handleBoxCompletion() {
    final tag = isComputerMode
        ? (isLocalPlayerTurn ? 'P' : 'C')
        : (isMultiplayerMode
            ? (isLocalPlayerTurn ? 'P1' : 'P2') //multiplayer
            : (isLocalPlayerTurn ? 'P1' : 'P2')); //paas and paas
    return checkForCompletedBoxes(tag);
  }

/* void onTapDown(TapDownInfo info) {

    if (isAITurn || !isGameActive) return;

    if (isMultiplayerMode && !_isLocalPlayerTurn) {

      print('✋ Ignoring tap—Not your turn');

      return;

    }



    final tapOffset = info.eventPosition.global;

    final tapPoint = vmath.Vector2(tapOffset.x, tapOffset.y);

    final nearestLine = _findNearestLine(tapPoint);



    if (nearestLine == null || lineExists(nearestLine.start, nearestLine.end))

      return;



    lines.add(Line(

      start: nearestLine.start,

      end: nearestLine.end,

      color: isMultiplayerMode

          ? _localLineColor

          : (isPlayer1Turn ? Colors.green : Colors.red),

    ));



    bool boxCompleted = _handleBoxCompletion();

    if (!boxCompleted) {

      AudioHelper.playLineTapSound(isPlayer1Turn);

    } else {

      // Optional: Add box complete sound here if needed

      AudioHelper.playBoxCompleteSound(isPlayer1Turn || _isLocalPlayerTurn);

    }



    //  onUpdateUI();

    print('👈 tap detected, nearestLine=$nearestLine');



    if (isMultiplayerMode) {

      socket!.emit('make_move', {

        'roomId': roomId,

        'move': {

          'from': {'x': nearestLine.start.x, 'y': nearestLine.start.y},

          'to': {'x': nearestLine.end.x, 'y': nearestLine.end.y},

          'playerId': _localPlayerId,

        },

        'boxCompleted': boxCompleted,

      });

      if (!boxCompleted) {

        _isLocalPlayerTurn = false;

        turnMessage = "Opponent's Turn";

        socket!.emit('turn_update', {

          'roomId': roomId,

          'currentPlayer': _opponentId,

        });

      }

    } else {

      if (!boxCompleted) togglePlayerTurn();

    }



    checkGameOver();



    onUpdateUI();

  }

*/ ///uper vala code 17/7

//

//

// --- Code to ADD to  ---
  void onTapDown(TapDownInfo info) {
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

  void handleComputerMove(Line nearestLine) {
// We already checked for isLocalPlayerTurn in handleTap, so we can be sure it's the player's turn.
    final line = Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: localLineColor,
    );

    lines.add(line);

    bool boxCompleted = checkForCompletedBoxes('P');
    if (!boxCompleted) {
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
    if (!boxCompleted) {
      togglePlayerTurn(); // Switch to the other local player's turn.
    }
    onUpdateUI();
  }

// --- Corrected _handleMultiplayerMove method ---

  void handleMultiplayerMove(Line line) {
    // 1. Validate it's our turn before sending

    if (!isLocalPlayerTurn) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Wait for your turn!")));
      return;
    }

// 2. Create the move object

    final moveData = {
      'roomId': roomId,
      'move': {
        'from': {'x': line.start.x, 'y': line.start.y},
        'to': {'x': line.end.x, 'y': line.end.y},
        'playerId': _localPlayerId,
      },
      //'boxCompleted': boxCompleted,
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

// Add this new, correct function

  // --- Corrected _initializeSocketListeners method ---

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
// Add this to your socket initialization

  /*void _initializeSocketListeners() {

    socket!.on('receive_move', (data) {

      // Only process opponent moves

      if (data['playerId'] != _localPlayerId) {

        final line = Line(

          start: Vector2(data['move']['from']['x'], data['move']['from']['y']),

          end: Vector2(data['move']['to']['x'], data['move']['to']['y']),

          color: opponentLineColor,

        );



        if (!lineExists(line.start, line.end)) {

          lines.add(line);

          if (!data['boxCompleted']) {

            isLocalPlayerTurn = true;

            turnMessage = "Your turn";

          }

          onUpdateUI();

        }

      }

    });

  }

*/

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

// Add this reconnection method
/*void _reconnectSocket() {

    int retries = 0;

    const maxRetries = 5;

    const retryDelay = Duration(seconds: 2);



    Future.doWhile(() async {

      if (retries >= maxRetries) return false;



      await Future.delayed(retryDelay);

      try {

        if (!socket!.connected) {

          await socket!.connect();

        }



        // Rejoin the room

        socket!.emit('rejoin_room', {

          'roomId': roomId,

          'playerId': _localPlayerId,

        });



        print('✅ Reconnected to server');

        turnMessage = _isLocalPlayerTurn ? "Your turn" : "Opponent's turn";

        onUpdateUI();

        return false; // Stop retrying

      } catch (err) {

        retries++;

        print('🔄 Retry $retries/$maxRetries failed: $err');

        return true; // Continue retrying

      }

    }).then((_) {

      if (retries >= maxRetries) {

        print('❌ Failed to reconnect after $maxRetries attempts');

        turnMessage = "Connection lost";

        onUpdateUI();

      }

    });

  }

*/

  // render method में यही logic रहेगा जितना पहले था

// /// ////

// बाकी सभी methods और socket setup जैसा आपने पहले implement किया

  /* void onTapDown(TapDownInfo info)

    // 1. Basic guards

    if (isAITurn || !isGameActive) return;



    // For multiplayer, ensure it's your turn

    if (isMultiplayerMode && !_isLocalPlayerTurn) {

      print('✋ Ignoring tap—Not your turn');

      return;

    }



    // 2. Find nearest valid line

    final tapOffset = info.eventPosition.global;

    final tapPoint = vmath.Vector2(tapOffset.x, tapOffset.y);

    final nearestLine = _findNearestLine(tapPoint);

    if (nearestLine == null || lineExists(nearestLine.start, nearestLine.end))

      return;



    // 3. Draw locally

    lines.add(

      Line(

        start: nearestLine.start,

        end: nearestLine.end,

        color: isMultiplayerMode

            ? _localLineColor

            : (isPlayer1Turn ? Colors.green : Colors.red),

      ),

    );



    // Check completion and play sound if needed

    bool boxCompleted;

    if (isComputerMode) {

      boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');

    } else {

      final tag = isMultiplayerMode

          ? (_isLocalPlayerTurn ? 'P1' : 'P2')

          : (isPlayer1Turn ? 'P1' : 'P2');

      boxCompleted = checkForCompletedBoxes(tag);

    }

    if (!boxCompleted) AudioHelper.playLineTapSound(isPlayer1Turn);



    onUpdateUI();

    print('👈 tap detected, nearestLine=$nearestLine');



    // 4. Multiplayer actions

    if (isMultiplayerMode) {

      print(

          '➡️ Emitting make_move: room=$roomId, from=${nearestLine.start}, to=${nearestLine.end}');



      socket!.emit('make_move', {

        'roomId': roomId,

        'move': {

          'from': {'x': nearestLine.start.x, 'y': nearestLine.start.y},

          'to': {'x': nearestLine.end.x, 'y': nearestLine.end.y},

          'playerId': _localPlayerId,

        },

      });

      if (!boxCompleted) {

        print('➡️ Emitting turn_update to opponent $_opponentId');



        socket!.emit('turn_update', {

          'roomId': roomId,

          'currentPlayer': _opponentId,

        });



        // Update local turn state

        _isLocalPlayerTurn = false;

        turnMessage = "Opponent's Turn";

        // onUpdateUI();

      }

    } else {

      // 5. Offline / AI / pass-and-play

      if (!boxCompleted) togglePlayerTurn();

    }



    // 6. Finally, check game over:

    checkGameOver();

  }

*/

//@override

/*void onTapDown(TapDownInfo info) {

    // 1. Ignore taps if AI, game over, or not our turn

    if (isAITurn ||

        !isGameActive ||

        (isMultiplayerMode && !_isLocalPlayerTurn)) {

      return;

    }



    // 2. Find valid line to draw

    final touch = info.eventPosition.global;

    final nearest = _findNearestLine(vmath.Vector2(touch.x, touch.y));

    if (nearest == null || lineExists(nearest.start, nearest.end)) return;



    // 3. Add line

    lines.add(Line(

      start: nearest.start,

      end: nearest.end,

      color: isMultiplayerMode

          ? (_isLocalPlayerTurn ? _localLineColor : _opponentLineColor)

          : (isComputerMode

              ? (isPlayer1Turn ? Colors.green : Colors.red)

              : (isPlayer1Turn ? Colors.green : Colors.red)),

    ));



    bool boxCompleted;

    if (isComputerMode) {

      boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');

    } else {

      boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');

    }



    if (!boxCompleted) AudioHelper.playLineTapSound(isPlayer1Turn);

    onUpdateUI(); // render update



    // 4. Emit move & pass turn (multiplayer only)

    if (isMultiplayerMode) {

      socket!.emit('make_move', {

        'roomId': roomId,

        'move': {

          'from': {'x': nearest.start.x, 'y': nearest.start.y},

          'to': {'x': nearest.end.x, 'y': nearest.end.y},

          'playerId': _localPlayerId,

        }

      });

      socket!.emit('turn_update', {

        'roomId': roomId,

        'currentPlayer': _opponentId,

      });



      _isLocalPlayerTurn = false;

      turnMessage = "Opponent's Turn";

    }



    // 5. Local turn switching (AI or pass-and-play)

    if (!boxCompleted && !isMultiplayerMode) {

      togglePlayerTurn();

    }



    checkGameOver();

  }

*/

/* void onTapDown(TapDownInfo info) {

    if (isAITurn) return;

    if (!isGameActive) return; //  Tap ignore when game is over



    if (isMultiplayerMode && !_isLocalPlayerTurn) {

      // !isGameActive ||

      print('✋ Ignoring tap because not my turn');



      return; // 👈 Only allow if it's your turn

    }

    final touchPoint = info.eventPosition.global;

    final nearestLine = _findNearestLine(touchPoint);



    if (nearestLine != null &&

        !lineExists(nearestLine.start, nearestLine.end)) {

      //  Color lineColor = isPlayer1Turn ? Colors.green : Colors.red;

      lines.add(Line(

        start: nearestLine.start,

        end: nearestLine.end,

        color: _localLineColor,

        // lineColor,

      ));

      //onUpdateUI(); //7/13



      bool boxCompleted;

      if (isComputerMode) {

        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P' : 'C');

      } else {

        boxCompleted = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');

      }



      //  Only play tap sound if box is NOT completed

      if (!boxCompleted) {

        AudioHelper.playLineTapSound(isPlayer1Turn);

      }



      /* //  Box Complete Sound

      if (boxCompleted) {

        Future.delayed(Duration(milliseconds: 50), () {

          AudioHelper.playBoxCompleteSound(isPlayer1Turn);

        });

      }



*/

      onUpdateUI();



      //  if (isMultiplayerMode && socket != null && roomId != null) {

      if (isMultiplayerMode) {

        socket!.emit("make_move", {

          'roomId': roomId,

          'move': {

            'from': {'x': nearestLine.start.x, 'y': nearestLine.start.y},

            'to': {'x': nearestLine.end.x, 'y': nearestLine.end.y},

            'playerId':_localPlayerId,

          }f

        });

        socket!.emit("turn_update", {

          'roomId': roomId,

          'currentPlayer': _opponentId,

        });

        _isLocalPlayerTurn = false; // update turn state locally

        turnMessage = "Opponent's Turn";

        isMyTurn = false;

      }



      if (boxCompleted) {

        togglePlayerTurn();

      }

    }



    checkGameOver();

  }*/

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

// 1. ये नई मेथड togglePlayerTurn() के ऊपर डालें

  bool get isMyValidTurn {
    if (!isMultiplayerMode) return true;

    return isLocalPlayerTurn && (socket?.connected ?? false);
  }

  void togglePlayerTurn() {
    // ✅ Multiplayer Mode
    if (isMultiplayerMode) {
      isLocalPlayerTurn = !isLocalPlayerTurn;
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";

      // Emit turn update to server

      socket!.emit('turn_update', {
        'roomId': roomId,
        'currentPlayer': isLocalPlayerTurn ? _localPlayerId : _opponentId,
      });

      onUpdateUI();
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
    //   bool didCompleteBox = checkForCompletedBoxes(isPlayer1Turn ? 'P1' : 'P2');
    if (!isAITurn) return; //  Agar abhi AI ka turn nahi hai to kuch mat karo
    if (!isGameActive) return; //  Prevent AI from moving after game over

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
        isLocalPlayerTurn = true; // Player ka turn start hoga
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
