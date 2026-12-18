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
import '../game/dot_and_box_game.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';
import 'shared_game_screen.dart';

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
  late AnimationController _feeMergeController;
  late Animation<double> _feeMergeAnimation;
  
  Timer? _countdownTimer;
  int _secondsLeft = 30;
  bool _isConnecting = false; // true once opponent matches and transition starts
  Player? _liveOpponent;
  bool _gameStarted = false;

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

    // 3. Entry fee merge animation
    _feeMergeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _feeMergeAnimation = CurvedAnimation(
      parent: _feeMergeController,
      curve: Curves.easeInOutBack,
    );

    // 4. Countdown timer starting at 30s
    _startTimer();

    // If opponent is already present at start, trigger transition
    if (_liveOpponent != null) {
      _handleOpponentMatched();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _setupSocketListener();
        widget.onInitAction?.call();
      }
    });
  }

  SocketService? _socketService;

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
      activeSocket.on('start_game', (data) {
        _handleStartGame(data);
      });

      activeSocket.on('game_invite_declined', (data) {
        if (!mounted) return;
        final reason = (data is Map && data['reason'] != null)
            ? data['reason'].toString()
            : 'Invite was declined.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(reason), backgroundColor: Colors.redAccent),
        );
        widget.onCancel();
      });

      activeSocket.on('error', (msg) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg.toString()), backgroundColor: Colors.redAccent),
        );
        widget.onCancel();
      });
    }
  }

  void _handleStartGame(dynamic data) async {
    if (!widget.manageNavigation) return;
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

    setState(() {
      _liveOpponent = oppPlayer;
      _isConnecting = true;
    });

    _countdownTimer?.cancel();
    _connectController.forward();
    _feeMergeController.forward();

    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;

    final socketService = Provider.of<SocketService>(context, listen: false);
    final activeSocket = widget.socket ?? socketService.socket;

    if (activeSocket == null) {
      print('❌ Socket not available for starting game');
      return;
    }

    final game = DotsAndBoxesGame(
      socket: activeSocket,
      roomId: matchedRoom,
      onUpdateUI: () {},
      isMultiplayerMode: true,
      isComputerMode: false,
      isPassAndPlayMode: false,
      context: context,
      player1: widget.you,
      player2: oppPlayer,
      entryFee: widget.entryFee,
      gridSize: gridSize,
      initialTurn: youStart,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SharedGameScreen(
          game: game,
          showFloatingMenu: true,
          isGradientBackground: false,
        ),
      ),
    );
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        if (_isConnecting) {
          timer.cancel();
          return;
        }
        if (_secondsLeft > 0) {
          setState(() {
            _secondsLeft--;
          });
        } else {
          _countdownTimer?.cancel();
          widget.onTimeout();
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
    _feeMergeController.forward();
  }

  @override
  void dispose() {
    if (widget.manageNavigation) {
      final activeSocket = widget.socket ?? _socketService?.socket;
      activeSocket?.off('start_game');
      activeSocket?.off('game_invite_declined');
      activeSocket?.off('error');
      if (_socketService != null) {
        _socketService!.onStartGameReceived = null;
      }
    }
    _rotationController.dispose();
    _connectController.dispose();
    _feeMergeController.dispose();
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
    
    return Scaffold(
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
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(left: 4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.arcadeRed,
                                  border: Border.all(
                                      color: Colors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.arcadeRed.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
                                  onPressed: widget.onCancel,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                              Text(
                                widget.isFriendMode ? "Play with Friend" : "Quick Free (1v1)",
                                style: GoogleFonts.outfit(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 48), // Spacer to center title
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Custom Dots and Boxes representation
                        ZoomIn(
                          duration: const Duration(milliseconds: 600),
                          child: Column(
                            children: [
                              CustomPaint(
                                size: const Size(60, 60),
                                painter: MiniDotsGridPainter(),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _isConnecting
                                    ? "MATCH FOUND!"
                                    : "FINDING OPPONENT",
                                style: GoogleFonts.outfit(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.amber,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 16),

                        // Timer section
                        Text(
                          _formatTimer(_secondsLeft),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.robotoMono(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: Colors.amber.shade400,
                          ),
                        ),
                        Text(
                          "Expected time 00:30",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: Colors.white38,
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Dynamic Entry Fee Merge Animation
                        _buildEntryFeeMergeAnimation(),

                        const SizedBox(height: 14),

                        // 3. Central Circular VS visual
                        _isConnecting
                            ? _buildMatchFoundCard(width)
                            : widget.isFriendMode &&
                                    _liveOpponent == null &&
                                    widget.roomId != null
                                ? _buildFriendRoomPanel(width)
                                : Center(
                          child: SizedBox(
                            width: width * 0.76,
                            height: width * 0.76,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // A: Background ring (glow)
                                Container(
                                  width: width * 0.62,
                                  height: width * 0.62,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.blueAccent.withValues(alpha: 0.15),
                                        blurRadius: 40,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                ),

                                // B: Rotating Dash Ticker ring
                                RotationTransition(
                                  turns: _rotationController,
                                  child: CustomPaint(
                                    size: Size(width * 0.68, width * 0.68),
                                    painter: MatchingCircularTickerPainter(
                                      color: Colors.amber.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),

                                // C: Connect Indicator (Solid drawing on match success)
                                AnimatedBuilder(
                                  animation: _connectProgress,
                                  builder: (context, child) {
                                    return CustomPaint(
                                      size: Size(width * 0.69, width * 0.69),
                                      painter: SolidConnectionRingPainter(
                                        progress: _connectProgress.value,
                                        color: Colors.tealAccent,
                                      ),
                                    );
                                  },
                                ),

                                // D: Inner components (Left player, Center VS, Right Player/Empty)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    // Left Avatar (You)
                                    _buildPlayerSlot(
                                      name: widget.you.username,
                                      profileImage: widget.you.profileImage,
                                      isYou: true,
                                    ),

                                    // Center VS Indicator
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const LinearGradient(
                                          colors: [Colors.blueAccent, Color(0xFF0D47A1)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.blueAccent.withValues(alpha: 0.4),
                                            blurRadius: 10,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Text(
                                          "VS",
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Right Avatar (Opponent or Empty)
                                    _buildPlayerSlot(
                                      name: _liveOpponent?.username ?? "Empty",
                                      profileImage: _liveOpponent?.profileImage,
                                      isYou: false,
                                      isEmpty: _liveOpponent == null,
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
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.arcadeCard,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.arcadeCardBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on,
                                  color: Colors.amber,
                                  size: 22,
                                ),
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

  Widget _buildMatchFoundCard(double width) {
    final opponent = _liveOpponent;
    final pot = widget.entryFee * 2;
    final prize = (pot * 0.95).floor();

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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.arcadeRed,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Text(
              'MATCH FOUND!',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildCardPlayer(widget.you.username, widget.you.profileImage),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.goldStart,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  'VS',
                  style: GoogleFonts.outfit(
                    color: AppColors.arcadeText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _buildCardPlayer(
                opponent?.username ?? 'Opponent',
                opponent?.profileImage,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _matchValue(
                  'ENTRY',
                  '${widget.entryFee}',
                  AppColors.arcadeTextMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _matchValue(
                  'PRIZE',
                  '$prize',
                  AppColors.arcadeGreen,
                ),
              ),
            ],
          ),
        ],
      ),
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
                    await Clipboard.setData(
                        ClipboardData(text: roomCode));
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
                  name: 'Waiting...',
                  isHost: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: null,
              style: ElevatedButton.styleFrom(
                disabledBackgroundColor: AppColors.arcadeCardBorder,
                disabledForegroundColor: AppColors.arcadeTextMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'WAITING FOR FRIEND...',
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

  Widget _friendSlot({
    required String name,
    String? profileImage,
    required bool isHost,
  }) {
    return Container(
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
  }

  Widget _buildCardPlayer(String name, String? profileImage) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AvatarWidget(
          username: name,
          profileImage: profileImage,
          radius: 30,
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: 84,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: AppColors.arcadeText,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _matchValue(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: AppColors.arcadeTextMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                color: AppColors.goldStart,
                size: 17,
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: valueColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEntryFeeMergeAnimation() {
    if (_liveOpponent == null && !_isConnecting) {
      return const SizedBox(height: 44);
    }

    final int potAmount = widget.entryFee * 2;

    return AnimatedBuilder(
      animation: _feeMergeAnimation,
      builder: (context, _) {
        final double t = _feeMergeAnimation.value;
        if (t < 0.65) {
          final double slideIn = (t / 0.65).clamp(0.0, 1.0);
          return SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Left player entry fee moving towards center
                Transform.translate(
                  offset: Offset(50 * (1 - slideIn), 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF4FC3F7), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1565C0).withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text("🪙", style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          "${widget.entryFee}",
                          style: GoogleFonts.robotoMono(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                // Right player entry fee moving towards center
                Transform.translate(
                  offset: Offset(-50 * (1 - slideIn), 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1565C0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFFFFD54F), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD54F).withValues(alpha: 0.4),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text("🪙", style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          "${widget.entryFee}",
                          style: GoogleFonts.robotoMono(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          // Merged Pot Banner with Golden Pulse
          final double pulse = ((t - 0.65) / 0.35).clamp(0.0, 1.0);
          return SizedBox(
            height: 44,
            child: Center(
              child: Transform.scale(
                scale: 0.85 + (0.15 * pulse),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD54F).withValues(alpha: 0.6),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("🏆", style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        "TOTAL POT: $potAmount COINS",
                        style: GoogleFonts.outfit(
                          color: const Color(0xFF0D1B4B),
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
      },
    );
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

