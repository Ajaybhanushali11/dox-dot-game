import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'game/dot_and_box_game.dart';
import 'models/player.dart';
import 'screens/shared_game_screen.dart';

class PlayWithMultiplayer extends StatefulWidget {
  final Player player;
  
  const PlayWithMultiplayer({super.key, required this.player});

  @override
  State<PlayWithMultiplayer> createState() => _PlayWithMultiplayerState();
}

class _PlayWithMultiplayerState extends State<PlayWithMultiplayer> {
  late DotsAndBoxesGame game;
  late IO.Socket socket;
  late String roomId;
  bool gameStarted = false;

  @override
  void initState() {
    super.initState();

    roomId = 'room-123'; // You can make this dynamic later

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

    socket.on('start_game', (data) {
      print('🎮 Game started with data: $data'); // <-- See if this prints

      setState(() {
        gameStarted = true;
        game = DotsAndBoxesGame(
          onUpdateUI: () => setState(() {}),
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          socket: socket,
          roomId: roomId, context: context,
        );
        game.initializeSocket();
        gameStarted = true;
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
    return Scaffold(
      body: gameStarted
          ? SharedGameScreen(
            //  player: widget.player,
              game: game,
              showFloatingMenu: true,
              isGradientBackground: false, // optional
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
