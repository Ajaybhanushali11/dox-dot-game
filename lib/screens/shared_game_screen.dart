import 'dart:ui';
import 'dart:async';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ionicons/ionicons.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart';
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../game/dot_and_box_game.dart';
import '../provider/friends_provider.dart';
import '../provider/player_provider.dart';
import '../service/auth/auth_service.dart';
import '../ui/buddy_request_banner.dart';
import '../ui/in_game_chat_overlay.dart';
import '../ui/score_overlay.dart';
import '../widgets/glass_toast.dart';
import '../widgets/arcade_background.dart';
import '../theme/app_colors.dart';
import 'main_menu.dart';

enum BuddyStatus { none, sent, received, accepted }

class SharedGameScreen extends StatefulWidget {
  final DotsAndBoxesGame game;
  final bool showFloatingMenu;
  final bool isGradientBackground;

  const SharedGameScreen({
    super.key,
    required this.game,
    this.showFloatingMenu = true,
    this.isGradientBackground = true,
  });

  @override
  State<SharedGameScreen> createState() => _SharedGameScreenState();
}

class _SharedGameScreenState extends State<SharedGameScreen> {
  late DotsAndBoxesGame game;
  final ValueNotifier<List<Map<String, dynamic>>> privateChatNotifier =
      ValueNotifier([]);

  BuddyStatus buddyStatus = BuddyStatus.none;
  bool _showChatOverlay = false;

  // Banner state
  bool _showBuddyBanner = false;
  String _bannerSenderPlayerId = '';
  String _bannerSenderUsername = 'Opponent';
  String _bannerSenderAvatar = '';

  bool isOpponentOffline = false;
  bool _hasUnreadMessages = false;
  bool _showStartAnimation = true;
  Timer? _startAnimationTimer;

  final Set<String> _receivedMessageIds = {};

  Future<void> _recordOfflineMatch({
    required bool didWin,
    required bool isDraw,
  }) async {
    if (!mounted) return;
    final playerProvider =
        Provider.of<PlayerProvider>(context, listen: false);
    final player = playerProvider.currentPlayer;
    if (player == null) return;

    final wins = player.wins + (didWin ? 1 : 0);
    final losses = player.losses + (isDraw ? 0 : (didWin ? 0 : 1));
    final totalGames = wins + losses;
    final averageScore =
        totalGames > 0 ? wins / totalGames.toDouble() : 0.0;

    await playerProvider.updatePlayerStats(
      wins: wins,
      losses: losses,
      averageScore: averageScore,
      gamesPlayed: player.gamesPlayed + 1,
    );
    if (!mounted) return;

    final updatedPlayer = playerProvider.currentPlayer;
    if (updatedPlayer != null) {
      await AuthService().savePlayer(updatedPlayer);
    }
  }

  void _setupGameCallbacks() {
    game.onOfflineMatchCompleted = (didWin, isDraw) {
      _recordOfflineMatch(didWin: didWin, isDraw: isDraw);
    };
    game.onShowToast = (msg) {
      if (mounted) {
        showGlassToast(context, msg);
      }

    };

    // ── Local Buddy Request Sent Callback ────────────────────────
    game.onLocalBuddyRequestSent = () {
      if (!mounted) return;
      setState(() {
        buddyStatus = BuddyStatus.sent;
      });
    };

    // ── Chat messages ──────────────────────────────────────────────────────
    game.onChatMessageReceived = (messageId, playerId, msg, isPrivate) {
      if (!mounted) return;
      if (messageId.isNotEmpty) {
        if (_receivedMessageIds.contains(messageId)) return;
        _receivedMessageIds.add(messageId);
      }
      final currentList = privateChatNotifier.value;
      final bool alreadyExists = currentList.any((m) =>
          (messageId.isNotEmpty && m['messageId'] == messageId) ||
          (m['playerId'] == playerId &&
              m['message'] == msg &&
              m['timestamp'] is DateTime &&
              DateTime.now().difference(m['timestamp'] as DateTime).inSeconds <
                  3));
      if (!alreadyExists) {
        privateChatNotifier.value = List.from(currentList)
          ..add({
            'messageId': messageId,
            'playerId': playerId,
            'message': msg,
            'timestamp': DateTime.now(),
          });
      }

      final bool isOpponentMessage = playerId != game.localPlayerId;
      if (isOpponentMessage && !_showChatOverlay) {
        setState(() {
          _hasUnreadMessages = true;
        });
      }
    };

    // ── Buddy request received ──
    game.onBuddyRequestReceived = (senderId) {
      if (!mounted) return;
      if (buddyStatus == BuddyStatus.accepted) return;

      // Look up opponent name/avatar from game object
      final opponent =
          game.player1?.id == senderId ? game.player1 : game.player2;
      setState(() {
        buddyStatus = BuddyStatus.received;
        _bannerSenderPlayerId = senderId;
        _bannerSenderUsername = opponent?.username ?? 'Opponent';
        _bannerSenderAvatar = opponent?.profileImage ?? '';
        _showBuddyBanner = true;
      });
    };

    // ── Buddy request accepted ─────────────────────────────────────────────
    game.onBuddyRequestAccepted = (acceptorId) {
      if (!mounted) return;

      final String opponentId = game.player1?.id == game.localPlayerId
          ? (game.player2?.id ?? '')
          : (game.player1?.id ?? '');

      setState(() {
        buddyStatus = BuddyStatus.accepted;
        _showBuddyBanner = false;
      });
      _persistBuddyToDatabase(opponentId);
      showGlassToast(context, '🤝 You are now Buddies! Private chat unlocked.');
    };

    // ── Buddy request rejected ─────────────────────────────────────────────
    game.onBuddyRequestRejected = (playerId) {
      if (!mounted) return;
      setState(() {
        buddyStatus = BuddyStatus.none;
        _showBuddyBanner = false;
      });
      showGlassToast(context, 'Buddy request was declined.');
    };

    // ── Opponent connection updates ──────────────────────────────────────────
    game.onOpponentDisconnected = () {
      if (!mounted) return;
      setState(() {
        isOpponentOffline = true;
      });
      showGlassToast(
          context, '🔌 Opponent disconnected! Waiting for reconnect...');
    };

    game.onOpponentReconnected = () {
      if (!mounted) return;
      setState(() {
        isOpponentOffline = false;
      });
    };

    game.onRematchRequest = () {
      if (!mounted) return;
      Timer? timeoutTimer;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('REMATCH?'),
          content: const Text('Opponent wants a rematch. Accept in 10 seconds.'),
          actions: [
            TextButton(
              onPressed: () {
                game.declineRematch();
                Navigator.pop(dialogContext);
              },
              child: const Text('Decline'),
            ),
            ElevatedButton(
              onPressed: () {
                game.acceptRematch();
                Navigator.pop(dialogContext);
              },
              child: const Text('Accept'),
            ),
          ],
        ),
      ).whenComplete(() => timeoutTimer?.cancel());
      timeoutTimer = Timer(const Duration(seconds: 10), () {
        if (!mounted || !Navigator.of(context).canPop()) return;
        Navigator.of(context).pop();
      });
    };

    game.onRematchDeclined = () {
      if (!mounted) return;
      showGlassToast(context, 'Opponent declined the rematch.');
    };

    game.onChatError = (error) {
      if (!mounted) return;
      showGlassToast(context, error);
    };
  }

  @override
  void initState() {
    super.initState();
    game = widget.game;
    _setupGameCallbacks();
    _startAnimationTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _showStartAnimation = false);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (game.isMultiplayerMode && mounted) {
        try {
          final fp = Provider.of<FriendsProvider>(context, listen: false);
          await fp.silentRefresh();
          final oppId = game.player1?.id == game.localPlayerId
              ? game.player2?.id
              : game.player1?.id;
          final oppUsername = game.player1?.id == game.localPlayerId
              ? game.player2?.username
              : game.player1?.username;
          if (fp.isBuddy(oppId, oppUsername)) {
            setState(() {
              buddyStatus = BuddyStatus.accepted;
            });
          } else if (fp.isRequestPending(oppId, oppUsername)) {
            setState(() {
              buddyStatus = BuddyStatus.sent;
            });
          }
        } catch (_) {}
      }
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  PlayerProvider? _playerProvider;

  @override
  void didUpdateWidget(covariant SharedGameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.game != oldWidget.game) {
      game = widget.game;
      _setupGameCallbacks();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerProvider = Provider.of<PlayerProvider>(context, listen: false);
  }

  @override
  void dispose() {
    game.onShowToast = null;
    game.onLocalBuddyRequestSent = null;
    game.onChatMessageReceived = null;
    game.onBuddyRequestReceived = null;
    game.onBuddyRequestAccepted = null;
    game.onBuddyRequestRejected = null;
    _startAnimationTimer?.cancel();
    final provider = _playerProvider;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        provider?.setOpponent(null);
      } catch (e) {
        debugPrint('Error clearing opponent in dispose: $e');
      }
    });
    privateChatNotifier.dispose();
    super.dispose();
  }

  Widget _buildDirectChatBtn() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _hudBtn(
          heroTag: 'direct_chat_btn',
          color: Colors.blue.shade900,
          icon: Ionicons.chatbubble_ellipses_outline,
          onTap: () {
            setState(() {
              _showChatOverlay = !_showChatOverlay;
              if (_showChatOverlay) {
                _hasUnreadMessages = false;
              }
            });
          },
        ),
        if (_hasUnreadMessages && !_showChatOverlay)
          Positioned(
            top: 2,
            right: 2,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFFFF1744),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF1744).withValues(alpha: 0.8),
                    blurRadius: 5,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// After both players agree in-game, persist the friend relationship
  /// by sending a request + the server automatically accepts from our side.
  Future<void> _persistBuddyToDatabase(String opponentPlayerId) async {
    try {
      final friendsProvider =
          Provider.of<FriendsProvider>(context, listen: false);
      final opponent =
          game.player1?.id == opponentPlayerId ? game.player1 : game.player2;
      await friendsProvider.addBuddy(
        recipientId: opponentPlayerId,
        recipientUsername: opponent?.username ?? '',
      );
      // Refresh friends list so it appears immediately in the Friends tab
      await friendsProvider.refresh();
    } catch (e) {
      debugPrint('Buddy persist error: $e');
    }
  }

  void _onBannerAccept() {
    game.acceptBuddyRequest();
    setState(() {
      buddyStatus = BuddyStatus.accepted;
      _showBuddyBanner = false;
    });
    _persistBuddyToDatabase(_bannerSenderPlayerId);
    showGlassToast(context, '🤝 You are now Buddies! Private chat unlocked.');
  }

  void _onBannerDismiss() {
    // When banner auto-dismisses (2s) or is closed without action:
    // Simply hide the banner notification; request stays stored in Requests tab.
    setState(() {
      _showBuddyBanner = false;
    });
  }

  void restartGame() {
    game.initializeGame();
    game.overlays.remove('confettiWinnerOverlay');
    game.overlays.remove('restartOverlay');
    privateChatNotifier.value = [];
    setState(() {
      buddyStatus = BuddyStatus.none;
      _showChatOverlay = false;
      _showBuddyBanner = false;
    });
  }

  void goBack() {
    final bool isGameFinished = !game.isGameActive ||
        game.overlays.isActive('restartOverlay') ||
        game.winnerText.isNotEmpty;

    if (game.isMultiplayerMode && !isGameFinished) {
      _showQuitConfirmationDialog();
    } else {
      Navigator.pop(context);
    }
  }

  void _showQuitConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.arcadeCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF4FC3F7), width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFFFD54F), size: 28),
              SizedBox(width: 10),
              Text(
                'QUIT GAME?',
                style: TextStyle(
                  color: AppColors.arcadeText,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          content: const Text(
            'Your opponent will win if you quit the match!',
            style:
                TextStyle(color: AppColors.arcadeTextMuted, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'No, Stay',
                style: TextStyle(
                  color: AppColors.arcadeTextMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD32F2F),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                game.forfeitGame();
              },
              child: const Text(
                'Yes, Quit',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // ── Game Area ────────────────────────────────────────────────────
          ArcadeBackground(child: buildGameArea()),

          if (_showStartAnimation)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.25),
                  alignment: Alignment.center,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.72, end: 1.0),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: ((scale - 0.72) / 0.28).clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.arcadeCard,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.sports_esports_rounded,
                            color: AppColors.arcadeBlueMid,
                            size: 34,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'GET READY!',
                            style: GoogleFonts.outfit(
                              color: AppColors.arcadeText,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // ── Reactive HUD & Chat Overlay (Active Match Only) ───────
          ValueListenableBuilder<int>(
            valueListenable: game.uiUpdateNotifier,
            builder: (context, _, __) {
              final bool isGameFinished = !game.isGameActive ||
                  game.overlays.isActive('restartOverlay') ||
                  game.winnerText.isNotEmpty;
              final bool canShowChat =
                  game.isMultiplayerMode && !isGameFinished;

              // Auto-dismiss chat overlay if game ends while chat is open
              if (isGameFinished && _showChatOverlay) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _showChatOverlay) {
                    setState(() {
                      _showChatOverlay = false;
                    });
                  }
                });
              }

              return Stack(
                children: [
                  // ── Floating Menu (Hide when match ends so result overlay is completely clean)
                  if (widget.showFloatingMenu && !isGameFinished)
                    FloatingMenu(
                      onRestart: restartGame,
                      onBack: goBack,
                      showPauseMenu: !game.isMultiplayerMode,
                    ),

                  // ── Direct Chat Button (Single tap, disappears after game over)
                  if (canShowChat)
                    Positioned(
                      bottom: 20,
                      left: 90,
                      child: _buildDirectChatBtn(),
                    ),

                  // ── In-Game Chat Overlay (Online Modes & Active Match Only) ──
                  if (_showChatOverlay && canShowChat) ...[
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _showChatOverlay = false;
                        }),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 80,
                      left: 20,
                      child: InGameChatOverlay(
                        game: game,
                        chatNotifier: privateChatNotifier,
                        initialTabIndex: 0,
                        allowFreeText: true,
                        onSendMessage: (msg, isPrivate) {
                          final clientMsgId =
                              'client-${DateTime.now().millisecondsSinceEpoch}';
                          final currentList = privateChatNotifier.value;
                          privateChatNotifier.value = List.from(currentList)
                            ..add({
                              'messageId': clientMsgId,
                              'playerId': game.localPlayerId ?? 'me',
                              'message': msg,
                              'timestamp': DateTime.now(),
                            });

                          if (game.player1 != null &&
                              game.localPlayerId == game.player1!.id) {
                            game.player1Message = msg;
                            game.p1MessageExpiresAt =
                                DateTime.now().add(const Duration(seconds: 3));
                            game.p1MessageTimer = 3.0;
                          } else if (game.player2 != null &&
                              game.localPlayerId == game.player2!.id) {
                            game.player2Message = msg;
                            game.p2MessageExpiresAt =
                                DateTime.now().add(const Duration(seconds: 3));
                            game.p2MessageTimer = 3.0;
                          } else {
                            game.player1Message = msg;
                            game.p1MessageExpiresAt =
                                DateTime.now().add(const Duration(seconds: 3));
                            game.p1MessageTimer = 3.0;
                          }
                          game.uiUpdateNotifier.value++;
                          game.onUpdateUI();
                          game.sendChatMessage(msg, isPrivate: isPrivate);
                          setState(() {
                            _showChatOverlay = false;
                            _hasUnreadMessages = false;
                          });
                        },
                        onClose: () => setState(() {
                          _showChatOverlay = false;
                        }),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),

          // ── Opponent Disconnected Blur Overlay (Active Match Only) ───────
          if (isOpponentOffline &&
              game.isMultiplayerMode &&
              game.isGameActive &&
              !game.overlays.isActive('restartOverlay') &&
              game.winnerText.isEmpty)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: Colors.orangeAccent,
                          strokeWidth: 4,
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          "Opponent Disconnected",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Waiting for them to reconnect...",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ── Buddy Request Banner (Real-time incoming buddy request) ────────
          if (_showBuddyBanner && game.isMultiplayerMode)
            Positioned(
              top: safeTop + 6,
              left: 0,
              right: 0,
              child: BuddyRequestBanner(
                senderUsername: _bannerSenderUsername,
                senderAvatarUrl: _bannerSenderAvatar,
                onAccept: _onBannerAccept,
                onDismiss: _onBannerDismiss,
                autoDismissAfter: const Duration(seconds: 2),
              ),
            ),
        ],
      ),
    );
  }

  // ── Sub-widgets ────────────────────────────────────────────────────────────

  Widget _hudBtn({
    required String heroTag,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return FloatingActionButton(
      heroTag: heroTag,
      mini: true,
      backgroundColor: color,
      shape: const CircleBorder(),
      onPressed: onTap,
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget buildGameArea() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              GameWidget<DotsAndBoxesGame>(
                game: game,
                overlayBuilderMap: {
                  'scoreOverlay': (context, game) => ScoreOverlay(
                        game,
                        onOpenChat: (game.isMultiplayerMode &&
                                game.isGameActive &&
                                !game.overlays.isActive('restartOverlay') &&
                                game.winnerText.isEmpty)
                            ? () => setState(() {
                                  _showChatOverlay = true;
                                  _hasUnreadMessages = false;
                                })
                            : null,
                      ),
                  'confettiWinnerOverlay': (context, DotsAndBoxesGame game) =>
                      Stack(children: [
                        ConfettiWinnerOverlay(
                          game,
                          winnerText: game.winnerText,
                        ),
                      ]),
                  'restartOverlay': (context, game) => RestartOverlay(game),
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
