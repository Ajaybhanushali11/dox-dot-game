import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../models/player.dart';
import '../widgets/avatar_widget.dart';
import '../widgets/arcade_background.dart';
import '../widgets/coin_toss_widget.dart';
import '../game/dot_and_box_game.dart';
import '../service/socket_service.dart';
import '../provider/friends_provider.dart';
import '../theme/app_colors.dart';
import 'shared_game_screen.dart';
import 'friends_screen.dart';

class MatchingScreen extends StatefulWidget {
  final String? roomId;
  final Player you;
  final Player? opponent;
  final int entryFee;
  final int gridSize;
  final bool isFriendMode;
  final bool isConnecting;
  final bool manageNavigation;
  final IO.Socket? socket;
  final VoidCallback? onInitAction;
  final VoidCallback? onRetry;
  final VoidCallback onCancel;
  final VoidCallback onTimeout;

  const MatchingScreen({
    super.key,
    this.roomId,
    required this.you,
    this.opponent,
    required this.entryFee,
    this.gridSize = 5,
    this.isFriendMode = false,
    this.isConnecting = false,
    this.manageNavigation = true,
    this.socket,
    this.onInitAction,
    this.onRetry,
    required this.onCancel,
    required this.onTimeout,
  });

  @override
  State<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends State<MatchingScreen>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _connectController;
  late Animation<double> _connectProgress;
  late AnimationController _entryFeeController;
  late Animation<double> _entryFeeAnimation;

  Timer? _countdownTimer;
  int _secondsLeft = 30;
  bool _isConnecting =
      false; // true once opponent matches and transition starts
  bool _timedOut = false;
  bool _cancelled = false;
  Player? _liveOpponent;
  bool _gameStarted = false;
  bool _showCoinToss = false;
  String _tossStartingPlayerId = '';
  String _tossId = '';
  String _matchedRoom = '';
  int _matchedGridSize = 5;
  bool _matchedYouStart = true;

  @override
  void initState() {
    super.initState();
    _liveOpponent = widget.opponent;

    // 1. Rotation animation for the ticker circle
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // 2. Connection completion animation (solid circle drawn when opponent matches)
    _connectController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _connectProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _connectController, curve: Curves.easeInOutSine),
    );
    _entryFeeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _entryFeeAnimation = CurvedAnimation(
      parent: _entryFeeController,
      curve: Curves.easeInOutCubic,
    );
    _entryFeeController.repeat(reverse: true);

    // 3. Countdown timer starting at 30s
    _startTimer();

    // If opponent is already present at start, trigger transition
    if (_liveOpponent != null) {
      _handleOpponentMatched();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _setupSocketListener();
        widget.onInitAction?.call();
        Provider.of<FriendsProvider>(context, listen: false).silentRefresh();
      }
    });
  }

  SocketService? _socketService;
  dynamic Function(dynamic)? _onStartGameHandler;
  dynamic Function(dynamic)? _onInviteDeclinedHandler;
  dynamic Function(dynamic)? _onInviteCancelledHandler;
  dynamic Function(dynamic)? _onErrorHandler;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _socketService = Provider.of<SocketService>(context, listen: false);
  }

  void _setupSocketListener() {
    if (!widget.manageNavigation) return;

    if (_socketService != null) {
      _socketService!.onStartGameReceived = (data) {
        if (!mounted) return;
        _handleStartGame(data);
      };
    }

    final activeSocket = widget.socket ?? _socketService?.socket;
    if (activeSocket != null) {
      _onStartGameHandler = (data) {
        _handleStartGame(data);
      };
      _onInviteDeclinedHandler = (data) {
        if (!mounted || _cancelled) return;
        if (data is Map &&
            data['roomCode'] != null &&
            widget.roomId != null &&
            data['roomCode'].toString() != widget.roomId) {
          return;
        }
        final reason = (data is Map && data['reason'] != null)
            ? data['reason'].toString()
            : "Can't play this time.";
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(reason), backgroundColor: Colors.redAccent),
        );
        _cancelAndExit();
      };
      _onInviteCancelledHandler = (data) {
        if (!mounted || _cancelled) return;
        if (data is Map &&
            data['roomCode'] != null &&
            widget.roomId != null &&
            data['roomCode'].toString() != widget.roomId) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Game invite was cancelled.'),
            backgroundColor: Colors.orange,
          ),
        );
        _cancelAndExit();
      };
      _onErrorHandler = (msg) {
        if (!mounted || _cancelled) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(msg.toString()), backgroundColor: Colors.redAccent),
        );
        _cancelAndExit();
      };

      activeSocket.on('start_game', _onStartGameHandler!);
      activeSocket.on('game_invite_declined', _onInviteDeclinedHandler!);
      activeSocket.on('game_invite_cancelled', _onInviteCancelledHandler!);
      activeSocket.on('error', _onErrorHandler!);
    }
  }

  void _cancelAndExit() {
    if (_cancelled) return;
    _cancelled = true;
    _countdownTimer?.cancel();
    final activeSocket = widget.socket ?? _socketService?.socket;
    try {
      activeSocket?.emit('cancel_match', {'userId': widget.you.id});
      if (widget.roomId != null && widget.roomId!.isNotEmpty) {
        activeSocket?.emit('leave_room', widget.roomId);
      }
    } catch (_) {}
    widget.onCancel();
  }

  void _retrySearch() {
    setState(() {
      _timedOut = false;
      _secondsLeft = 30;
    });
    _startTimer();
    final activeSocket = widget.socket ?? _socketService?.socket;
    if (activeSocket != null && !activeSocket.connected) {
      activeSocket.connect();
    }
    if (widget.onRetry != null) {
      widget.onRetry!();
    } else {
      widget.onInitAction?.call();
    }
  }

  void _handleStartGame(dynamic data) async {
    if (!widget.manageNavigation) return;
    if (_cancelled || _timedOut) {
      final activeSocket = widget.socket ?? _socketService?.socket;
      if (data is Map && data['roomId'] != null) {
        activeSocket?.emit('leave_room', data['roomId'].toString());
      }
      return;
    }
    if (_gameStarted) return;
    _gameStarted = true;
    print('🎮 start_game executing in MatchingScreen: $data');
    if (!mounted) return;

    Map<String, dynamic>? oppMap;
    String matchedRoom = widget.roomId ?? '';
    bool youStart = true;
    int gridSize = widget.gridSize;

    if (data is Map) {
      if (data['opponent'] is Map) {
        oppMap = Map<String, dynamic>.from(data['opponent']);
      }
      if (data['roomId'] != null) {
        matchedRoom = data['roomId'].toString();
      }
      if (data['youStart'] != null) {
        youStart = data['youStart'] == true;
      }
      if (data['gridSize'] != null) {
        gridSize = (data['gridSize'] as num).toInt();
      }
    }

    final oppPlayer = oppMap != null
        ? Player.fromJson(oppMap)
        : Player(
            id: 'friend_opponent',
            username: 'Friend',
            profileImage: '',
            coins: 5000,
            diamonds: 25,
            wins: 0,
            losses: 0,
            averageScore: 0,
            level: 1,
            xp: 0,
            totalScore: 0,
            gamesPlayed: 0,
            usernameSet: true,
          );

    final toss = data is Map ? data['toss'] : null;
    final tossStartingPlayerId =
        toss is Map ? toss['startingPlayerId']?.toString() ?? '' : '';
    final tossId = toss is Map ? toss['tossId']?.toString() ?? '' : '';

    setState(() {
      _liveOpponent = oppPlayer;
      _isConnecting = true;
      _showCoinToss = true;
      _tossStartingPlayerId = tossStartingPlayerId;
      _tossId = tossId;
      _matchedRoom = matchedRoom;
      _matchedGridSize = gridSize;
      _matchedYouStart = youStart;
    });

    _countdownTimer?.cancel();
    _connectController.forward();
  }

  void _navigateToTossResultGame() {
    if (!mounted || _cancelled) return;
    final oppPlayer = _liveOpponent;
    if (oppPlayer == null) return;

    final socketService = Provider.of<SocketService>(context, listen: false);
    final activeSocket = widget.socket ?? socketService.socket;

    if (activeSocket == null) {
      print('❌ Socket not available for starting game');
      return;
    }
    if (_tossId.isNotEmpty) {
      activeSocket.emit('coin_toss_complete', {
        'roomId': _matchedRoom,
        'tossId': _tossId,
      });
    }

    final game = DotsAndBoxesGame(
      socket: activeSocket,
      roomId: _matchedRoom,
      onUpdateUI: () {},
      isMultiplayerMode: true,
      isComputerMode: false,
      isPassAndPlayMode: false,
      context: context,
      player1: widget.you,
      player2: oppPlayer,
      entryFee: widget.entryFee,
      gridSize: _matchedGridSize,
      initialTurn: _matchedYouStart,
    );

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, __, ___) => SharedGameScreen(
          game: game,
          showFloatingMenu: true,
          isGradientBackground: false,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        if (_isConnecting || _cancelled) {
          timer.cancel();
          return;
        }
        if (_secondsLeft > 0) {
          setState(() {
            _secondsLeft--;
          });
        } else {
         
          _countdownTimer?.cancel();
          final activeSocket = widget.socket ?? _socketService?.socket;
          try {
            activeSocket?.emit('cancel_match', {'userId': widget.you.id});
          } catch (_) {}
          setState(() {
            _timedOut = true;
          });
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant MatchingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.opponent != null && oldWidget.opponent == null) {
      setState(() {
        _liveOpponent = widget.opponent;
      });
      _handleOpponentMatched();
    }
  }

  void _handleOpponentMatched() {
    setState(() {
      _isConnecting = true;
    });
    _countdownTimer?.cancel();
    _connectController.forward();
    _entryFeeController.stop();
    _entryFeeController.forward(from: 0);
  }

  @override
  void dispose() {
    if (!_gameStarted && !_cancelled) {
      final activeSocket = widget.socket ?? _socketService?.socket;
      try {
        activeSocket?.emit('cancel_match', {'userId': widget.you.id});
        if (widget.roomId != null && widget.roomId!.isNotEmpty) {
          activeSocket?.emit('leave_room', widget.roomId);
        }
      } catch (_) {}
    }
    if (widget.manageNavigation) {
      final activeSocket = widget.socket ?? _socketService?.socket;
      if (_onStartGameHandler != null) {
        activeSocket?.off('start_game', _onStartGameHandler);
      }
      if (_onInviteDeclinedHandler != null) {
        activeSocket?.off('game_invite_declined', _onInviteDeclinedHandler);
      }
      if (_onInviteCancelledHandler != null) {
        activeSocket?.off('game_invite_cancelled', _onInviteCancelledHandler);
      }
      if (_onErrorHandler != null) {
        activeSocket?.off('error', _onErrorHandler);
      }
      if (_socketService != null) {
        _socketService!.onStartGameReceived = null;
      }
    }
    _rotationController.dispose();
    _connectController.dispose();
    _entryFeeController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatTimer(int seconds) {
    final minutesStr = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsStr = (seconds % 60).toString().padLeft(2, '0');
    return "$minutesStr:$secondsStr";
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final double loaderSize = (width * 0.76).clamp(260.0, 330.0);
    final bool isSocketConnected =
        (widget.socket ?? _socketService?.socket)?.connected ?? false;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelAndExit();
      },
      child: Scaffold(
        body: ArcadeBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Back button & Title Header
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Material(
                                    color: Colors.transparent,
                                    shape: const CircleBorder(
                                      side: BorderSide(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.arrow_back_ios_new,
                                        color: Colors.white,
                                        size: 17,
                                      ),
                                      onPressed: _cancelAndExit,
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Back',
                                      splashColor:
                                          Colors.white.withValues(alpha: 0.20),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        widget.isFriendMode
                                            ? "PLAY WITH FRIENDS"
                                            : "ONLINE MULTIPLAYER",
                                        maxLines: 1,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: 0.8,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x66000000),
                                              blurRadius: 6,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 40),
                              ],
                            ),
                          ),

                          const SizedBox(height: 6),

                          // App Logo & Match Status
                          ZoomIn(
                            duration: const Duration(milliseconds: 600),
                            child: Column(
                              children: [
                                const DotsBoxesLogo(size: 56),
                                const SizedBox(height: 8),
                                Text(
                                  _isConnecting
                                      ? "MATCH FOUND!"
                                      : _timedOut
                                          ? "CONNECTION TIMED OUT"
                                          : "FINDING OPPONENT",
                                  style: GoogleFonts.outfit(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: _timedOut
                                        ? AppColors.arcadeRed
                                        : Colors.amber,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Timer section
                          Text(
                            _formatTimer(_secondsLeft),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.robotoMono(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: Colors.amber.shade400,
                            ),
                          ),
                          Text(
                            !isSocketConnected && !_isConnecting
                                ? "Check your internet connection..."
                                : "Expected time 00:30",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 12.5,
                              color: !isSocketConnected && !_isConnecting
                                  ? Colors.orangeAccent
                                  : Colors.white54,
                            ),
                          ),

                          const SizedBox(height: 12),

                          // 3. Central Circular VS visual or Timeout Retry Card
                          _timedOut
                              ? _buildTimeoutRetryCard(width)
                              : _showCoinToss
                                  ? CoinTossWidget(
                                      player1: widget.you,
                                      player2:
                                          _liveOpponent ?? widget.opponent!,
                                      startingPlayerId: _tossStartingPlayerId,
                                      onComplete: _navigateToTossResultGame,
                                    )
                                  : widget.isFriendMode &&
                                          _liveOpponent == null &&
                                          widget.roomId != null
                                      ? _buildFriendRoomPanel(width)
                                      : Center(
                                          child: SizedBox(
                                            width: loaderSize,
                                            height: loaderSize,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                // A: Background ring (glow)
                                                Container(
                                                  width: loaderSize * 0.82,
                                                  height: loaderSize * 0.82,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.blueAccent
                                                            .withValues(
                                                                alpha: 0.15),
                                                        blurRadius: 40,
                                                        spreadRadius: 5,
                                                      ),
                                                    ],
                                                  ),
                                                ),

                                                // B: Rotating Dash Ticker ring (hidden once connected)
                                                if (!_isConnecting)
                                                  RotationTransition(
                                                    turns: _rotationController,
                                                    child: CustomPaint(
                                                      size: Size(
                                                          loaderSize * 0.90,
                                                          loaderSize * 0.90),
                                                      painter:
                                                          MatchingCircularTickerPainter(
                                                        color: Colors.amber
                                                            .withValues(
                                                                alpha: 0.85),
                                                      ),
                                                    ),
                                                  ),

                                                // C: Connect Indicator (hidden once connected)
                                                if (!_isConnecting)
                                                  AnimatedBuilder(
                                                    animation: _connectProgress,
                                                    builder: (context, child) {
                                                      return CustomPaint(
                                                        size: Size(
                                                            loaderSize * 0.92,
                                                            loaderSize * 0.92),
                                                        painter:
                                                            SolidConnectionRingPainter(
                                                          progress:
                                                              _connectProgress
                                                                  .value,
                                                          color:
                                                              Colors.tealAccent,
                                                        ),
                                                      );
                                                    },
                                                  ),

                                                // D: Inner components (Left player, Center VS, Right Player/Empty)
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceEvenly,
                                                  children: [
                                                    // Left Avatar (You)
                                                    Expanded(
                                                      child: _buildPlayerSlot(
                                                        name: widget.you.username,
                                                        profileImage: widget
                                                            .you.profileImage,
                                                        isYou: true,
                                                      ),
                                                    ),

                                                    // Center indicator:
                                                    // VS before match, treasure
                                                    // chest after opponent connects.
                                                    _isConnecting
                                                        ? SizedBox(
                                                            width: math.min(
                                                              130.0,
                                                              size.width * 0.32,
                                                            ),
                                                            height: 100,
                                                            child:
                                                                _buildMatchCoinChest(),
                                                          )
                                                        : const SizedBox(
                                                            width: 50,
                                                            height: 50,
                                                            child: Center(
                                                              child: Text(
                                                                "VS",
                                                                style: TextStyle(
                                                                  color: Colors.white,
                                                                  fontSize: 24,
                                                                  fontWeight: FontWeight.w900,
                                                                  fontStyle: FontStyle.italic,
                                                                  shadows: [
                                                                    Shadow(
                                                                      color: Colors.black45,
                                                                      blurRadius: 4,
                                                                      offset: Offset(1, 2),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ),

                                                    // Right Avatar (Opponent or Empty)
                                                    Expanded(
                                                      child: _buildPlayerSlot(
                                                        name: _liveOpponent
                                                                ?.username ??
                                                            "Empty",
                                                        profileImage:
                                                            _liveOpponent
                                                                ?.profileImage,
                                                        isYou: false,
                                                        isEmpty:
                                                            _liveOpponent == null,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                          const Spacer(),

                          // Entry Fee info box
                          Center(
                            child: AnimatedBuilder(
                              animation: _entryFeeAnimation,
                              builder: (context, _) {
                                final progress = _entryFeeAnimation.value;
                                final coinOffset =
                                    Curves.easeInOutCubic.transform(progress);
                                return SizedBox(
                                  height: 68,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.none,
                                    children: [
                                      Transform.translate(
                                        offset: Offset(
                                            -72 * (1 - coinOffset), -2),
                                        child: const _GoldCoin(size: 24),
                                      ),
                                      Transform.translate(
                                        offset: Offset(
                                            72 * (1 - coinOffset), -2),
                                        child: const _GoldCoin(size: 24),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: AppColors.arcadeCard,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: AppColors.arcadeCardBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const _GoldCoin(size: 22),
                                            const SizedBox(width: 8),
                                            Text(
                                              "ENTRY: ${widget.entryFee} COINS",
                                              style: GoogleFonts.outfit(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.arcadeText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMatchCoinChest() {
    return AnimatedBuilder(
      animation: _entryFeeAnimation,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_entryFeeAnimation.value);
        final hasCoins = widget.entryFee > 0;
        const coinsPerSide = 30; // 60 gold coins total (30 from each player)
        return SizedBox(
          width: 150,
          height: 110,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/match_treasure_chest.png',
                  fit: BoxFit.contain,
                ),
              ),
              if (hasCoins && t >= 0.0)
                ...List.generate(coinsPerSide, (i) {
                  final start = i * (0.82 / (coinsPerSide - 1));
                  final local = ((t - start) / 0.18).clamp(0.0, 1.0);
                  final progress = Curves.linear.transform(local);
                  if (local <= 0 || local >= 1) return const SizedBox.shrink();
                  final opacity = progress > 0.85
                      ? ((1 - progress) / 0.15).clamp(0.0, 1.0)
                      : 1.0;
                  return Positioned(
                    left: -40 + 100 * progress,
                    top: 52.0,
                    child: Opacity(
                      opacity: opacity,
                      child: const _GoldCoin(size: 14),
                    ),
                  );
                }),
              if (hasCoins && t >= 0.0)
                ...List.generate(coinsPerSide, (i) {
                  final start = i * (0.82 / (coinsPerSide - 1));
                  final local = ((t - start) / 0.18).clamp(0.0, 1.0);
                  final progress = Curves.linear.transform(local);
                  if (local <= 0 || local >= 1) return const SizedBox.shrink();
                  final opacity = progress > 0.85
                      ? ((1 - progress) / 0.15).clamp(0.0, 1.0)
                      : 1.0;
                  return Positioned(
                    right: -40 + 100 * progress,
                    top: 52.0,
                    child: Opacity(
                      opacity: opacity,
                      child: const _GoldCoin(size: 14),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimeoutRetryCard(double width) {
    return Container(
      width: width * 0.86,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: AppColors.arcadeRed,
            size: 46,
          ),
          const SizedBox(height: 10),
          Text(
            'No Opponent Found',
            style: GoogleFonts.outfit(
              color: AppColors.arcadeText,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Please check your internet connection or try searching again.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: AppColors.arcadeTextMuted,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _cancelAndExit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.arcadeRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'CANCEL',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _retrySearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.arcadeGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'RETRY',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerSlot({
    required String name,
    String? profileImage,
    required bool isYou,
    bool isEmpty = false,
  }) {
    final displayName = name.length > 8 ? "${name.substring(0, 6)}..." : name;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow circle
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isEmpty
                      ? Colors.white10
                      : (isYou ? Colors.blueAccent : Colors.amberAccent),
                  width: 3,
                ),
                boxShadow: [
                  if (!isEmpty)
                    BoxShadow(
                      color: (isYou ? Colors.blueAccent : Colors.amberAccent)
                          .withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                ],
              ),
            ),
            // Avatar profile photo or placeholder
            if (isEmpty)
              const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.black38,
                child: Text(
                  "?",
                  style: TextStyle(
                    color: Colors.white24,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              AvatarWidget(
                username: name,
                profileImage: profileImage,
                radius: 34,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          isEmpty ? "Empty" : displayName,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isEmpty ? Colors.white24 : Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildFriendRoomPanel(double width) {
    final roomCode = widget.roomId!;
    return Container(
      width: width * 0.86,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PLAY WITH FRIENDS',
            style: GoogleFonts.outfit(
              color: AppColors.arcadeText,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              color: AppColors.arcadeCardSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.arcadeCardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ROOM CODE',
                        style: GoogleFonts.outfit(
                          color: AppColors.arcadeTextMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        roomCode,
                        style: GoogleFonts.robotoMono(
                          color: AppColors.arcadeText,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy room code',
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: roomCode));
                    if (!mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Room code copied')),
                    );
                  },
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: AppColors.arcadeBlueMid,
                  ),
                ),
                IconButton(
                  tooltip: 'Share room',
                  onPressed: () {
                    Share.share(
                      'Mere saath Dots & Boxes khelo! Room code: $roomCode\n'
                      'https://play.google.com/store/apps/details?id=com.example.box_dot_game',
                    );
                  },
                  icon: const Icon(
                    Icons.share_rounded,
                    color: AppColors.arcadeGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _friendSlot(
                  name: widget.you.username,
                  profileImage: widget.you.profileImage,
                  isHost: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _friendSlot(
                  name: _liveOpponent?.username ?? 'Waiting...',
                  profileImage: _liveOpponent?.profileImage,
                  isHost: false,
                   onTap: _liveOpponent == null ? _openFriendsList : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer<FriendsProvider>(
            builder: (context, friendsProvider, _) {
              final incomingRequests = friendsProvider.requests;
              if (incomingRequests.isEmpty) return const SizedBox.shrink();

              final request = incomingRequests.first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'FRIEND REQUEST',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: AppColors.arcadeTextMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.arcadeCardSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.arcadeCardBorder),
                    ),
                    child: Row(
                      children: [
                        AvatarWidget(
                          username: request.username,
                          profileImage: request.profileImage,
                          radius: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            request.username,
                            style: GoogleFonts.outfit(
                              color: AppColors.arcadeText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Accept',
                          onPressed: () async {
                            final accepted =
                                await friendsProvider.acceptRequest(request.id);
                            if (accepted && mounted) {
                              setState(() => _liveOpponent = request);
                            }
                          },
                          icon: const Icon(Icons.check_circle_rounded,
                              color: AppColors.arcadeGreen),
                        ),
                        IconButton(
                          tooltip: 'Decline',
                          onPressed: () =>
                              friendsProvider.declineRequest(request.id),
                          icon: const Icon(Icons.cancel_rounded,
                              color: AppColors.arcadeRed),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _openFriendsList,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.arcadeCardBorder,
                foregroundColor: AppColors.arcadeText,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'OPEN BUDDIES & REQUESTS',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openFriendsList() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
          backgroundColor: const Color(0xFF102A43),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFFFD54F), width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: MediaQuery.of(dialogContext).size.height * 0.72,
              child: Column(
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(12, 8, 8, 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Buddies',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const Divider(
                    height: 1,
                    color: Colors.white24,
                  ),
                  Expanded(
                    child: FriendsScreen(
                      showHeader: false,
                      showBackButton: false,
                      inviteMode: true,
                      roomCode: widget.roomId,
                      entryFee: widget.entryFee,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _friendSlot({
    required String name,
    String? profileImage,
    required bool isHost,
    VoidCallback? onTap,
  }) {
    final slot = Container(
      height: 118,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isHost
            ? AppColors.arcadeBlueMid.withValues(alpha: 0.10)
            : AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHost ? AppColors.arcadeBlueMid : AppColors.arcadeCardBorder,
          width: isHost ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isHost)
            AvatarWidget(
              username: name,
              profileImage: profileImage,
              radius: 28,
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.arcadeCardBorder,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_add_alt_1_rounded,
                color: AppColors.arcadeTextMuted,
                size: 28,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              color: AppColors.arcadeText,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
    return onTap == null
        ? slot
        : GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: slot);
  }
}

// Custom Painter to draw matching circular ticker ticks
class MatchingCircularTickerPainter extends CustomPainter {
  final Color color;
  MatchingCircularTickerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);
    const int tickCount = 60;

    for (int i = 0; i < tickCount; i++) {
      // Calculate opacity to make a sweep/fade effect
      final double progress = i / tickCount;
      paint.color = color.withValues(alpha: 0.1 + (progress * 0.9));

      final double angle = (i * 2 * math.pi) / tickCount;

      // Define lines of tick
      final double innerRadius = radius - 8;
      final double outerRadius = radius;

      final Offset p1 = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      final Offset p2 = Offset(
        center.dx + outerRadius * math.cos(angle),
        center.dy + outerRadius * math.sin(angle),
      );

      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Custom Painter to draw a solid green/teal ring on connection
class SolidConnectionRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  SolidConnectionRingPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0.0) return;

    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);

    // Draw the completed arc based on connection progress
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 4),
      -math.pi / 2, // Start from the top
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant SolidConnectionRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

// Custom Painter representing a mini Dots & Boxes grid
class MiniDotsGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = Colors.amber
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.8)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final double w = size.width;
    final double h = size.height;

    // 2x2 grid coordinates
    final p1 = Offset(w * 0.25, h * 0.25);
    final p2 = Offset(w * 0.75, h * 0.25);
    final p3 = Offset(w * 0.25, h * 0.75);
    final p4 = Offset(w * 0.75, h * 0.75);

    // Draw some lines connecting the dots (leaving one side open to represent active gameplay)
    canvas.drawLine(p1, p2, linePaint);
    canvas.drawLine(p1, p3, linePaint);
    canvas.drawLine(p3, p4, linePaint);

    // Draw the 4 dots
    canvas.drawCircle(p1, 5, dotPaint);
    canvas.drawCircle(p2, 5, dotPaint);
    canvas.drawCircle(p3, 5, dotPaint);
    canvas.drawCircle(p4, 5, dotPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class _GoldCoin extends StatelessWidget {
  const _GoldCoin({this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 0.9,
          colors: [
            Color(0xFFFFF59D),
            Color(0xFFFFD54F),
            Color(0xFFFFA000),
            Color(0xFFE65100),
          ],
          stops: [0.0, 0.35, 0.78, 1.0],
        ),
        border: Border.all(
          color: const Color(0xFFFFE082),
          width: size * 0.10,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 3,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.56,
          height: size * 0.56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFFF8E1).withValues(alpha: 0.8),
              width: size * 0.06,
            ),
          ),
        ),
      ),
    );
  }
}
