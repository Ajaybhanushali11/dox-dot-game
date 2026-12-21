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
import 'service/socket_service.dart';
import 'theme/app_colors.dart';
import 'widgets/arcade_background.dart';

class PlayWithMultiplayer extends StatefulWidget {
  final int entryFee;

  const PlayWithMultiplayer({
    super.key,
    this.entryFee = 100,
  });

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
  bool _cancelled = false;
  PlayerProvider? _playerProvider;
  SocketService? _socketService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeMultiplayer();
      }
    });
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

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _playerProvider?.setOpponent(null);
      });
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

      // Use the authoritative singleton socket from SocketService
      if (_socketService?.socket == null ||
          !(_socketService?.socket?.connected ?? false)) {
        _socketService?.connectAndRegister(localPlayerId);
      }
      socket = _socketService?.socket;

      if (socket == null) {
        _safeSetState(() {
          connecting = false;
          errorMessage = 'Failed to connect to game server. Please try again.';
        });
        return;
      }

      // 2. Attach matchmaking listeners
      _setupSocketListeners(localPlayerId);

      // 3. Emit join_match
      if (socket!.connected) {
        _safeSetState(() => connecting = false);
        socket!.emit('join_match', {
          'userId': localPlayerId,
          'entryFee': widget.entryFee,
        });
      } else {
        socket!.connect();
      }

      // 4. One-shot fallback timer: only retries if waiting in connecting state
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 5), () {
        if (_disposed || !mounted || gameStarted || waitingForPeer) return;
        if (socket != null && !socket!.connected) {
          print('🔄 Retrying matchmaking connection...');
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
    socket?.off('waiting');
    socket?.off('start_game');
    socket?.off('error');
    socket?.off('turn_update');
    socket?.off('move_error');

    // 1. Connection success (matchmaking only — ignore once game has started)
    socket!.onConnect((_) {
      print("✅ Matchmaking socket connected");
      if (_disposed || _cancelled || gameStarted || !mounted) return;
      _safeSetState(() => connecting = false);
      socket!.emit('join_match', {
        'userId': localPlayerId,
        'entryFee': widget.entryFee,
      });
    });

    socket!.onReconnect((_) {
      print("🔄 Matchmaking socket reconnected");
      if (_disposed || _cancelled || gameStarted || !mounted) return;
      _safeSetState(() => connecting = false);
      socket!.emit('join_match', {
        'userId': localPlayerId,
        'entryFee': widget.entryFee,
      });
    });

    socket!.onConnectError((err) {
      print("❌ Matchmaking socket connect error: $err");
    });

    socket!.onError((err) => print("❌ Socket error: $err"));
    socket!.onDisconnect((_) {
      print("🔌 Matchmaking socket disconnected");
      if (_disposed || gameStarted || !mounted) return;
      _safeSetState(() => connecting = true);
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
      if (_disposed || _cancelled || !mounted) {
        if (data is Map && data['roomId'] != null) {
          socket?.emit('leave_room', data['roomId'].toString());
        }
        return;
      }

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
      if (_disposed || _cancelled || !mounted) {
        socket?.emit('leave_room', matchedRoom);
        return;
      }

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
          entryFee: widget.entryFee,
          opponentLineColor: Colors.red,
          initialTurn: youStart,
        );
      });
    });

    // 4. Socket-level error (only replace screen before game starts).
    socket!.on('error', (error) {
      print('❌ Socket error: $error');
      if (_disposed || gameStarted || !mounted) return;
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
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(data['error'] ?? 'Invalid move')),
      );
    });

    // 7. Disconnection while waiting.
    socket!.onDisconnect((_) {
      print('🔌 Disconnected');
      if (_disposed || gameStarted || !mounted) return;
      _safeSetState(() => connecting = false);
    });
  }

  void cancelMatch() {
    _cancelled = true;
    _timer?.cancel();
    _retryTimer?.cancel();
    final localPlayerId = _playerProvider?.currentPlayer?.id;
    try {
      socket?.emit('cancel_match', {'userId': localPlayerId});
      if (roomId.isNotEmpty) {
        socket?.emit('leave_room', roomId);
      }
    } catch (_) {}
    if (mounted) Navigator.maybePop(context);
  }

  void _retryMatch() {
    _cancelled = false;
    final localPlayerId = _playerProvider?.currentPlayer?.id;
    if (localPlayerId == null) return;
    if (socket != null) {
      if (!socket!.connected) {
        socket!.connect();
      } else {
        socket!.emit('join_match', {
          'userId': localPlayerId,
          'entryFee': widget.entryFee,
        });
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _retryTimer?.cancel();
    if (!gameStarted && !_cancelled) {
      final localPlayerId = _playerProvider?.currentPlayer?.id;
      try {
        socket?.emit('cancel_match', {'userId': localPlayerId});
      } catch (_) {}
    }
    try {
      socket?.off('waiting');
      socket?.off('start_game');
      socket?.off('error');
      socket?.off('turn_update');
      socket?.off('move_error');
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
        body: ArcadeBackground(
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
                      backgroundColor: AppColors.arcadeRed,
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
        socket: socket,
        you: you,
        opponent: opp,
        entryFee: widget.entryFee,
        isFriendMode: false,
        isConnecting: connecting,
        manageNavigation: false,
        onRetry: _retryMatch,
        onCancel: cancelMatch,
        onTimeout: () {},
      );
    }

    // ── Fallback (player data not yet loaded) ──────────────────────────────
    return Scaffold(
      body: ArcadeBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 16),
              Text('Loading…',
                  style: GoogleFonts.outfit(color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
