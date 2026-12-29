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
import '../provider/cosmetics_provider.dart';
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
  bool isLocalOffline = false;
  bool _hasUnreadMessages = false;
  bool _showStartAnimation = true;
  Timer? _startAnimationTimer;
  Timer? _opponentRefreshTimer;

  final Set<String> _receivedMessageIds = {};

  Future<void> _recordOfflineMatch({
    required bool didWin,
    required bool isDraw,
  }) async {
    if (!mounted) return;
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final player = playerProvider.currentPlayer;
    if (player == null) return;

    final wins = player.wins + (didWin ? 1 : 0);
    final losses = player.losses + (isDraw ? 0 : (didWin ? 0 : 1));
    final totalGames = wins + losses;
    final averageScore = totalGames > 0 ? wins / totalGames.toDouble() : 0.0;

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
      final bool isMuted = isOpponentMessage &&
          Provider.of<CosmeticsProvider>(context, listen: false).muteOpponent;
      if (isOpponentMessage && !isMuted && !_showChatOverlay) {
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
      _startOpponentRefreshPolling();
    };

    game.onOpponentReconnected = () {
      if (!mounted) return;
      _stopOpponentRefreshPolling();
      setState(() {
        isOpponentOffline = false;
      });
    };

    game.onLocalDisconnected = () {
      if (!mounted) return;
      setState(() {
        isLocalOffline = true;
      });
      _startOpponentRefreshPolling();
    };

    game.onLocalReconnected = () {
      if (!mounted) return;
      setState(() {
        isLocalOffline = false;
      });
      if (!isOpponentOffline) {
        _stopOpponentRefreshPolling();
      }
    };

    game.onRematchRequest = () {
      if (!mounted) return;
      Timer? timeoutTimer;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('REMATCH?'),
          content:
              const Text('Opponent wants a rematch. Accept in 10 seconds.'),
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
    if (game.isMultiplayerMode && !(game.socket?.connected ?? false)) {
      isLocalOffline = true;
    }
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

  void _startOpponentRefreshPolling() {
    if (_opponentRefreshTimer != null && _opponentRefreshTimer!.isActive) {
      return;
    }
    _opponentRefreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !game.isGameActive || !game.isMultiplayerMode) {
        _stopOpponentRefreshPolling();
        return;
      }
      if (!isOpponentOffline && !isLocalOffline) {
        _stopOpponentRefreshPolling();
        return;
      }
      game.checkOpponentStatus();
    });
  }

  void _stopOpponentRefreshPolling() {
    _opponentRefreshTimer?.cancel();
    _opponentRefreshTimer = null;
  }

  @override
  void dispose() {
    game.onShowToast = null;
    game.onLocalBuddyRequestSent = null;
    game.onChatMessageReceived = null;
    game.onBuddyRequestReceived = null;
    game.onBuddyRequestAccepted = null;
    game.onBuddyRequestRejected = null;
    game.onOpponentDisconnected = null;
    game.onOpponentReconnected = null;
    game.onLocalDisconnected = null;
    game.onLocalReconnected = null;
    _startAnimationTimer?.cancel();
    _stopOpponentRefreshPolling();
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

    if (!isGameFinished) {
      _showQuitConfirmationDialog();
    } else {
      Navigator.pop(context);
    }
  }

  void _showQuitConfirmationDialog() {
    final bool isOnline = game.isMultiplayerMode;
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
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFFFD54F), size: 28),
              const SizedBox(width: 10),
              Text(
                isOnline ? 'QUIT GAME?' : 'EXIT MATCH?',
                style: const TextStyle(
                  color: AppColors.arcadeText,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          content: Text(
            isOnline
                ? 'Your opponent will win if you quit the match!'
                : 'Are you sure you want to exit the current match?',
            style:
                const TextStyle(color: AppColors.arcadeTextMuted, fontSize: 14),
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
                if (isOnline) {
                  game.forfeitGame();
                } else {
                  game.isGameActive = false;
                  game.isAITurn = false;
                  Navigator.pop(context);
                }
              },
              child: Text(
                isOnline ? 'Yes, Quit' : 'Yes, Exit',
                style: const TextStyle(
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          goBack();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            // ── Game Area ────────────────────────────────────────────────────
            ArcadeBackground(
              showDots: false,
              child: buildGameArea(),
            ),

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
                    game.overlays.isActive('restartOverlay');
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
                        showPauseMenu: true,
                        isMultiplayerMode: game.isMultiplayerMode,
                        onMenuToggle: (isOpen) {
                          if (!game.isMultiplayerMode) {
                            if (isOpen) {
                              game.pauseEngine();
                            } else {
                              game.resumeEngine();
                            }
                          }
                        },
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
                              game.p1MessageExpiresAt = DateTime.now()
                                  .add(const Duration(seconds: 3));
                              game.p1MessageTimer = 3.0;
                            } else if (game.player2 != null &&
                                game.localPlayerId == game.player2!.id) {
                              game.player2Message = msg;
                              game.p2MessageExpiresAt = DateTime.now()
                                  .add(const Duration(seconds: 3));
                              game.p2MessageTimer = 3.0;
                            } else {
                              game.player1Message = msg;
                              game.p1MessageExpiresAt = DateTime.now()
                                  .add(const Duration(seconds: 3));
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

            // ── Non-blocking Bottom Waiting / Connection Banner (board stays playable!) ──
            if ((isLocalOffline || isOpponentOffline) &&
                game.isMultiplayerMode &&
                game.isGameActive &&
                !game.overlays.isActive('restartOverlay') &&
                game.winnerText.isEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 84,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.navyCard.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isLocalOffline
                          ? Colors.redAccent
                          : Colors.orangeAccent,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      isLocalOffline
                          ? const Icon(
                              Icons.wifi_off_rounded,
                              color: Colors.redAccent,
                              size: 24,
                            )
                          : const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.orangeAccent,
                                strokeWidth: 2.5,
                              ),
                            ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isLocalOffline
                                  ? "Check Your Connection"
                                  : "Waiting for Opponent Player...",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isLocalOffline
                                  ? "Internet dropped. Reconnecting every 4s..."
                                  : "Opponent disconnected • You can still play your turn!",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isLocalOffline)
                        TextButton(
                          onPressed: () => game.reconnectSocket(),
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.arcadeGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            "RETRY",
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Refresh status',
                          onPressed: () => game.checkOpponentStatus(),
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: Colors.orangeAccent,
                            size: 20,
                          ),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                        ),
                    ],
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
