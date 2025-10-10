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
*/ /*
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
      'http://192.168.0.103:3000',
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
*/ /*import 'dart:async';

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
  
  // ✅ FIX: Set initial state to TRUE for immediate Waiting Screen display
  bool waitingForPeer = true; 
  
  bool gameStarted = false;
  Duration elapsed = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    
    // 1. Setup Initial State and Timer
    roomId = 'room-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    
    // Start the timer immediately
    _startTimer();

    // 2. Socket Initialization
    socket = IO.io(
      // Ensure this IP is correct!
      'http://192.168.0.103:3000', 
      IO.OptionBuilder()
          .setTransports(kIsWeb ? ['polling'] : ['websocket'])
          .enableAutoConnect()
          .build(),
    );
    
    // 3. Setup Listeners and Connect
    _setupSocketListeners();
    socket.connect(); 
  }

  // Helper method to start the timer cleanly
  void _startTimer() {
    _timer?.cancel();
    elapsed = Duration.zero;
    // Start the timer
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => elapsed += const Duration(seconds: 1));
      }
    });
  }

  void _setupSocketListeners() {
    // 1. Connection Success: Emit join_match
    socket.onConnect((_) {
      print('✅ Connected to server. Emitting join_match...');
      socket.emit('join_match'); 
    });

    // 2. Server Acknowledges: Player is in waiting queue
    socket.on('waiting', (_) {
      print('⏳ Server acknowledged: Waiting for peer…');
      // If we receive 'waiting' again (e.g., reconnection), restart the timer
      if (mounted && !waitingForPeer) {
        setState(() {
          waitingForPeer = true;
          _startTimer();
        });
      }
    });

    // 3. Game Start: Opponent found
    socket.on('start_game', (data) {
      print('🚀 Opponent Found! Start game data received: $data');
      _timer?.cancel();
      
      final matchedRoom = data['roomId'] as String;
      // Use null check just in case server sends incomplete data (though opponent should be non-null)
      final oppJson = Map<String, dynamic>.from(data['opponent'] ?? {}); 

      final provider = Provider.of<PlayerProvider>(context, listen: false);

      // Update opponent state using provider
      if (oppJson.isNotEmpty) {
        provider.setOpponent(Player.fromJson(oppJson));
      }

      if (mounted) {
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
      }
    });

    // Error and Disconnect handlers
    socket.onError((err) => print('❌ Socket error: $err'));
    socket.onDisconnect((_) => print('🔌 Socket disconnected'));
  }

  void cancelMatch() {
    // Notify server that we are leaving the queue
    socket.emit('leave_room', roomId); 
    
    _timer?.cancel();
    // Navigate back to the previous screen
    Navigator.of(context).pop(); 
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Socket disposal is crucial to avoid memory leaks
    socket.dispose(); 
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Player data fetch using Provider
    final prov = Provider.of<PlayerProvider>(context);
    // Ensure currentPlayer is not null before using 'you'
    final you = prov.currentPlayer!; 
    final opp = prov.opponentPlayer;

    // 1. Game Started
    if (gameStarted) {
      return SharedGameScreen(
        game: game,
        showFloatingMenu: true,
        isGradientBackground: false,
      );
    }

    // 2. Waiting (This runs immediately because waitingForPeer is true in initState)
    if (waitingForPeer) {
      return MultiplayerWaitingScreen(
        roomId: roomId,
        you: you,
        // Pass the latest opponent data (will be null initially)
        opponent: opp, 
        entryFee: 100,
        elapsed: elapsed,
        onCancel: cancelMatch,
      );
    }
    
    // 3. Fallback (Should rarely be reached, only if connection fails immediately)
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}*/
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

  // ✅ FIX 1: Set initial state to TRUE for immediate Waiting Screen display
  bool waitingForPeer = true;

  bool gameStarted = false;
  Duration elapsed = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    // Access Provider to get the current player's ID immediately
    final provider = Provider.of<PlayerProvider>(context, listen: false);
    final localPlayerId = provider.currentPlayer!.id; // Get the MongoDB User ID

    // 1. Setup Initial State and Timer
    roomId =
        'room-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    // Start the timer immediately (since waitingForPeer is true in declaration)
    _startTimer();

    // 2. Socket Initialization
    socket = IO.io(
      'http://192.168.0.106:3000', // YOUR SERVER IP
      IO.OptionBuilder()
          .setTransports(kIsWeb ? ['polling'] : ['websocket'])
          .enableAutoConnect()
          .build(),
    );

    // 3. Setup Listeners and Connect
    // ✅ FIX 2: Pass the permanent User ID to the listener setup
    _setupSocketListeners(localPlayerId);
    socket.connect();
  }

  // Helper method to start the timer cleanly
  void _startTimer() {
    _timer?.cancel();
    elapsed = Duration.zero;
    // Start the timer
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => elapsed += const Duration(seconds: 1));
      }
    });
  }

  // Method signature changed to accept the crucial User ID
  void _setupSocketListeners(String localPlayerId) {
    // 1. Connection Success: Emit join_match
    socket.onConnect((_) {
      print(
          '✅ Connected to server. Emitting join_match with ID: $localPlayerId');

      // ✅ CRITICAL FIX 3: Send the permanent User ID to the Server
      socket.emit('join_match', {'userId': localPlayerId});
    });

    // 2. Server Acknowledges: Player is in waiting queue
    socket.on('waiting', (_) {
      print('⏳ Server acknowledged: Waiting for peer…');
      if (mounted && !waitingForPeer) {
        setState(() {
          waitingForPeer = true;
          _startTimer();
        });
      }
    });

    // 3. Game Start: Opponent found
    socket.on('start_game', (data) {
      print('🚀 Opponent Found! Start game data received: $data');
      _timer?.cancel();

      final matchedRoom = data['roomId'] as String;
      final oppJson = Map<String, dynamic>.from(data['opponent'] ?? {});

      final provider = Provider.of<PlayerProvider>(context, listen: false);
      Player? opponentPlayer; // Local variable for opponent

      // Update opponent state using provider
      if (oppJson.isNotEmpty) {
        // Create the Player object from JSON
        opponentPlayer = Player.fromJson(oppJson);
        provider.setOpponent(opponentPlayer); // Save it to provider
      } else {
        // Fallback: Agar opponent data khaali aaya, toh opponent ko temporary object do
        // Taki player2.id null na ho
        opponentPlayer = provider
            .opponentPlayer; // Use whatever is in provider (or a default guest)
      }

      // Yahaan ham final opponentPlayer object ko use karenge

      if (mounted) {
        setState(() {
          waitingForPeer = false;
          gameStarted = true;

          // Game object creation
          game = DotsAndBoxesGame(
            socket: socket,
            roomId: matchedRoom,
            onUpdateUI: () => setState(() {}),
            isMultiplayerMode: true,
            isComputerMode: false,
            isPassAndPlayMode: false,
            context: context,

            player1: provider.currentPlayer,
            // ✅ FIX: opponentPlayer variable ko use karen
            player2: opponentPlayer,

            opponentLineColor: Colors.red,
          );
        });
      }
    });
    // Error and Disconnect handlers
    socket.onError((err) => print('❌ Socket error: $err'));
    socket.onDisconnect((_) => print('🔌 Socket disconnected'));
  }

  void cancelMatch() {
    socket.emit('leave_room', roomId);
    _timer?.cancel();
    // Navigate back to the previous screen
    Navigator.of(context).pop();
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

    if (gameStarted) {
      return SharedGameScreen(
        game: game,
        showFloatingMenu: true,
        isGradientBackground: false,
      );
    }

    if (waitingForPeer) {
      return MultiplayerWaitingScreen(
        roomId: roomId,
        you: you,
        opponent: opp,
        entryFee: 100,
        elapsed: elapsed,
        onCancel: cancelMatch,
      );
    }

    // Fallback
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
