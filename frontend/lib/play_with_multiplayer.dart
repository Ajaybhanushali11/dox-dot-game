/*import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'game/dot_and_box_game.dart';
import 'screens/shared_game_screen.dart';

class PlayWithMultiplayer extends StatefulWidget {
  const PlayWithMultiplayer({
    super.key,
  });

  @override
  State<PlayWithMultiplayer> createState() => _PlayWithMultiplayerState();
}

class _PlayWithMultiplayerState extends State<PlayWithMultiplayer> {
  late DotsAndBoxesGame game;
  late IO.Socket socket;
  late String roomId;
  bool waitingForPeer = false;
  bool gameStarted = false;

  @override
  void initState() {
    super.initState();

    //roomId = 'room-123'; // You can make this dynamic later

    socket = IO.io('http://192.168.0.107:3000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true, //false
      //✅ Ensure this is true! yha false aayega 2 player connect ke liye
    });

    socket.connect();

    socket.onConnect((_) {
      print('✅ Connected to server');
      socket.emit('join_room', roomId);
    });
    socket.on('waiting', (_) {
      print('⏳ Waiting for opponent');
      setState(() {
        gameStarted = false;
        waitingForPeer = true;
      });
    });

    socket.on('start_game', (data) {
      roomId = data['roomId'] as String;
      print('🎮 Matched in room: $roomId');
      setState(() {
        gameStarted = true;
        game = DotsAndBoxesGame(
          onUpdateUI: () => setState(() {}),
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          socket: socket,
          roomId: roomId,
          context: context,
        );
        game.initializeSocket();
        // gameStarted = true; ye change kiya he check kr ne ke liye multiplayer
      });
    }); // ✅ Error Handlers (helpful for debuggi
    socket.on('connect_error', (data) {
      print('❌ Connect Error: $data');
    });

    socket.on('error', (data) {
      print('❌ General Socket Error: $data');
    });

    socket.onDisconnect((_) {
      print('❌ Disconnected from server');
    });
  }

  void restartGame() {
    game.initializeGame();
    game.overlays.remove('confettiWinnerOverlay');
    game.overlays.remove('restartOverlay');
  }

  void goBack() {
    Navigator.pop(context);
  }

  void dispose() {
    socket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (waitingForPeer && !gameStarted) {
      // Show waiting UI
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Waiting for opponent...'),
            ],
          ),
        ),
      );
    }

    if (gameStarted) {
      // Show game
      return Scaffold(
        body: SharedGameScreen(
          game: game,
          showFloatingMenu: true,
          isGradientBackground: false,
        ),
      );
    }

    // Default loading (e.g. connecting)
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
*/
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'game/dot_and_box_game.dart';
import 'models/player.dart';
import 'provider/player_provider.dart';
import 'screens/shared_game_screen.dart';
import 'screens/waiting_multiplayer_screen.dart';

class PlayWithMultiplayer extends StatefulWidget {
  const PlayWithMultiplayer({Key? key}) : super(key: key);

  @override
  State<PlayWithMultiplayer> createState() => _PlayWithMultiplayerState();
}

class _PlayWithMultiplayerState extends State<PlayWithMultiplayer> {
  late DotsAndBoxesGame game;
  late IO.Socket socket;
  late String roomId;
  bool waitingForPeer = false;
  bool gameStarted = false;
  Duration elapsed = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    roomId =
        'room-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    socket = IO.io(
      'http://192.168.0.102:3000',
      IO.OptionBuilder()
          .setTransports(kIsWeb ? ['polling'] : ['websocket'])
          .enableAutoConnect()
          .build(),
    );
    /* socket = IO.io('http://192.168.0.107:3000', <String, dynamic>{
      'transports':kIsWeb? ['polling', 'websocket'] : ['websocket'],
      'upgrade': true,
      'autoConnect': true,
    });
*/
    socket.connect();

    socket.onConnect((_) {
      print('✅ Connected to server');
      socket.emit('join_match');
    });

    socket.on('waiting', (_) {
      print('⏳ Waiting for peer…');
      setState(() {
        waitingForPeer = true;
        elapsed = Duration.zero;
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => elapsed += const Duration(seconds: 1));
        });
      });
    });

    socket.on('start_game', (data) {
      print('🚀 start_game data: $data');
      final matchedRoom = data['roomId'] as String;
      final oppJson = Map<String, dynamic>.from(data['opponent']);

      final provider = Provider.of<PlayerProvider>(context, listen: false);
      provider.setOpponent(Player.fromJson(oppJson));

      _timer?.cancel();

      setState(() {
        waitingForPeer = false;
        gameStarted = true;
        game = DotsAndBoxesGame(
          socket: socket,
          roomId: matchedRoom,
          onUpdateUI: () => setState(() {}),
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          context: context,
          player1: provider.currentPlayer,
          player2: provider.opponentPlayer,
           opponentLineColor: Colors.red,
        );
      });
    });
    socket.onError((err) => print('❌ Socket error: $err'));
    socket.onDisconnect((_) => print('🔌 Socket disconnected'));
  }

  void startTimer() {
    _timer?.cancel();
    elapsed = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => elapsed += const Duration(seconds: 1));
    });
  }

  void cancelMatch() {
    socket.emit('leave_room', roomId);
    _timer?.cancel();
    setState(() {
      waitingForPeer = false;
      elapsed = Duration.zero;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    socket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<PlayerProvider>(context);
    final you = prov.currentPlayer!;
    final opp = prov.opponentPlayer;

    if (waitingForPeer && !gameStarted) {
      return MultiplayerWaitingScreen(
        roomId: roomId,
        you: you,
        opponent: opp,
        entryFee: 100,
        elapsed: elapsed,
        onCancel: cancelMatch,
      );
    }

    if (gameStarted) {
      return SharedGameScreen(
        game: game,
        showFloatingMenu: true,
        isGradientBackground: false,
      );
    }

    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
