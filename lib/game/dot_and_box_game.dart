import 'dart:math';
import 'package:flame/extensions.dart';

import 'package:flame/events.dart';
import 'package:flame/game.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class DotsAndBoxesGame extends FlameGame with TapCallbacks, DragCallbacks {
  final VoidCallback onUpdateUI;
  void Function(bool didWin, bool isDraw)? onOfflineMatchCompleted;

  bool isMultiplayerMode;

  bool isComputerMode;
  bool isPassAndPlayMode;

  final String? roomId;

  final IO.Socket? socket;

  final VoidCallback? onTutorialLineDrawn; //  Optional rakha hai

  Function(String messageId, String playerId, String message, bool isPrivate)?
      onChatMessageReceived;
  Function(String playerId)? onBuddyRequestReceived;
  Function(String playerId)? onBuddyRequestAccepted;
  Function(String playerId)? onBuddyRequestRejected;
  VoidCallback? onLocalBuddyRequestSent;
  VoidCallback? onOpponentDisconnected;
  VoidCallback? onOpponentReconnected;
  VoidCallback? onLocalDisconnected;
  VoidCallback? onLocalReconnected;
  VoidCallback? onRematchRequest;
  VoidCallback? onRematchDeclined;
  void Function(String error)? onChatError;
  Function(String message)? onShowToast;

  final BuildContext? context; // Optional, do not look up context directly

  final Color opponentLineColor;

  final Color localLineColor;

  Player? player1;

  Player? player2;

  // yha ser multiplayer ke liye property he 4  5

  // Add these new properties for multiplayer

  String? _localPlayerId;

  String? _opponentId;

  String? get localPlayerId => _localPlayerId;
  final ValueNotifier<int> uiUpdateNotifier = ValueNotifier<int>(0);

  bool isLocalPlayerTurn = false;
  int turnEndsAt = 0;
  final bool? initialTurn; // Added for initial turn state from server
  final Set<String> _processedMessageIds = {};

  DotsAndBoxesGame({
    required this.onUpdateUI,
    this.onOfflineMatchCompleted,
    this.onTutorialLineDrawn,
    required this.isComputerMode,
    this.isPassAndPlayMode = false,
    this.isMultiplayerMode = false,
    this.socket,
    this.roomId,
    this.context,
    this.onShowToast,
    this.player2,
    this.player1,
    this.entryFee = 100,
    this.initialTurn, // Optional parameter for multiplayer initial turn
    this.onChatMessageReceived,
    this.onBuddyRequestReceived,
    this.onBuddyRequestAccepted,
    this.onBuddyRequestRejected,
    this.onOpponentDisconnected,
    this.onOpponentReconnected,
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

        localLineColor = localLineColor ?? Colors.green.shade500 {
    _localPlayerId = player1?.id;
    _opponentId = player2?.id;
    if (initialTurn != null) {
      isLocalPlayerTurn = initialTurn!;
    }
  }

  vmath.Vector2? dragStartDot; // For drag-to-connect mode
  vmath.Vector2? dragCurrentPos; // Current touch position while dragging

  List<vmath.Vector2> dots = [];

  List<Line> lines = [];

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

  // Chat fields
  String? player1Message;
  String? player2Message;
  double p1MessageTimer = 0.0;
  double p2MessageTimer = 0.0;
  DateTime? p1MessageExpiresAt;
  DateTime? p2MessageExpiresAt;

  ValueNotifier<int> scoreNotifier = ValueNotifier<int>(0); // Add this

  bool _gameOverEmitted = false;
  bool _offlineMatchRecorded = false;
  int? _serverPrizeCoins;
  int entryFee = 100;
  int get prizeCoins => _serverPrizeCoins ?? (entryFee * 1.9).toInt();

  void _recordOfflineMatchResult(bool didWin, bool isDraw) {
    if (isMultiplayerMode || _offlineMatchRecorded) return;
    _offlineMatchRecorded = true;
    onOfflineMatchCompleted?.call(didWin, isDraw);
  }

  void _notifyGameOverToServer({String? explicitWinnerId}) {
    if (!isMultiplayerMode || socket == null || roomId == null) return;
    if (_gameOverEmitted) return;
    _gameOverEmitted = true;

    final String p1Id = player1?.id ?? 'p1';
    final String p2Id = player2?.id ?? 'p2';

    String winnerId;
    String loserId;
    if (explicitWinnerId != null) {
      winnerId = explicitWinnerId;
      loserId = (winnerId == p1Id) ? p2Id : p1Id;
    } else {
      if (scorePlayer > scoreComputer) {
        winnerId = p1Id;
        loserId = p2Id;
      } else if (scoreComputer > scorePlayer) {
        winnerId = p2Id;
        loserId = p1Id;
      } else {
        winnerId = 'draw';
        loserId = 'draw';
      }
    }

    socket!.emit("game_over", {
      "roomId": roomId,
      "winnerId": winnerId,
      "loserId": loserId,
      "winnerScore": max(scorePlayer, scoreComputer),
      "loserScore": min(scorePlayer, scoreComputer),
    });
  }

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

  /// Calculates perpendicular distance from point p to the segment between a and b.
  double distanceToSegment(vmath.Vector2 p, vmath.Vector2 a, vmath.Vector2 b) {
    final double l2 = a.distanceToSquared(b);
    if (l2 == 0) return p.distanceTo(a);
    final double t = max(0.0,
        min(1.0, ((p.x - a.x) * (b.x - a.x) + (p.y - a.y) * (b.y - a.y)) / l2));
    final vmath.Vector2 projection =
        vmath.Vector2(a.x + t * (b.x - a.x), a.y + t * (b.y - a.y));
    return p.distanceTo(projection);
  }

  /// Finds the closest grid dot within [maxDistance] of [position].
  vmath.Vector2? findClosestDot(vmath.Vector2 position, {double? maxDistance}) {
    final double threshold = maxDistance ?? (spacing * 0.42);
    vmath.Vector2? closest;
    double minDistance = double.infinity;

    for (final dot in dots) {
      final double distance = dot.distanceTo(position);
      if (distance < threshold && distance < minDistance) {
        minDistance = distance;
        closest = dot;
      }
    }
    return closest;
  }

  /// Returns the exact grid dot for given column and row.
  vmath.Vector2 getGridDot(int col, int row) {
    if (col >= 0 &&
        col < gridSize &&
        row >= 0 &&
        row < gridSize &&
        dots.length == gridSize * gridSize) {
      return dots[col * gridSize + row];
    }
    return vmath.Vector2((col * spacing) + offsetX, (row * spacing) + offsetY);
  }

  void addLine(Offset start, Offset end) {
    drawLineBetweenDots(offsetToVector2(start), offsetToVector2(end));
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
    player1 ??= Player.development();

    if (isComputerMode) {
      player2 ??= Player.computer();
    } else {
      player2 ??= Player(
        id: 'opponent',
        username: 'Opponent',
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
        usernameSet: true,
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    bool needsUIUpdate = false;

    if (player1Message != null && p1MessageExpiresAt != null) {
      if (DateTime.now().isAfter(p1MessageExpiresAt!)) {
        player1Message = null;
        p1MessageExpiresAt = null;
        p1MessageTimer = 0;
        needsUIUpdate = true;
      }
    } else if (p1MessageTimer > 0) {
      p1MessageTimer -= dt;
      if (p1MessageTimer <= 0) {
        p1MessageTimer = 0;
        player1Message = null;
        needsUIUpdate = true;
      }
    }

    if (player2Message != null && p2MessageExpiresAt != null) {
      if (DateTime.now().isAfter(p2MessageExpiresAt!)) {
        player2Message = null;
        p2MessageExpiresAt = null;
        p2MessageTimer = 0;
        needsUIUpdate = true;
      }
    } else if (p2MessageTimer > 0) {
      p2MessageTimer -= dt;
      if (p2MessageTimer <= 0) {
        p2MessageTimer = 0;
        player2Message = null;
        needsUIUpdate = true;
      }
    }

    if (needsUIUpdate) {
      onUpdateUI();
    }
  }

//
//

  @override
  Future<void> onLoad() async {
    super.onLoad();

    initializeGame();

    initializePlayersFromProvider();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isGameActive && size.x > 0 && size.y > 0) {
        recalculateBoardLayout();
        onUpdateUI();
      }
    });

//initializeSocket(); // yahin call karna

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
      onShowToast
          ?.call("Game room not properly initialized or player data missing!");
      return;
    }

    _localPlayerId = player1!.id;
    _opponentId = player2!.id;

    if (!socket!.connected) {
      socket!.connect();
    }

    print(
        '🔁 Multiplayer setup: local=$_localPlayerId, opp=$_opponentId, room=$roomId');

    // Initialize socket listeners
    _initializeSocketListeners();

    // 🛑 CRITICAL: Emit rejoin_room to ensure the socket channel is actively joined
    // to the room on the server and to fetch authoritative turn/game state.
    socket!.emit('rejoin_room', {
      'roomId': roomId,
      'playerId': _localPlayerId,
    });

    socket!.on('move_rejected', (data) {
      if (lines.isNotEmpty &&
          lines.last.start.x == data['from']['x'] &&
          lines.last.start.y == data['from']['y']) {
        lines.removeLast();
        onUpdateUI();
      }
      onShowToast?.call("Invalid move: ${data['reason']}");
    });
  }

  dynamic Function(dynamic)? _onGameSocketConnect;
  dynamic Function(dynamic)? _onGameSocketReconnect;
  dynamic Function(dynamic)? _onGameSocketDisconnect;
  dynamic Function(dynamic)? _onGameSocketConnectError;

  @override
  void onRemove() {
    if (_onGameSocketConnect != null) {
      socket?.off('connect', _onGameSocketConnect);
    }
    if (_onGameSocketReconnect != null) {
      socket?.off('reconnect', _onGameSocketReconnect);
    }
    if (_onGameSocketDisconnect != null) {
      socket?.off('disconnect', _onGameSocketDisconnect);
    }
    if (_onGameSocketConnectError != null) {
      socket?.off('connect_error', _onGameSocketConnectError);
    }
    socket?.off('receive_move');
    socket?.off('turn_update');
    socket?.off('move_error');
    socket?.off('player_timeout');
    socket?.off('chat_message');
    socket?.off('buddy_request_received');
    socket?.off('buddy_request_accepted');
    socket?.off('buddy_request_rejected');
    socket?.off('game_state_sync');
    socket?.off('opponent_disconnected');
    socket?.off('opponent_reconnected');
    socket?.off('player_forfeited');
    socket?.off('move_rejected');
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

  void resetTurnTimer() {
    if (!isMultiplayerMode) {
      turnEndsAt = DateTime.now().millisecondsSinceEpoch + 15000;
    }
  }

  void initializeGame() {
    isGameActive = true;
    _offlineMatchRecorded = false;

    dots = [];
    lines = [];
    completedBoxes = [];
    dragStartDot = null;
    dragCurrentPos = null;

    scorePlayer = 0;
    scoreComputer = 0;

    player1Timeouts = 0;
    player2Timeouts = 0;
    p1WonByTimeout = null;

    // ✅ CRITICAL FIX: Offline modes MUST start with Player 1's turn!
    if (!isMultiplayerMode) {
      isLocalPlayerTurn = initialTurn ?? true;
      isAITurn = isComputerMode && !isLocalPlayerTurn;
      turnMessage = isLocalPlayerTurn
          ? "Player 1's Turn"
          : (isComputerMode ? "Computer's Turn" : "Player 2's Turn");
      resetTurnTimer();
      if (isAITurn) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _handleComputerTurn();
        });
      }
    } else {
      isLocalPlayerTurn = initialTurn ?? false; // Use the provided initial turn
      turnMessage =
          isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn - Please wait...";
    }

    recalculateBoardLayout();

    overlays.clear(); //  Reset overlays
    overlays.add("scoreOverlay"); //  Score UI ko enable karo
    uiUpdateNotifier.value++;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // 0. Draw warm cream board card behind the dot grid only
    if (dots.isNotEmpty) {
      double minX = dots.first.x;
      double maxX = dots.first.x;
      double minY = dots.first.y;
      double maxY = dots.first.y;
      for (final d in dots) {
        if (d.x < minX) minX = d.x;
        if (d.x > maxX) maxX = d.x;
        if (d.y < minY) minY = d.y;
        if (d.y > maxY) maxY = d.y;
      }
      const boardPad = 28.0;
      final boardRect = Rect.fromLTRB(
        minX - boardPad,
        minY - boardPad,
        maxX + boardPad,
        maxY + boardPad,
      );
      final boardRRect =
          RRect.fromRectAndRadius(boardRect, const Radius.circular(24.0));
      canvas.drawRRect(
        boardRRect.shift(const Offset(0, 8)),
        Paint()
          ..color = Colors.black.withAlpha(80)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16.0),
      );
      canvas.drawRRect(
        boardRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFCF3),
              Color(0xFFF7F0DC),
              Color(0xFFEDE2C8),
            ],
          ).createShader(boardRect),
      );
      // 3D beveled inner tray
      final innerRect = boardRect.deflate(6.5);
      final innerRRect =
          RRect.fromRectAndRadius(innerRect, const Radius.circular(18.0));
      canvas.drawRRect(
        innerRRect,
        Paint()..color = const Color(0xFFFAF5E6),
      );
      canvas.drawRRect(
        innerRRect,
        Paint()
          ..color = const Color(0xFFE0D4B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawRRect(
        boardRRect,
        Paint()
          ..color = Colors.white.withAlpha(220)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // 1. Draw completed boxes FIRST
    for (final box in completedBoxes) {
      final elapsedMs =
          DateTime.now().difference(box.createdAt).inMilliseconds;
      final animationProgress = box.animate
          ? (elapsedMs / 500).clamp(0.0, 1.0).toDouble()
          : 1.0;
      final scale = box.animate
          ? (animationProgress < 0.7
              ? animationProgress / 0.7
              : 1.1 - ((animationProgress - 0.7) / 0.3) * 0.1)
          : 1.0;
      final center = Offset(
        (box.topLeft.x + box.bottomRight.x) / 2,
        (box.topLeft.y + box.bottomRight.y) / 2,
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(scale);
      canvas.translate(-center.dx, -center.dy);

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

      if (box.animate && elapsedMs < 500) {
        final starPaint = Paint()..color = Colors.amber;
        for (final offset in const [
          Offset(-18, -18),
          Offset(18, -18),
          Offset(0, -26),
        ]) {
          canvas.drawCircle(center + offset, 2.5, starPaint);
        }
        final plusPainter = TextPainter(
          text: const TextSpan(
            text: '+1',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        plusPainter.paint(canvas,
            center + Offset(-plusPainter.width / 2, -42 - (elapsedMs / 12)));
      }
      canvas.restore();
    }

    // 2. Draw clean solid lines
    for (final line in lines) {
      final p1 = Offset(line.start.x, line.start.y);
      final p2 = Offset(line.end.x, line.end.y);

      // Main solid colored bar
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = line.color
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // 2.1 Draw in-progress drag preview line
    if (dragStartDot != null && dragCurrentPos != null) {
      final previewPaint = Paint()
        ..color = (isMultiplayerMode ? localLineColor : Colors.green.shade400)
            .withValues(alpha: 0.75)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(dragStartDot!.x, dragStartDot!.y),
        Offset(dragCurrentPos!.x, dragCurrentPos!.y),
        previewPaint,
      );
    }

    // 3. Draw 3D metallic glossy dots on top
    for (final dot in dots) {
      final center = Offset(dot.x, dot.y);

      // Drop shadow under dot
      canvas.drawCircle(
        center + const Offset(0, 2.0),
        10.5,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );

      // Silver metallic outer ring
      canvas.drawCircle(
        center,
        10.0,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFB0BCC8),
              Color(0xFF6B7C8F),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: 10.0)),
      );

      // Dark navy glossy inner sphere
      canvas.drawCircle(
        center,
        6.8,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.35),
            radius: 0.9,
            colors: [
              Color(0xFF3E5778),
              Color(0xFF16253C),
              Color(0xFF0A1322),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: 6.8)),
      );

      // Specular white shine dot
      canvas.drawCircle(
        center + const Offset(-2.2, -2.2),
        1.8,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  bool handleBoxCompletion() {
    final tag = isComputerMode
        ? (isLocalPlayerTurn ? 'P' : 'C')
        : (isMultiplayerMode
            ? (isLocalPlayerTurn ? 'P1' : 'P2') //multiplayer
            : (isLocalPlayerTurn ? 'P1' : 'P2')); //paas and paas
    return checkForCompletedBoxes(tag);
  }

  /// Unified entry point to draw a line between two grid dots across all modes.
  bool drawLineBetweenDots(vmath.Vector2 start, vmath.Vector2 end) {
    if (!isGameActive) return false;

    if (isAITurn) {
      onShowToast?.call("Please wait, computer's turn");
      return false;
    }

    // Multiplayer turn check: disable input on opponent's turn
    if (isMultiplayerMode && !isLocalPlayerTurn) {
      onShowToast?.call("Please wait, opponent's turn");
      return false;
    }

    if (!isValidLine(start, end) || lineExists(start, end)) {
      return false;
    }

    final line = Line(
      start: start,
      end: end,
      color: isMultiplayerMode
          ? localLineColor
          : (isLocalPlayerTurn ? Colors.green.shade500 : Colors.red.shade500),
    );

    if (isMultiplayerMode) {
      handleMultiplayerMove(line);
      return true;
    }

    if (isComputerMode) {
      handleComputerMove(line);
      return true;
    }

    if (isPassAndPlayMode) {
      handlePassAndPlayMove(line);
      return true;
    }

    // Default fallback
    lines.add(line);
    bool boxCompleted = handleBoxCompletion();
    checkGameOver();
    if (!boxCompleted && isGameActive) togglePlayerTurn();
    onUpdateUI();
    return true;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!isGameActive) return;

    if (isAITurn) {
      onShowToast?.call("Please wait, computer's turn");
      return;
    }

    if (isMultiplayerMode && !isLocalPlayerTurn) {
      onShowToast?.call("Please wait, opponent's turn");
      return;
    }

    final vmath.Vector2 tapPoint =
        vmath.Vector2(event.localPosition.x, event.localPosition.y);

    // Directly find and draw the nearest line on single tap
    final nearestLine = findNearestLine(tapPoint);
    if (nearestLine != null &&
        !lineExists(nearestLine.start, nearestLine.end)) {
      drawLineBetweenDots(nearestLine.start, nearestLine.end);
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!isGameActive) return;

    if (isAITurn) {
      onShowToast?.call("Please wait, computer's turn");
      return;
    }

    if (isMultiplayerMode && !isLocalPlayerTurn) {
      onShowToast?.call("Please wait, opponent's turn");
      return;
    }

    final vmath.Vector2 startPos =
        vmath.Vector2(event.localPosition.x, event.localPosition.y);

    final closestDot = findClosestDot(startPos, maxDistance: spacing * 0.45);
    if (closestDot != null) {
      dragStartDot = closestDot;
      dragCurrentPos = startPos;
      uiUpdateNotifier.value++;
      onUpdateUI();
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragStartDot == null) return;

    dragCurrentPos =
        vmath.Vector2(event.localEndPosition.x, event.localEndPosition.y);

    // Check if dragged near a valid adjacent destination dot
    final targetDot =
        findClosestDot(dragCurrentPos!, maxDistance: spacing * 0.38);
    if (targetDot != null &&
        targetDot != dragStartDot &&
        isValidLine(dragStartDot!, targetDot) &&
        !lineExists(dragStartDot!, targetDot)) {
      final start = dragStartDot!;
      dragStartDot = null;
      dragCurrentPos = null;
      drawLineBetweenDots(start, targetDot);
      return;
    }

    uiUpdateNotifier.value++;
    onUpdateUI();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (dragStartDot != null && dragCurrentPos != null) {
      final targetDot =
          findClosestDot(dragCurrentPos!, maxDistance: spacing * 0.45);
      if (targetDot != null &&
          targetDot != dragStartDot &&
          isValidLine(dragStartDot!, targetDot) &&
          !lineExists(dragStartDot!, targetDot)) {
        final start = dragStartDot!;
        dragStartDot = null;
        dragCurrentPos = null;
        drawLineBetweenDots(start, targetDot);
        return;
      }
    }
    dragStartDot = null;
    dragCurrentPos = null;
    uiUpdateNotifier.value++;
    onUpdateUI();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    dragStartDot = null;
    dragCurrentPos = null;
    uiUpdateNotifier.value++;
    onUpdateUI();
  }

  void handleComputerMove(Line nearestLine) {
    final line = Line(
      start: nearestLine.start,
      end: nearestLine.end,
      color: localLineColor,
    );

    lines.add(line);

    bool boxCompleted = checkForCompletedBoxes('P');

    checkGameOver();

    if (!boxCompleted && isGameActive) {
      AudioHelper.playLineTapSound(true);
    }

    if (!boxCompleted && isGameActive) {
      togglePlayerTurn(); // Switch to the AI's turn.
    } else if (boxCompleted && isGameActive) {
      resetTurnTimer();
      uiUpdateNotifier.value++;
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
      AudioHelper.playLineTapSound(isLocalPlayerTurn);
    }

    if (!boxCompleted && isGameActive) {
      togglePlayerTurn(); // Switch to the other local player's turn.
    } else if (boxCompleted && isGameActive) {
      resetTurnTimer();
      uiUpdateNotifier.value++;
    }
    onUpdateUI();
  }

  void handleMultiplayerMove(Line line) {
    if (!isLocalPlayerTurn) {
      onShowToast?.call("Please wait, opponent's turn");
      return;
    }

    if (socket == null || roomId == null) {
      print('❌ Error: socket or roomId is null in handleMultiplayerMove');
      return;
    }

    // 🛑 CRITICAL: Immediately disable local turn to prevent double-taps.
    // The server's turn_update/receive_move will set it back if needed.
    isLocalPlayerTurn = false;
    turnMessage = "Opponent's Turn";
    uiUpdateNotifier.value++;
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
        '  Start: (${normalizedStartX.toStringAsFixed(2)}, ${normalizedStartY.toStringAsFixed(2)}) -> End: (${normalizedEndX.toStringAsFixed(2)}, ${normalizedEndY.toStringAsFixed(2)})');

    final moveData = {
      'roomId': roomId,
      'move': {
        // Send the CLEANED, normalized coordinates
        'from': {'x': normalizedStartX, 'y': normalizedStartY},
        'to': {'x': normalizedEndX, 'y': normalizedEndY},
        'playerId': _localPlayerId,
      },
    };

    socket!.emit('make_move', moveData);
  }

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

  void _initializeSocketListeners() {
    print('📡 Setting up socket listeners');
    if (socket == null) return;

    // Clean up previous game-specific listeners without wiping SocketService global hooks
    if (_onGameSocketConnect != null) {
      socket!.off('connect', _onGameSocketConnect);
    }
    if (_onGameSocketReconnect != null) {
      socket!.off('reconnect', _onGameSocketReconnect);
    }
    if (_onGameSocketDisconnect != null) {
      socket!.off('disconnect', _onGameSocketDisconnect);
    }
    if (_onGameSocketConnectError != null) {
      socket!.off('connect_error', _onGameSocketConnectError);
    }
    socket!.off('receive_move');
    socket!.off('turn_update');
    socket!.off('move_error');
    socket!.off('player_timeout');
    socket!.off('chat_message');
    socket!.off('buddy_request_received');
    socket!.off('buddy_request_accepted');
    socket!.off('buddy_request_rejected');
    socket!.off('game_state_sync');
    socket!.off('opponent_disconnected');
    socket!.off('opponent_reconnected');
    socket!.off('room_status_update');
    socket!.off('player_forfeited');
    socket!.off('chat_error');
    socket!.off('rematch_request');
    socket!.off('rematch_declined');
    socket!.off('rematch_start');
    socket!.off('match_result');

    _onGameSocketConnect = (_) {
      onLocalReconnected?.call();
      if (isMultiplayerMode && isGameActive && roomId != null && _localPlayerId != null) {
        socket?.emit('register_user', _localPlayerId);
        socket?.emit('rejoin_room', {
          'roomId': roomId,
          'playerId': _localPlayerId,
        });
      }
    };
    _onGameSocketReconnect = (_) {
      onLocalReconnected?.call();
      if (isMultiplayerMode && isGameActive && roomId != null && _localPlayerId != null) {
        socket?.emit('register_user', _localPlayerId);
        socket?.emit('rejoin_room', {
          'roomId': roomId,
          'playerId': _localPlayerId,
        });
      }
    };
    _onGameSocketDisconnect = (_) {
      print('🔌 Socket disconnected in game! Attempting reconnection...');
      onLocalDisconnected?.call();
      reconnectSocket();
    };
    _onGameSocketConnectError = (_) {
      onLocalDisconnected?.call();
    };

    socket!.on('connect', _onGameSocketConnect!);
    socket!.on('reconnect', _onGameSocketReconnect!);
    socket!.on('disconnect', _onGameSocketDisconnect!);
    socket!.on('connect_error', _onGameSocketConnectError!);

    socket!.on('player_forfeited', (data) {
      print('🏳️ player_forfeited event received! data: $data');
      onOpponentReconnected?.call();
      if (!isGameActive) return;
      final String winnerPlayerId = data['winnerPlayerId']?.toString() ?? '';

      final bool isLocalWinner = _localPlayerId == winnerPlayerId;

      triggerForfeitGameOver(isLocalWinner: isLocalWinner);
    });

    socket!.on('match_result', (data) {
      final prize = (data['prizeCoins'] as num?)?.toInt();
      if (prize != null) {
        _serverPrizeCoins = prize;
      }
      final String? winnerId = data['winnerId']?.toString();
      if (isGameActive && winnerId != null && winnerId.isNotEmpty) {
        onOpponentReconnected?.call();
        if (winnerId != 'draw') {
          triggerForfeitGameOver(isLocalWinner: winnerId == _localPlayerId);
          return;
        }
      }
      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('chat_error', (data) {
      final error = data['error']?.toString() ?? 'Chat blocked';
      if (onChatError != null) onChatError!(error);
    });

    socket!.on('rematch_request', (_) {
      if (onRematchRequest != null) onRematchRequest!();
    });

    socket!.on('rematch_declined', (_) {
      if (onRematchDeclined != null) onRematchDeclined!();
    });

    socket!.on('rematch_start', (data) {
      initializeGame();
      overlays.remove('restartOverlay');
      isLocalPlayerTurn = data['firstPlayer'] == _localPlayerId;
      turnMessage = isLocalPlayerTurn ? 'Your Turn' : "Opponent's Turn";
      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('opponent_disconnected', (data) {
      print('🔌 opponent_disconnected event received! data: $data');
      if (onOpponentDisconnected != null) {
        onOpponentDisconnected!();
      }
    });

    socket!.on('opponent_reconnected', (data) {
      print('🔌 opponent_reconnected event received! data: $data');
      if (onOpponentReconnected != null) {
        onOpponentReconnected!();
      }
    });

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
      final int colStart =
          ((moveData['from']['x'] as num).toDouble() / 100.0).round();
      final int rowStart =
          ((moveData['from']['y'] as num).toDouble() / 100.0).round();
      final int colEnd =
          ((moveData['to']['x'] as num).toDouble() / 100.0).round();
      final int rowEnd =
          ((moveData['to']['y'] as num).toDouble() / 100.0).round();

      final lineStart = getGridDot(colStart, rowStart);
      final lineEnd = getGridDot(colEnd, rowEnd);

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

      if (boxCompleted) {
        final localBoxCompleted =
            checkForCompletedBoxes(playerId == _localPlayerId ? 'P1' : 'P2');
        AudioHelper.playBoxCompleteSound(playerId == _localPlayerId);
        HapticFeedback.lightImpact();

        if (playerId == _localPlayerId) {
          isLocalPlayerTurn = true;
          turnMessage = "Your Turn (bonus!)";
        } else {
          isLocalPlayerTurn = false;
          turnMessage = "Opponent's Turn (bonus!)";
        }
      } else {
        AudioHelper.playLineTapSound(playerId == _localPlayerId);
      }

      checkGameOver();
      uiUpdateNotifier.value++;
      onUpdateUI();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        uiUpdateNotifier.value++;
        onUpdateUI();
      });
    });

    socket!.on('turn_update', (data) {
      print('🔄 turn_update received: $data');
      isLocalPlayerTurn = data['currentPlayer'] == _localPlayerId;
      turnEndsAt = (data['turnEndsAt'] as num?)?.toInt() ?? turnEndsAt;
      turnMessage =
          isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn - Please wait...";
      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('game_state_sync', (data) {
      print('🔄 game_state_sync received: $data');
      if (!isGameActive) return;

      final serverLines = data['lines'] as List? ?? [];
      final serverScores = Map<String, int>.from(data['scores'] ?? {});
      final serverCurrentPlayer = data['currentPlayer'] as String?;
      turnEndsAt = (data['turnEndsAt'] as num?)?.toInt() ?? turnEndsAt;

      lines.clear();
      for (final move in serverLines) {
        final moveFrom = move['from'];
        final moveTo = move['to'];
        final pId = move['playerId'];

        final int colStart =
            ((moveFrom['x'] as num).toDouble() / 100.0).round();
        final int rowStart =
            ((moveFrom['y'] as num).toDouble() / 100.0).round();
        final int colEnd = ((moveTo['x'] as num).toDouble() / 100.0).round();
        final int rowEnd = ((moveTo['y'] as num).toDouble() / 100.0).round();

        final lineStart = getGridDot(colStart, rowStart);
        final lineEnd = getGridDot(colEnd, rowEnd);

        if (!lineExists(lineStart, lineEnd)) {
          lines.add(Line(
            start: lineStart,
            end: lineEnd,
            color: (pId == _localPlayerId) ? localLineColor : opponentLineColor,
          ));
        }
      }

      final serverBoxes = data['completedBoxes'] as List? ?? [];
      completedBoxes.clear();
      for (final boxData in serverBoxes) {
        final boxId = boxData['boxId'] as String?;
        final pId = boxData['playerId'] as String?;
        if (boxId != null) {
          final coords = boxId.split(',');
          final int col = (double.parse(coords[0]) / 100.0).round();
          final int row = (double.parse(coords[1]) / 100.0).round();

          final vmath.Vector2 topLeft = getGridDot(col, row);
          final vmath.Vector2 bottomRight = getGridDot(col + 1, row + 1);

          final String boxOwnerTag = (pId == _localPlayerId) ? 'P1' : 'P2';
          final Color boxColor =
              (boxOwnerTag == 'P1') ? Colors.green : Colors.red;

          completedBoxes.add(Box(
            topLeft: topLeft,
            bottomRight: bottomRight,
            player: boxOwnerTag,
            color: boxColor,
            animate: false,
          ));
        }
      }

      scorePlayer = serverScores[_localPlayerId] ?? scorePlayer;
      scoreComputer = serverScores[_opponentId] ?? scoreComputer;
      playerScoreNotifier.value = scorePlayer;
      computerScoreNotifier.value = scoreComputer;

      final serverTimeouts = data['timeoutCounts'];
      if (serverTimeouts is Map) {
        if (_localPlayerId != null && serverTimeouts[_localPlayerId] != null) {
          player1Timeouts = (serverTimeouts[_localPlayerId] as num).toInt();
        }
        if (_opponentId != null && serverTimeouts[_opponentId] != null) {
          player2Timeouts = (serverTimeouts[_opponentId] as num).toInt();
        }
      }

      if (serverCurrentPlayer != null) {
        isLocalPlayerTurn = (serverCurrentPlayer == _localPlayerId);
        turnMessage = isLocalPlayerTurn
            ? "Your Turn"
            : "Opponent's Turn - Please wait...";
      }

      onLocalReconnected?.call();
      if (data['opponentOnline'] == false) {
        onOpponentDisconnected?.call();
      } else {
        onOpponentReconnected?.call();
      }

      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('room_status_update', (data) {
      if (!isGameActive || data is! Map) return;
      final bool oppOnline = data['opponentOnline'] == true;
      if (data['currentPlayer'] != null) {
        isLocalPlayerTurn = (data['currentPlayer'] == _localPlayerId);
        turnMessage = isLocalPlayerTurn
            ? "Your Turn"
            : "Opponent's Turn - Please wait...";
      }
      if (data['turnEndsAt'] != null) {
        turnEndsAt = (data['turnEndsAt'] as num).toInt();
      }
      final serverTimeouts = data['timeoutCounts'];
      if (serverTimeouts is Map) {
        if (_localPlayerId != null && serverTimeouts[_localPlayerId] != null) {
          player1Timeouts = (serverTimeouts[_localPlayerId] as num).toInt();
        }
        if (_opponentId != null && serverTimeouts[_opponentId] != null) {
          player2Timeouts = (serverTimeouts[_opponentId] as num).toInt();
        }
      }
      if (oppOnline) {
        onOpponentReconnected?.call();
      }
      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('move_error', (data) {
      print('❌ Server move error: ${data['error']}');
      isLocalPlayerTurn = true;
      turnMessage = "Your Turn";
      uiUpdateNotifier.value++;
      onUpdateUI();
      onShowToast?.call("Error: ${data['error']}");
    });

    socket!.on('player_timeout', (data) {
      print('⏱️ player_timeout received: $data');
      if (!isGameActive) return;

      final String timedOutPlayerId = data['timedOutPlayerId'] as String;
      final String nextPlayerId = data['nextPlayerId'] as String;
      final int? serverTimeoutCount = (data['timeoutCount'] as num?)?.toInt();
      if (data['turnEndsAt'] != null) {
        turnEndsAt = (data['turnEndsAt'] as num).toInt();
      } else {
        turnEndsAt = DateTime.now().millisecondsSinceEpoch + 15000;
      }

      final bool isPlayer1 = timedOutPlayerId == _localPlayerId;

      if (isPlayer1) {
        player1Timeouts = serverTimeoutCount ?? (player1Timeouts + 1);
        if (player1Timeouts >= maxTimeouts) {
          onOpponentReconnected?.call();
          p1WonByTimeout = false;
          final oppName = player2?.username ?? 'Opponent';
          triggerTimeoutGameOver(winnerLabel: "🎉 $oppName Wins!");
          return;
        }
      } else {
        player2Timeouts = serverTimeoutCount ?? (player2Timeouts + 1);
        if (player2Timeouts >= maxTimeouts) {
          onOpponentReconnected?.call();
          p1WonByTimeout = true;
          final localName = player1?.username ?? 'You';
          triggerTimeoutGameOver(winnerLabel: "🎉 $localName Wins!");
          return;
        }
      }

      isLocalPlayerTurn = nextPlayerId == _localPlayerId;
      turnMessage = isLocalPlayerTurn ? "Your Turn" : "Opponent's Turn";

      uiUpdateNotifier.value++;
      onUpdateUI();
    });

    socket!.on('chat_message', (data) {
      print('💬 chat_message received: $data');
      final messageId = data['messageId'] as String?;
      final playerId = data['playerId'] as String;
      final message = data['message'] as String;
      final isPrivate = data['isPrivate'] as bool? ?? false;

      if (messageId != null) {
        if (_processedMessageIds.contains(messageId)) {
          print('⚠️ Duplicate message ignored: $messageId');
          return;
        }
        _processedMessageIds.add(messageId);
      }

      if (playerId == player1?.id ||
          (playerId == _localPlayerId && _localPlayerId != null)) {
        player1Message = message;
        p1MessageExpiresAt = DateTime.now().add(const Duration(seconds: 3));
        p1MessageTimer = 3.0;
      } else {
        player2Message = message;
        p2MessageExpiresAt = DateTime.now().add(const Duration(seconds: 3));
        p2MessageTimer = 3.0;
      }
      uiUpdateNotifier.value++;
      onUpdateUI();

      if (onChatMessageReceived != null) {
        onChatMessageReceived!(messageId ?? '', playerId, message, isPrivate);
      }
    });

    socket!.on('buddy_request_received', (data) {
      if (onBuddyRequestReceived != null &&
          data['fromPlayerId'] != _localPlayerId) {
        onBuddyRequestReceived!(data['fromPlayerId']);
      }
    });

    socket!.on('buddy_request_accepted', (data) {
      if (onBuddyRequestAccepted != null) {
        onBuddyRequestAccepted!(data['fromPlayerId']);
      }
    });

    socket!.on('buddy_request_rejected', (data) {
      if (onBuddyRequestRejected != null) {
        onBuddyRequestRejected!(data['fromPlayerId']);
      }
    });
  }

  void sendChatMessage(String message, {bool isPrivate = false}) {
    if (socket != null && isMultiplayerMode) {
      socket!.emit('send_chat', {
        'roomId': roomId,
        'playerId': _localPlayerId,
        'message': message,
        'isPrivate': isPrivate,
      });
    }
  }

  void sendBuddyRequest() {
    if (socket != null && isMultiplayerMode) {
      socket!.emit('send_buddy_request', {
        'roomId': roomId,
        'fromPlayerId': _localPlayerId,
      });
      onLocalBuddyRequestSent?.call();
    }
  }

  void acceptBuddyRequest() {
    if (socket != null && isMultiplayerMode) {
      socket!.emit('accept_buddy_request', {
        'roomId': roomId,
        'fromPlayerId': _localPlayerId,
      });
    }
  }

  void rejectBuddyRequest() {
    if (socket != null && isMultiplayerMode) {
      socket!.emit('reject_buddy_request', {
        'roomId': roomId,
        'fromPlayerId': _localPlayerId,
      });
    }
  }

  void leaveGame() {
    isGameActive = false;
    socket?.disconnect();
  }

  void requestRematch() {
    socket?.emit('rematch_request', {
      'roomId': roomId,
      'fromPlayerId': _localPlayerId,
    });
  }

  void acceptRematch() {
    socket?.emit('rematch_accepted', {
      'roomId': roomId,
      'fromPlayerId': _localPlayerId,
    });
  }

  void declineRematch() {
    socket?.emit('rematch_declined', {'roomId': roomId});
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

  void checkOpponentStatus() {
    if (!isMultiplayerMode || !isGameActive || socket == null || roomId == null) {
      return;
    }
    if (!socket!.connected) {
      onLocalDisconnected?.call();
      reconnectSocket();
      return;
    }
    socket!.emit('check_opponent_status', {
      'roomId': roomId,
      'playerId': _localPlayerId,
    });
  }

  void reconnectSocket() {
    if (socket == null || !isGameActive) return;
    if (socket!.connected) {
      onLocalReconnected?.call();
      socket!.emit('register_user', _localPlayerId);
      socket!.emit(
          'rejoin_room', {'roomId': roomId, 'playerId': _localPlayerId});
      return;
    }
    int retries = 0;
    const maxRetries = 8;
    const retryDelay = Duration(seconds: 2);
    Future.doWhile(() async {
      if (!isGameActive || retries >= maxRetries) return false;
      try {
        if (socket != null && !socket!.connected) {
          socket!.connect();
        }
      } catch (err) {
        print('🔄 Retry $retries/$maxRetries failed: $err');
      }
      await Future.delayed(retryDelay);
      if (!isGameActive) return false;
      if (socket != null && socket!.connected) {
        onLocalReconnected?.call();
        socket!.emit('register_user', _localPlayerId);
        socket!.emit(
            'rejoin_room', {'roomId': roomId, 'playerId': _localPlayerId});
        print('🔄 Reconnected and rejoined room $roomId');
        return false;
      }
      retries++;
      return retries < maxRetries;
    });
  }

  Line? findNearestLine(vmath.Vector2 point) {
    // Generous threshold: 45% of spacing
    final double threshold = spacing * 0.45;
    Line? bestLine;
    double minDistance = double.infinity;

    for (int i = 0; i < dots.length; i++) {
      for (int j = i + 1; j < dots.length; j++) {
        final dot1 = dots[i];
        final dot2 = dots[j];
        if (isValidLine(dot1, dot2) && !lineExists(dot1, dot2)) {
          final double dist = distanceToSegment(point, dot1, dot2);
          if (dist < threshold && dist < minDistance) {
            minDistance = dist;
            bestLine = Line(start: dot1, end: dot2, color: Colors.black);
          }
        }
      }
    }

    return bestLine;
  }

  bool lineExists(vmath.Vector2 start, vmath.Vector2 end) {
    const double tolerance =
        5.0; // Margin of error for float coordinate matching

    return lines.any((line) {
      final matchForward = (line.start - start).length < tolerance &&
          (line.end - end).length < tolerance;

      final matchReverse = (line.start - end).length < tolerance &&
          (line.end - start).length < tolerance;

      return matchForward || matchReverse;
    });
  }

  bool isValidLine(vmath.Vector2 dot1, vmath.Vector2 dot2) {
    final double dx = (dot1.x - dot2.x).abs();
    final double dy = (dot1.y - dot2.y).abs();
    const double tolerance =
        8.0; // Margin of error for float coordinate matching

    // Vertical line: dx is near 0 and dy is near spacing
    final bool isVertical = dx < tolerance && (dy - spacing).abs() < tolerance;

    // Horizontal line: dy is near 0 and dx is near spacing
    final bool isHorizontal =
        dy < tolerance && (dx - spacing).abs() < tolerance;

    return isVertical || isHorizontal;
  }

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
        resetTurnTimer();
        uiUpdateNotifier.value++;
        onUpdateUI();
      } else {
        // player ak turn tha ab ai ka turn
        isLocalPlayerTurn = false;
        isAITurn = true; // ai ko active kiya
        turnMessage = "Computer's Turn";
        resetTurnTimer();
        uiUpdateNotifier.value++;
        onUpdateUI();
        Future.delayed(const Duration(milliseconds: 500), () {
          _handleComputerTurn();
        });
      }
    } else {
      _handlePassAndPlayTurn();
    }
  }

// **Pass-and-Play Mode (Same Device)**

  void _handlePassAndPlayTurn() {
    bool didCompleteBox =
        checkForCompletedBoxes(isLocalPlayerTurn ? 'P1' : 'P2');

    if (didCompleteBox) {
      print(
          " Box completed! ${isLocalPlayerTurn ? 'Player 1' : 'Player 2'} plays again.");
      resetTurnTimer();
      uiUpdateNotifier.value++;
      onUpdateUI();
      return;
    }
    isLocalPlayerTurn = !isLocalPlayerTurn;

    turnMessage = isLocalPlayerTurn ? "Player 1's Turn" : "Player 2's Turn";
    resetTurnTimer();

    print(" Turn Switched: ${isLocalPlayerTurn ? 'Player 1' : 'Player 2'}");

    uiUpdateNotifier.value++;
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
        vmath.Vector2 bottomLeft = dots[i * gridSize + j + 1];
        vmath.Vector2 topRight = dots[(i + 1) * gridSize + j];
        vmath.Vector2 bottomRight = dots[(i + 1) * gridSize + j + 1];

        // Check all four sides
        bool topLine = lineExists(topLeft, topRight);
        bool rightLine = lineExists(topRight, bottomRight);
        bool bottomLine = lineExists(bottomLeft, bottomRight);
        bool leftLine = lineExists(topLeft, bottomLeft);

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
      uiUpdateNotifier.value++;
      onUpdateUI();

      // Play winner sound after a short delay
      Future.delayed(const Duration(milliseconds: 200), () {
        AudioHelper.playWinSound();
      });

      // Show the complete detailed Game Over UI immediately
      if (!overlays.isActive('restartOverlay')) {
        overlays.add('restartOverlay');
      }

      _recordOfflineMatchResult(
        scorePlayer > scoreComputer,
        scorePlayer == scoreComputer,
      );
      _notifyGameOverToServer();
    }
  }

  void handlePlayerTimeout({required bool isPlayer1}) {
    if (!isGameActive) return;

    if (isMultiplayerMode) {
      final String? timedOutPlayerId = isPlayer1 ? _localPlayerId : _opponentId;
      if (timedOutPlayerId != null && socket != null && roomId != null) {
        print('⏱️ Emitting timeout_occurred for player: $timedOutPlayerId');
        socket!.emit('timeout_occurred', {
          'roomId': roomId,
          'playerId': timedOutPlayerId,
        });
      }
      return;
    }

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
    uiUpdateNotifier.value++;
    onUpdateUI();
  }

  void triggerTimeoutGameOver({required String winnerLabel}) {
    isGameActive = false;
    winnerText = winnerLabel;
    print("Game Over by Timeout! Winner: $winnerText");
    uiUpdateNotifier.value++;
    onUpdateUI();

    Future.delayed(const Duration(milliseconds: 200), () {
      AudioHelper.playWinSound();
    });

    if (!overlays.isActive('restartOverlay')) {
      overlays.add('restartOverlay');
    }

    _recordOfflineMatchResult(
      p1WonByTimeout == true,
      p1WonByTimeout == null,
    );

    final String? winningId = (p1WonByTimeout == true)
        ? player1?.id
        : (p1WonByTimeout == false ? player2?.id : null);
    _notifyGameOverToServer(explicitWinnerId: winningId);
  }

  void triggerForfeitGameOver({required bool isLocalWinner}) {
    isGameActive = false;

    final bool isLocalP1 = (player1 != null && _localPlayerId == player1!.id);
    p1WonByTimeout = isLocalP1 ? isLocalWinner : !isLocalWinner;

    final String winningUsername = isLocalWinner
        ? (player1 != null && isLocalP1
            ? player1!.username
            : (player2?.username ?? "You"))
        : (player1 != null && isLocalP1
            ? (player2?.username ?? "Opponent")
            : (player1?.username ?? "Opponent"));

    winnerText = isLocalWinner ? "🎉 $winningUsername Wins!" : "Opponent Won";
    print(
        "Game Over by Forfeit! Local won: $isLocalWinner, Winner Text: $winnerText");

    uiUpdateNotifier.value++;
    onUpdateUI();

    Future.delayed(const Duration(milliseconds: 150), () {
      if (isLocalWinner) {
        AudioHelper.playWinSound();
      }
    });

    if (!overlays.isActive('restartOverlay')) {
      overlays.add('restartOverlay');
    }

    _recordOfflineMatchResult(isLocalWinner, false);

    final String? winningId = isLocalWinner
        ? _localPlayerId
        : (player1?.id == _localPlayerId ? player2?.id : player1?.id);
    _notifyGameOverToServer(explicitWinnerId: winningId);
  }

  void forfeitGame() {
    if (socket != null && isMultiplayerMode && roomId != null) {
      socket!.emit('forfeit_game', {
        'roomId': roomId,
        'playerId': _localPlayerId,
      });
      return;
    }
    triggerForfeitGameOver(isLocalWinner: false);
  }

  void recalculateBoardLayout() {
    if (size.x <= 0 || size.y <= 0) return;

    const double scoreboardHeight = 240.0; // ScoreOverlay height with buffer for expanded speech bubbles
    const double buttonsHeight = 76.0; // FAB button (56) + bottom: 20
    const double gap = 20.0; // Gap between UI elements and grid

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
    offsetY = max(0, offsetY - 40);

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isGameActive && this.size.x > 0 && this.size.y > 0) {
        recalculateBoardLayout();
        onUpdateUI();
      }
    });
  }
}
