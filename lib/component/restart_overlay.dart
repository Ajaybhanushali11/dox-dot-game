import 'dart:async';
import 'dart:ui';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../game/dot_and_box_game.dart';
import '../provider/friends_provider.dart';
import '../provider/player_provider.dart';
import '../screens/main_menu.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_widget.dart';
import '../widgets/arcade_background.dart';

class RestartOverlay extends StatefulWidget {
  final DotsAndBoxesGame game;

  const RestartOverlay(
    this.game, {
    super.key,
  });

  @override
  State<RestartOverlay> createState() => _RestartOverlayState();
}

class _RestartOverlayState extends State<RestartOverlay> {
  bool _buddyRequestSent = false;
  Timer? _autoNavigateTimer;
  Timer? _levelUpTimer;
  bool _levelUpScheduled = false;
  bool _showLevelUp = false;

  @override
  void initState() {
    super.initState();
    // Auto-navigate to home/menu after 10 seconds
    _autoNavigateTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        _navigateHome();
      }
    });

  }

  @override
  void dispose() {
    _autoNavigateTimer?.cancel();
    _levelUpTimer?.cancel();
    super.dispose();
  }

  void _navigateHome() {
    _autoNavigateTimer?.cancel();
    widget.game.overlays.remove('restartOverlay');
    if (widget.game.isMultiplayerMode) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainMenu()),
        (route) => false,
      );
    } else {
      widget.game.initializeGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;

    // Determine winner
    bool p1Wins = game.p1WonByTimeout != null
        ? game.p1WonByTimeout!
        : game.scorePlayer > game.scoreComputer;
    bool isDraw = game.p1WonByTimeout != null
        ? false
        : game.scorePlayer == game.scoreComputer;

    String p1Id = game.player1?.id ?? 'p1';
    String p1Name = game.player1?.username ?? "Player 1";
    String p1Img =
        game.player1?.profileImage ?? 'assets/images/default_avatar.png';
    int p1Score = game.scorePlayer;

    String p2Id = game.player2?.id ?? 'p2';
    String p2Name = game.isComputerMode
        ? "Computer"
        : (game.player2?.username ?? "Player 2");
    String p2Img = game.isComputerMode
        ? "assets/images/computer_avatar.png"
        : (game.player2?.profileImage ?? 'assets/images/default_avatar.png');
    int p2Score = game.scoreComputer;

    // Local player perspective
    String localId = game.localPlayerId ?? '';

    bool isP1Local = game.isMultiplayerMode ? (p1Id == localId) : true;
    bool isLocalWinner = isDraw ? false : (p1Wins ? isP1Local : !isP1Local);
    final currentPlayer = Provider.of<PlayerProvider>(context).currentPlayer;
    final currentStreak = currentPlayer?.winStreak ?? 0;

    // Winner details
    String winnerId = p1Wins ? p1Id : p2Id;
    String winnerName = isDraw ? "Draw" : (p1Wins ? p1Name : p2Name);
    String winnerImg = p1Wins ? p1Img : p2Img;
    int winnerScore = p1Wins ? p1Score : p2Score;
    bool isWinnerOpponent = game.isMultiplayerMode && (winnerId != localId);

    // Loser details
    String loserId = p1Wins ? p2Id : p1Id;
    String loserName = p1Wins ? p2Name : p1Name;
    String loserImg = p1Wins ? p2Img : p1Img;
    int loserScore = p1Wins ? p2Score : p1Score;
    bool isLoserOpponent = game.isMultiplayerMode && (loserId != localId);

    final fp = Provider.of<FriendsProvider>(context, listen: false);
    final bool isWinnerAlreadyBuddy = isWinnerOpponent &&
        fp.friends.any((f) => f.id == winnerId || f.username == winnerName);
    final bool isLoserAlreadyBuddy = isLoserOpponent &&
        fp.friends.any((f) => f.id == loserId || f.username == loserName);

    // Dynamic Title per local perspective
    String titleText;
    Color titleColor;
    if (isDraw) {
      titleText = "IT'S A DRAW!";
      titleColor = AppColors.arcadeYellow;
    } else if (isLocalWinner) {
      titleText = "YOU WIN!";
      titleColor = AppColors.arcadeYellow;
    } else {
      titleText = "YOU LOST!";
      titleColor = AppColors.arcadeRed;
    }

    final oldLevel = game.player1?.level ?? 1;
    final newLevel = currentPlayer?.level ?? oldLevel;
    final didLevelUp = newLevel > oldLevel;

    if (didLevelUp && !_levelUpScheduled) {
      _levelUpScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _levelUpTimer = Timer(const Duration(milliseconds: 1500), () {
          if (mounted) {
            setState(() => _showLevelUp = true);
          }
        });
      });
    }

    if (didLevelUp && _showLevelUp) {
      return _buildLevelUpOverlay(newLevel);
    }

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Blur Effect
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),

          Center(
            child: FadeInDown(
              duration: const Duration(milliseconds: 500),
              child: Container(
                width: 320,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                decoration: BoxDecoration(
                  color: AppColors.arcadeCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white,
                      width: 3),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black54,
                        blurRadius: 10,
                        offset: Offset(0, 5)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BounceInDown(
                      duration: const Duration(milliseconds: 550),
                      child: const DotsBoxesLogo(size: 72),
                    ),
                    const SizedBox(height: 10),
                    // Top banner with Dynamic Outcome Text
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: titleColor,
                        border: Border.all(
                            color: Colors.white, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        titleText,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.bungee(
                          fontSize: 22,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                                color: Colors.black38,
                                blurRadius: 4,
                                offset: Offset(2, 2))
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 1st Place (Winner Row)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE082), // Light beige/yellow
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          // Gold Medal Icon
                          const Text("🥇", style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),

                          // Avatar + Star / Add Buddy Button
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AvatarWidget(
                                username: winnerName,
                                profileImage: winnerImg,
                                radius: 22,
                              ),
                              Positioned(
                                top: -6,
                                left: -6,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.orange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.star,
                                      color: Colors.white, size: 11),
                                ),
                              ),
                              if (isWinnerOpponent && !isWinnerAlreadyBuddy)
                                _buildAddBuddyBadge(),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  winnerName,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (isLocalWinner && currentStreak > 0)
                                  Text(
                                    '🔥 $currentStreak win streak',
                                    style: const TextStyle(
                                      color: Color(0xFFE65100),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (game.isMultiplayerMode)
                            Row(
                              children: [
                                const Icon(Icons.monetization_on,
                                    color: Colors.orange, size: 20),
                                const SizedBox(width: 4),
                                Text(
                                  isDraw
                                      ? "Score: $winnerScore"
                                      : "+ ${game.prizeCoins}",
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black),
                                ),
                              ],
                            )
                          else
                            Text(
                              "Score: $winnerScore",
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Loser (2nd Place Row)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.arcadeCardSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          // Silver Medal Icon
                          const Text("🥈", style: TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),

                          // Avatar + Add Buddy Button (if opponent)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AvatarWidget(
                                username: loserName,
                                profileImage: loserImg,
                                radius: 22,
                              ),
                              if (isLoserOpponent && !isLoserAlreadyBuddy)
                                _buildAddBuddyBadge(),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              loserName,
                              style: const TextStyle(
                                  fontSize: 17,
                                  color: AppColors.arcadeText),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            isDraw ? "Score: $loserScore" : "Left",
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.arcadeTextMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (game.isMultiplayerMode)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.arcadeCardSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.arcadeCardBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildRewardRow(
                              Icons.monetization_on_rounded,
                              'COINS',
                              isLocalWinner
                                  ? '+${game.prizeCoins}'
                                  : '-${game.entryFee}',
                              isLocalWinner
                                  ? AppColors.arcadeGreen
                                  : AppColors.arcadeRed,
                            ),
                            const SizedBox(height: 10),
                            _buildRewardRow(
                              Icons.bolt_rounded,
                              'XP',
                              isLocalWinner ? '+30' : '+0',
                              AppColors.arcadeBlueMid,
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.arcadeCardSoft,
                          borderRadius: BorderRadius.circular(16),
                          border:
                              Border.all(color: AppColors.arcadeCardBorder),
                        ),
                        child: const Text(
                          'Offline match — coins and XP unchanged',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.arcadeTextMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),

                    // Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        BounceInUp(
                          duration: const Duration(milliseconds: 600),
                          child: SizedBox(
                            width: 122,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.goldStart,
                                foregroundColor: AppColors.arcadeText,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(
                                      color: Colors.white, width: 2),
                                ),
                              ),
                              onPressed: widget.game.requestRematch,
                              child: const Text(
                                'REMATCH',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 122,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.cyanGlow,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: Colors.white, width: 2),
                              ),
                            ),
                            onPressed: _navigateHome,
                            child: const Text(
                              'MENU',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddBuddyBadge() {
    return Positioned(
      top: -3,
      right: -3,
      child: GestureDetector(
        onTap: _buddyRequestSent
            ? null
            : () {
                widget.game.sendBuddyRequest();
                setState(() {
                  _buddyRequestSent = true;
                });
              },
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: _buddyRequestSent
                ? const Color(0xFF388E3C)
                : const Color(0xFF00C853),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 4,
              ),
            ],
          ),
          child: Icon(
            _buddyRequestSent ? Icons.check : Icons.add,
            color: Colors.white,
            size: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildRewardRow(
      IconData icon, String label, String value, Color valueColor) {
    return Row(
      children: [
        Icon(icon, color: AppColors.goldStart, size: 21),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.arcadeText,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildLevelUpOverlay(int level) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              color: Colors.black.withValues(alpha: 0.48),
            ),
          ),
          Center(
            child: Container(
              width: 320,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              decoration: BoxDecoration(
                color: AppColors.arcadeCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white, width: 3),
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.arcadeRed,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      'LEVEL UP!',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: 112,
                    height: 112,
                    decoration: const BoxDecoration(
                      color: AppColors.goldStart,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 94,
                      height: 94,
                      decoration: const BoxDecoration(
                        color: AppColors.arcadeCard,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$level',
                        style: GoogleFonts.outfit(
                          color: AppColors.arcadeText,
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Keep leveling up!',
                    style: GoogleFonts.outfit(
                      color: AppColors.arcadeTextMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.arcadeCardSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.arcadeCardBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.monetization_on_rounded,
                          color: AppColors.goldStart,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Reward',
                          style: TextStyle(
                            color: AppColors.arcadeText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '+2000 coins',
                          style: GoogleFonts.outfit(
                            color: AppColors.arcadeGreen,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _navigateHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldStart,
                        foregroundColor: AppColors.arcadeText,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                              color: Colors.white, width: 2),
                        ),
                      ),
                      child: Text(
                        'AWESOME!',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

}
