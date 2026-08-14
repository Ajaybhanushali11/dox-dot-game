import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'game/dot_and_box_game.dart';
import 'models/player.dart';
import 'provider/player_provider.dart';
import 'screens/shared_game_screen.dart';
import 'screens/matching_screen.dart';
import 'config/api_config.dart';
import 'service/socket_service.dart';

class PlayWithMultiplayer extends StatefulWidget {
  const PlayWithMultiplayer({Key? key}) : super(key: key);

  @override
  State<PlayWithMultiplayer> createState() => _PlayWithMultiplayerState();
}

class _PlayWithMultiplayerState extends State<PlayWithMultiplayer> {
  late DotsAndBoxesGame game;
  IO.Socket? socket;
  String roomId = '';

  bool waitingForPeer = false;
  bool gameStarted = false;
  bool connecting = true;
  Timer? _timer;
  String? errorMessage;

  /// Guard flag: prevents setState after dispose.
  bool _disposed = false;
  PlayerProvider? _playerProvider;
  SocketService? _socketService;

  @override
  void initState() {
    super.initState();
    _initializeMultiplayer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    _socketService = Provider.of<SocketService>(context, listen: false);
  }

  /// Safe setState — always executes after the current build frame completes to prevent 'setState() during build' exceptions.
  void _safeSetState(VoidCallback fn) {
    if (_disposed || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && mounted) setState(fn);
    });
  }

  Timer? _retryTimer;

  Future<void> _initializeMultiplayer() async {
    try {
      _playerProvider = Provider.of<PlayerProvider>(context, listen: false);
      _socketService = Provider.of<SocketService>(context, listen: false);

      _playerProvider?.setOpponent(null);
      final localPlayerId = _playerProvider?.currentPlayer?.id;

      if (localPlayerId == null) {
        _safeSetState(() {
          connecting = false;
          errorMessage = 'Player data not found. Please login again.';
        });
        return;
      }

      roomId =
          'room-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      // 1. Build socket with explicit transport and reconnection settings
      socket = IO.io(
        ApiConfig.socketUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .enableReconnection()
            .setReconnectionAttempts(10)
            .setReconnectionDelay(1500)
            .build(),
      );

      // 2. Attach all listeners first so no events are dropped
      _setupSocketListeners(localPlayerId);

      // 3. Initiate connection explicitly
      socket!.connect();

      // 4. If already connected synchronously, emit join_match
      if (socket!.connected) {
        _safeSetState(() => connecting = false);
        socket!.emit('join_match', {'userId': localPlayerId});
      }

      // 5. One-shot fallback timer: only reconnects if the socket failed to connect initially
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 5), () {
        if (_disposed || !mounted || gameStarted || waitingForPeer) return;
        if (socket != null && !socket!.connected) {
          print('🔄 Retrying initial matchmaking connection...');
          socket!.connect();
        }
      });
    } catch (e) {
      _safeSetState(() {
        connecting = false;
        errorMessage = 'Failed to initialize: $e';
      });
    }
  }

  void _setupSocketListeners(String localPlayerId) {
    // 1. Connection success
    socket!.onConnect((_) {
      print("✅ Matchmaking socket connected");
      if (_disposed || !mounted) return;
      _safeSetState(() => connecting = false);
      socket!.emit('join_match', {'userId': localPlayerId});
    });

    socket!.onReconnect((_) {
      print("🔄 Matchmaking socket reconnected");
      if (_disposed || !mounted) return;
      _safeSetState(() => connecting = false);
      if (!gameStarted) {
        socket!.emit('join_match', {'userId': localPlayerId});
      }
    });

    socket!.onConnectError((err) {
      print("❌ Matchmaking socket connect error: $err");
    });

    socket!.onError((err) => print("❌ Socket error: $err"));
    socket!.onDisconnect((_) {
      print("🔌 Matchmaking socket disconnected");
      if (_disposed || !mounted) return;
      if (!gameStarted) {
        _safeSetState(() => connecting = true);
      }
    });

    // 2. Server placed us in the waiting queue
    socket!.on('waiting', (data) {
      print('⏳ Waiting for opponent in queue…');
      _retryTimer?.cancel();
      if (_disposed || !mounted) return;
      _safeSetState(() {
        connecting = false;
        waitingForPeer = true;
      });
    });

    // 3. Opponent found — start the game
    socket!.on('start_game', (data) async {
      print('🎮 Game starting!');
      _timer?.cancel();
      _retryTimer?.cancel();
      if (_disposed || !mounted) return;

      final matchedRoom = data['roomId'] as String;
      final opponentData = data['opponent'] as Map<String, dynamic>;
      final bool youStart = data['youStart'] == true;

      print('🎯 YOU START: $youStart');

      final opponentPlayer = Player.fromJson(opponentData);

      // Safely update providers outside build cycle
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _playerProvider?.setOpponent(opponentPlayer);
        _socketService?.markUserOnline(opponentPlayer.id);
      });

      // Brief visual delay so the connection ring animates to completion.
      await Future.delayed(const Duration(milliseconds: 1500));
      if (_disposed || !mounted) return;

      _safeSetState(() {
        waitingForPeer = false;
        gameStarted = true;
        game = DotsAndBoxesGame(
          socket: socket!,
          roomId: matchedRoom,
          onUpdateUI: () {
            _safeSetState(() {});
          },
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          context: context,
          player1: _playerProvider?.currentPlayer,
          player2: opponentPlayer,
          opponentLineColor: Colors.red,
          initialTurn: youStart,
        );
      });
    });

    // 4. Socket-level error.
    socket!.on('error', (error) {
      print('❌ Socket error: $error');
      if (_disposed || !mounted) return;
      _safeSetState(() {
        connecting = false;
        errorMessage = error.toString();
      });
    });

    // 5. Turn updates — forwarded to game engine.
    // NOTE: Do NOT add a separate listener here. The game's own
    // _initializeSocketListeners sets up the authoritative turn_update
    // handler. Adding a duplicate listener here would interfere.

    // 6. Move errors.
    socket!.on('move_error', (data) {
      if (_disposed || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['error'] ?? 'Invalid move')),
      );
    });

    // 7. Disconnection while waiting.
    socket!.onDisconnect((_) {
      print('🔌 Disconnected');
      if (_disposed || !mounted) return;
      _safeSetState(() => connecting = false);
    });
  }

  void cancelMatch() {
    _timer?.cancel();
    _retryTimer?.cancel();
    try {
      socket?.emit('leave_room', roomId);
      socket?.disconnect();
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _retryTimer?.cancel();
    try {
      socket?.off('connect');
      socket?.off('waiting');
      socket?.off('start_game');
      socket?.off('error');
      socket?.off('turn_update');
      socket?.off('move_error');
      socket?.off('disconnect');
      socket?.disconnect();
      socket?.dispose();
    } catch (_) {}
    super.dispose();
  }

  // ─── build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<PlayerProvider>(context);
    final you = prov.currentPlayer;
    final opp = prov.opponentPlayer;

    // ── Error screen ───────────────────────────────────────────────────────
    if (errorMessage != null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D47A1), Color(0xFF0A1628)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off_rounded,
                      size: 64, color: Colors.redAccent),
                  const SizedBox(height: 16),
                  Text(
                    'Connection Failed',
                    style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // ── Game screen ────────────────────────────────────────────────────────
    if (gameStarted && you != null) {
      return SharedGameScreen(
        game: game,
        showFloatingMenu: true,
        isGradientBackground: false,
      );
    }

    // ── Connecting / Waiting screen ────────────────────────────────────────
    // MatchingScreen handles both states via isConnecting flag.
    if (you != null) {
      return MatchingScreen(
        roomId: roomId.isEmpty ? null : roomId,
        you: you,
        opponent: opp,
        entryFee: 100,
        isFriendMode: false,
        isConnecting: connecting,
        onCancel: cancelMatch,
        onTimeout: () {
          cancelMatch();
          if (mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
      );
    }

    // ── Fallback (player data not yet loaded) ──────────────────────────────
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.blueAccent),
            const SizedBox(height: 16),
            Text('Loading…', style: GoogleFonts.outfit(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}
