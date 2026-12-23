import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import '../provider/cosmetics_provider.dart';
import '../screens/player_profile_overlay.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_widget.dart';

class ScoreOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;
  final VoidCallback? onOpenChat;

  const ScoreOverlay(this.game, {this.onOpenChat, super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 30,
      left: 16,
      right: 16,
      child: ValueListenableBuilder<int>(
        valueListenable: game.uiUpdateNotifier,
        builder: (context, _, __) {
          final bool isComputerMode = game.isComputerMode;
          final Player player1 = game.player1 ??
              Player(
                  id: 'p1',
                  username: 'Player 1',
                  coins: 0,
                  diamonds: 0,
                  level: 1,
                  wins: 0,
                  losses: 0,
                  averageScore: 0,
                  xp: 0,
                  totalScore: 0,
                  gamesPlayed: 0,
                  profileImage: '',
                  usernameSet: true);
          final Player player2 = game.player2 ?? Player.computer();
          final bool isLocalTurn = game.isLocalPlayerTurn;

          final String player1Name = player1.username;
          final String player2Name =
              isComputerMode ? "Computer" : player2.username;

          final String player1Image = player1.profileImage;
          final String player2Image = isComputerMode
              ? 'assets/images/computer_avatar.png'
              : player2.profileImage;

          final bool isMuteOpponent =
              Provider.of<CosmeticsProvider>(context).muteOpponent;

          // Player 1 (left) is ALWAYS the local player; Player 2 (right) is ALWAYS the opponent/computer
          final bool isPlayer1Active = isLocalTurn;
          final bool isPlayer2Active = !isLocalTurn;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  child: _buildPlayerBox(
                    context: context,
                    username: player1Name,
                    imagePath: player1Image,
                    score: game.scorePlayer,
                    isActive: isPlayer1Active,
                    activeColor: const Color(0xFFFFD54F),
                    playerModel: player1,
                    chatMessage: game.player1Message,
                    isLeftPlayer: true,
                  ),
                ),
                _buildTurnText(player2Name, isLocalTurn),
                _buildPlayerBox(
                  context: context,
                  username: player2Name,
                  imagePath: player2Image,
                  score: game.scoreComputer,
                  isActive: isPlayer2Active,
                  activeColor: const Color(0xFFFFD54F),
                  playerModel: player2,
                  chatMessage: isMuteOpponent ? null : game.player2Message,
                  isLeftPlayer: false,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlayerBox({
    required BuildContext context,
    required String username,
    required String imagePath,
    required int score,
    required bool isActive,
    required Color activeColor,
    required Player playerModel,
    String? chatMessage,
    required bool isLeftPlayer,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final int remainingMs = game.turnEndsAt > 0
        ? (game.turnEndsAt - now).clamp(0, 15000).toInt()
        : 15000;
    final double progress = remainingMs / 15000;

    return Column(
      children: [
        SizedBox(
          width: 58,
          height: 58,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive
                        ? Colors.transparent
                        : Colors.white.withValues(alpha: 0.25),
                    width: 2,
                  ),
                ),
                child: GestureDetector(
                  onTap: () {
                    AnimatedNavigator.navigateWithFadeAndSlide(
                      context,
                      PlayerProfileOverlay(
                        playerId: playerModel.id,
                        username: username,
                        name: username,
                        country: playerModel.country.isNotEmpty
                            ? playerModel.country
                            : 'Unknown',
                        coins: playerModel.coins,
                        diamonds: playerModel.diamonds,
                        wins: playerModel.wins,
                        losses: playerModel.losses,
                        avatarUrl: imagePath.isEmpty
                            ? 'assets/images/profile_pic.png'
                            : imagePath,
                        onClose: () {
                          Navigator.pop(context);
                        },
                        onSendBuddyRequest: (game.isMultiplayerMode &&
                                playerModel.id != game.localPlayerId &&
                                game.isGameActive &&
                                !game.overlays.isActive('restartOverlay') &&
                                game.winnerText.isEmpty)
                            ? () {
                                game.sendBuddyRequest();
                              }
                            : null,
                      ),
                      opaque: false,
                    );
                  },
                  child: AvatarWidget(
                    username: username,
                    profileImage: imagePath,
                    radius: 22,
                  ),
                ),
              ),
              if (isActive && game.isGameActive)
                IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(
                        'timer_${isLeftPlayer}_${game.turnEndsAt}_${game.lines.length}'),
                    tween: Tween<double>(begin: progress, end: 0.0),
                    duration: Duration(milliseconds: remainingMs),
                    onEnd: () {
                      if (!game.isMultiplayerMode &&
                          isActive &&
                          game.isGameActive &&
                          remainingMs > 0) {
                        game.handlePlayerTimeout(isPlayer1: isLeftPlayer);
                      }
                    },
                    builder: (context, value, child) {
                      final bool isUrgent = value <= (5 / 15);
                      final Color ringColor =
                          isUrgent ? Colors.redAccent : activeColor;
                      final int secs = (value * 15).ceil().clamp(0, 15);
                      return Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: isUrgent
                                  ? [
                                      BoxShadow(
                                        color: Colors.redAccent
                                            .withValues(alpha: 0.55),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [
                                      BoxShadow(
                                        color:
                                            activeColor.withValues(alpha: 0.3),
                                        blurRadius: 8,
                                      ),
                                    ],
                            ),
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: isUrgent ? 5 : 4,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.16),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(ringColor),
                            ),
                          ),
                          Positioned(
                            bottom: -4,
                            right: -6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: isUrgent
                                    ? Colors.redAccent
                                    : AppColors.navyCard,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ringColor,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                '${secs}s',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 9.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        if (chatMessage != null && chatMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: _buildSpeechBubble(chatMessage, isLeftPlayer),
          ),
        const SizedBox(height: 4),
        if (playerModel.country.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 92),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF4FC3F7),
                  width: 1,
                ),
              ),
              child: Text(
                '${_countryFlag(playerModel.country)} ${playerModel.country}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        Text(
          username,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: [
              Shadow(color: Colors.black54, blurRadius: 4),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Timeout Strikes (5 dots)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final bool isP1 = username == game.player1?.username;
            final int timeoutsCount =
                isP1 ? game.player1Timeouts : game.player2Timeouts;
            final bool isTimedOut = index < timeoutsCount;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isTimedOut ? Colors.redAccent : Colors.greenAccent,
                boxShadow: [
                  BoxShadow(
                    color: (isTimedOut ? Colors.redAccent : Colors.greenAccent)
                        .withValues(alpha: 0.6),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.navyCard.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.cyanGlow.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Text(
            "$score BOXES",
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  String _countryFlag(String country) {
    const flags = {
      'India': '🇮🇳',
      'United States': '🇺🇸',
      'United Kingdom': '🇬🇧',
      'Canada': '🇨🇦',
      'Australia': '🇦🇺',
      'Japan': '🇯🇵',
      'Germany': '🇩🇪',
      'France': '🇫🇷',
    };
    return flags[country] ?? '';
  }

  Widget _buildTurnText(String currentPlayerName, bool isLocalTurn) {
    final String turnLabel;
    if (isLocalTurn) {
      turnLabel = "Your Turn";
    } else if (game.isComputerMode) {
      turnLabel = "Computer's Turn";
    } else {
      turnLabel = "Opponent's Turn";
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isLocalTurn ? Icons.play_arrow_rounded : Icons.hourglass_top_rounded,
          color: isLocalTurn ? Colors.greenAccent : Colors.orangeAccent,
          size: 26,
        ),
        const SizedBox(height: 4),
        Text(
          turnLabel,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isLocalTurn ? Colors.greenAccent : Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            shadows: const [
              Shadow(color: Colors.black54, blurRadius: 4),
            ],
          ),
        ),
      ],
    );
  }

  bool _isEmojiOnly(String str) {
    if (str.isEmpty) return false;
    final trimmed = str.trim();
    return trimmed.characters.length <= 4 &&
        trimmed.runes.any((rune) => rune > 0x2000);
  }

  Widget _buildSpeechBubble(String message, bool isLeftPlayer) {
    final bool isEmoji = _isEmojiOnly(message);

    return TweenAnimationBuilder<double>(
      key: ValueKey("bubble_${isLeftPlayer}_$message"),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          alignment: Alignment.topCenter,
          child: child,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            isLeftPlayer ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          // Tail pointing UP towards the avatar
          Padding(
            padding: EdgeInsets.only(
              left: isLeftPlayer ? 14 : 0,
              right: isLeftPlayer ? 0 : 14,
            ),
            child: CustomPaint(
              size: const Size(8, 4),
              painter: _TrianglePainter(color: Colors.white),
            ),
          ),
          // Bubble Body with crisp white card & dark typography
          Container(
            constraints: const BoxConstraints(maxWidth: 105, maxHeight: 38),
            padding: EdgeInsets.symmetric(
              horizontal: isEmoji ? 8 : 8,
              vertical: isEmoji ? 2 : 3,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10).copyWith(
                topLeft: isLeftPlayer ? Radius.zero : const Radius.circular(10),
                topRight:
                    !isLeftPlayer ? Radius.zero : const Radius.circular(10),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black38,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: isEmoji
                ? Text(
                    message,
                    style: const TextStyle(
                      fontSize: 22,
                      fontFamilyFallback: [
                        'Noto Color Emoji',
                        'Apple Color Emoji',
                        'Segoe UI Emoji',
                        'sans-serif'
                      ],
                    ),
                    textAlign: TextAlign.center,
                  )
                : Text(
                    message,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      textStyle: const TextStyle(
                        fontFamilyFallback: [
                          'Noto Color Emoji',
                          'Apple Color Emoji',
                          'Segoe UI Emoji',
                          'sans-serif'
                        ],
                      ),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
          ),
        ],
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;

  _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(size.width / 2, 0);
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
