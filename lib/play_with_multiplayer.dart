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

  @override
  void initState() {
    super.initState();
    _initializeMultiplayer();
  }

  /// Safe setState — never calls setState on a disposed or unmounted widget.
  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) setState(fn);
  }

  Future<void> _initializeMultiplayer() async {
    try {
      final provider = Provider.of<PlayerProvider>(context, listen: false);
      final localPlayerId = provider.currentPlayer?.id;

      if (localPlayerId == null) {
        _safeSetState(() {
          connecting = false;
          errorMessage = 'Player data not found. Please login again.';
        });
        return;
      }

      roomId =
          'room-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      const String serverIP = '192.168.0.104';
      socket = IO.io(
        'http://$serverIP:3000',
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .build(),
      );

      // Disable auto-reconnect — we handle it via UI cancel/retry flow.
      socket!.io.options?['reconnection'] = false;

      _setupSocketListeners(localPlayerId);
      socket!.connect();
    } catch (e) {
      _safeSetState(() {
        connecting = false;
        errorMessage = 'Failed to initialize: $e';
      });
    }
  }

  void _setupSocketListeners(String localPlayerId) {
    // 1. Connection success.
    socket!.onConnect((_) {
      print('✅ Connected to server');
      if (_disposed || !mounted) return;
      _safeSetState(() => connecting = false);
      socket!.emit('join_match', {'userId': localPlayerId});
    });

    // 2. Server placed us in the waiting queue.
    socket!.on('waiting', (data) {
      print('⏳ Waiting for opponent…');
      if (_disposed || !mounted) return;
      _safeSetState(() {
        connecting = false;
        waitingForPeer = true;
      });
    });

    // 3. Opponent found — start the game.
    socket!.on('start_game', (data) async {
      print('🎮 Game starting!');
      _timer?.cancel();
      if (_disposed || !mounted) return;

      final matchedRoom = data['roomId'] as String;
      final opponentData = data['opponent'] as Map<String, dynamic>;
      final bool youStart = data['youStart'] == true; // ✅ Read who starts

      print('🎯 YOU START: $youStart');

      final provider = Provider.of<PlayerProvider>(context, listen: false);
      final opponentPlayer = Player.fromJson(opponentData);
      provider.setOpponent(opponentPlayer);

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
            if (!_disposed && mounted) setState(() {});
          },
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          context: context,
          player1: provider.currentPlayer,
          player2: opponentPlayer,
          opponentLineColor: Colors.red,
          initialTurn: youStart, // ✅ Pass initial turn to game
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
            Text('Loading…',
                style: GoogleFonts.outfit(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}
