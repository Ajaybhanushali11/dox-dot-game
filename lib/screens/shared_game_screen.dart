import 'dart:ui';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ionicons/ionicons.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart';
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../game/dot_and_box_game.dart';
import '../provider/friends_provider.dart';
import '../provider/player_provider.dart';
import '../ui/buddy_request_banner.dart';
import '../ui/in_game_chat_overlay.dart';
import '../ui/score_overlay.dart';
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

  String? _toastMessage;
  bool _showToast = false;

  BuddyStatus buddyStatus = BuddyStatus.none;
  bool _showChatOverlay = false;

  // Banner state
  bool _showBuddyBanner = false;
  String _bannerSenderPlayerId = '';
  String _bannerSenderUsername = 'Opponent';
  String _bannerSenderAvatar = '';

  bool isOpponentOffline = false;
  bool _hasUnreadMessages = false;

  @override
  void initState() {
    super.initState();
    game = widget.game;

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

    // ── Local Buddy Request Sent Callback (Issue 1) ────────────────────────
    game.onLocalBuddyRequestSent = () {
      if (!mounted) return;
      setState(() {
        buddyStatus = BuddyStatus.sent;
      });
    };

    // ── Chat messages ──────────────────────────────────────────────────────
    final Set<String> _receivedMessageIds = {};
    game.onChatMessageReceived = (messageId, playerId, msg, isPrivate) {
      if (!mounted) return;
      if (messageId.isNotEmpty) {
        if (_receivedMessageIds.contains(messageId)) return;
        _receivedMessageIds.add(messageId);
      }
      final currentList = privateChatNotifier.value;
      privateChatNotifier.value = List.from(currentList)
        ..add({
          'messageId': messageId,
          'playerId': playerId,
          'message': msg,
          'timestamp': DateTime.now(),
        });

      final bool isGameFinished = !game.isGameActive ||
          game.overlays.isActive('restartOverlay') ||
          game.winnerText.isNotEmpty;

      final bool isOpponentMessage = playerId != game.localPlayerId;
      if (isOpponentMessage && !_showChatOverlay) {
        setState(() {
          _hasUnreadMessages = true;
        });
      }
      // Note: Avatar speech bubble in ScoreOverlay serves as the contextual new message notification.
      // Top-center toast notification is omitted to prevent duplicate/redundant notifications.
    };

    // ── Buddy request received (Issue 5: only show in-game popup once per session) ──
    bool _hasReceivedBuddyBanner = false;
    game.onBuddyRequestReceived = (senderId) {
      if (!mounted) return;
      if (_hasReceivedBuddyBanner || buddyStatus == BuddyStatus.accepted)
        return;
      _hasReceivedBuddyBanner = true;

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
      _showToastMessage('🤝 You are now Buddies! Private chat unlocked.');
    };

    // ── Buddy request rejected ─────────────────────────────────────────────
    game.onBuddyRequestRejected = (playerId) {
      if (!mounted) return;
      setState(() {
        buddyStatus = BuddyStatus.none;
        _showBuddyBanner = false;
      });
      _showToastMessage('Buddy request was declined.');
    };

    // ── Opponent connection updates ──────────────────────────────────────────
    game.onOpponentDisconnected = () {
      if (!mounted) return;
      setState(() {
        isOpponentOffline = true;
      });
      _showToastMessage(
          '🔌 Opponent disconnected! Waiting for them to reconnect...');
    };

    game.onOpponentReconnected = () {
      if (!mounted) return;
      setState(() {
        isOpponentOffline = false;
      });
      _showToastMessage('🔌 Opponent reconnected!');
    };
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  PlayerProvider? _playerProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerProvider = Provider.of<PlayerProvider>(context, listen: false);
  }

  @override
  void dispose() {
    try {
      _playerProvider?.setOpponent(null);
    } catch (e) {
      debugPrint('Error clearing opponent in dispose: $e');
    }
    privateChatNotifier.dispose();
    super.dispose();
  }

  void _showToastMessage(String msg) {
    setState(() {
      _toastMessage = msg;
      _showToast = true;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _toastMessage == msg) {
        setState(() => _showToast = false);
      }
    });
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
    _showToastMessage('🤝 You are now Buddies! Private chat unlocked.');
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
          backgroundColor: const Color(0xFF0D2B6B),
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
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          content: const Text(
            'Your opponent will win if you quit the match!',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'No, Stay',
                style: TextStyle(
                  color: Colors.white70,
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
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: buildGameArea(),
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
                    FloatingMenu(onRestart: restartGame, onBack: goBack),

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
                        onSendMessage: (msg) {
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
                          game.sendChatMessage(msg, isPrivate: false);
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

          // ── Toast ────────────────────────────────────────────────────────
          if (game.isMultiplayerMode && _showToast)
            Positioned(
              top: safeTop + 100,
              left: 0,
              right: 0,
              child: Center(
                child: AnimatedOpacity(
                  opacity: _showToast ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 11),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade900.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: Colors.blueAccent.withValues(alpha: 0.4)),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 3)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Ionicons.information_circle_outline,
                            color: Colors.cyanAccent, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _toastMessage ?? '',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
