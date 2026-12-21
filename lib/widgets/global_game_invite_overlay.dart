import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/player.dart';
import '../provider/player_provider.dart';
import '../screens/matching_screen.dart';
import '../service/socket_service.dart';
import 'avatar_widget.dart';

class GlobalGameInviteOverlay extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const GlobalGameInviteOverlay({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  @override
  State<GlobalGameInviteOverlay> createState() =>
      _GlobalGameInviteOverlayState();
}

class _GlobalGameInviteOverlayState extends State<GlobalGameInviteOverlay>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _currentInvite;
  String? _statusNotice;
  Timer? _countdownTimer;
  Timer? _statusTimer;
  int _secondsRemaining = 10;
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  SocketService? _socketService;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    ));
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final socketService = Provider.of<SocketService>(context);
    if (_socketService != socketService) {
      _socketService = socketService;
      _setupListeners();
    }
  }

  void _setupListeners() {
    if (_socketService == null) return;

    _socketService!.onGameInviteReceived = (inviteData) {
      if (!mounted) return;
      _showInvite(inviteData);
    };

    _socketService!.onGameInviteDeclined = (reason) {
      if (!mounted) return;
      _showStatusNotice(reason);
    };

    _socketService!.onGameInviteCancelled = () {
      if (!mounted) return;
      _dismissInvite();
    };
  }

  void _showInvite(Map<String, dynamic> inviteData) {
    _countdownTimer?.cancel();
    setState(() {
      _currentInvite = inviteData;
      _secondsRemaining = 10;
    });

    _animController.forward(from: 0.0);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_secondsRemaining > 1) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        if (_currentInvite != null) {
          _declineInvite(_currentInvite!, isTimeout: true);
        }
      }
    });
  }

  void _showStatusNotice(String reason) {
    _statusTimer?.cancel();
    setState(() {
      _statusNotice = reason.toLowerCase().contains('timed')
          ? 'Invite timed out'
          : 'Can’t play right now';
    });
    _animController.forward(from: 0);
    _statusTimer =
        Timer(const Duration(seconds: 5), () => _dismissStatusNotice());
  }

  void _dismissStatusNotice() {
    _statusTimer?.cancel();
    _animController.reverse().then((_) {
      if (mounted) setState(() => _statusNotice = null);
    });
  }

  void _dismissInvite() {
    _countdownTimer?.cancel();
    _animController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _currentInvite = null;
        });
      }
    });
  }

  void _acceptInvite(Map<String, dynamic> invite) {
    final navContext = widget.navigatorKey.currentContext;
    if (navContext == null) return;

    final playerProvider =
        Provider.of<PlayerProvider>(navContext, listen: false);
    final socketService =
        Provider.of<SocketService>(navContext, listen: false);
    final you = playerProvider.currentPlayer;
    if (you == null) return;

    final roomCode = invite['roomCode']?.toString() ?? '';
    final fromUserId = invite['fromUserId']?.toString() ?? '';
    final fromUsername = invite['fromUsername']?.toString() ?? 'Buddy';
    final fromAvatar = invite['fromAvatar']?.toString() ?? '';
    final entryFee = (invite['entryFee'] is int) ? invite['entryFee'] : 100;

    _dismissInvite();

    final opponent = Player(
      id: fromUserId,
      username: fromUsername,
      profileImage: fromAvatar,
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

    widget.navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => MatchingScreen(
          roomId: roomCode,
          you: you,
          opponent: opponent,
          entryFee: entryFee,
          isFriendMode: true,
          socket: socketService.socket,
          onInitAction: () {
            socketService.acceptGameInvite(
              roomCode: roomCode,
              userId: you.id,
              fromUserId: fromUserId,
            );
          },
          onCancel: () {
            socketService.socket?.emit('leave_room', roomCode);
            widget.navigatorKey.currentState?.pop();
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', roomCode);
            widget.navigatorKey.currentState?.pop();
          },
        ),
      ),
    );
  }

  void _declineInvite(Map<String, dynamic> invite, {bool isTimeout = false}) {
    if (_socketService != null) {
      final roomCode = invite['roomCode']?.toString() ?? '';
      final fromUserId = invite['fromUserId']?.toString() ?? '';
      _socketService!.declineGameInvite(
        roomCode: roomCode,
        fromUserId: fromUserId,
        reason: isTimeout
            ? "Can't play this time (invite timed out)."
            : "Can't play this time.",
      );
    }
    _dismissInvite();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _statusTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _secondsRemaining / 10.0;
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        // ── Main App Content ────────────────────────────────────────────────
        widget.child,

        if (_statusNotice != null)
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Material(
              type: MaterialType.transparency,
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFFFC928),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(0xFF9B77D8),
                          child: Icon(Icons.person_rounded,
                              color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _statusNotice!,
                            style: GoogleFonts.outfit(
                              color: const Color(0xFF102A43),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _dismissStatusNotice,
                          icon: const Icon(Icons.close_rounded,
                              color: Color(0xFFFF5A55)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // ── Global Floating Game Invite Banner ──────────────────────────────
        if (_currentInvite != null)
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Material(
              type: MaterialType.transparency,
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFFFC928),
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFFFFD54F).withValues(alpha: 0.35),
                          blurRadius: 14,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            AvatarWidget(
                              username:
                                  _currentInvite!['fromUsername']?.toString() ??
                                      'Buddy',
                              profileImage:
                                  _currentInvite!['fromAvatar']?.toString() ??
                                      '',
                              radius: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _currentInvite!['fromUsername']
                                                  ?.toString() ??
                                              'Buddy',
                                          style: GoogleFonts.outfit(
                                            color: const Color(0xFF102A43),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFC928),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          "₹${_currentInvite!['entryFee'] ?? 100}",
                                          style: GoogleFonts.inter(
                                            color: const Color(0xFF102A43),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    "Challenged you to a game!",
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFFFFC928),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Countdown badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5FAFF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE2F2FF),
                                ),
                              ),
                              child: Text(
                                "${_secondsRemaining}s",
                                style: GoogleFonts.robotoMono(
                                  color: const Color(0xFF102A43),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            // Accept button
                            GestureDetector(
                              onTap: () => _acceptInvite(_currentInvite!),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF35CF72),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.green.withValues(alpha: 0.5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Decline button
                            GestureDetector(
                              onTap: () => _declineInvite(_currentInvite!),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF5A55),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.red.withValues(alpha: 0.5),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.close_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: const Color(0xFFE2F2FF),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress > 0.3
                                  ? const Color(0xFF4FC3F7)
                                  : Colors.redAccent,
                            ),
                            minHeight: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
