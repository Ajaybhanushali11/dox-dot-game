import 'dart:async';
import 'dart:ui';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../game/dot_and_box_game.dart';
import '../provider/friends_provider.dart';
import '../screens/main_menu.dart';
import '../widgets/avatar_widget.dart';

class RestartOverlay extends StatefulWidget {
  final DotsAndBoxesGame game;

  const RestartOverlay(
    this.game, {
    Key? key,
  }) : super(key: key);

  @override
  State<RestartOverlay> createState() => _RestartOverlayState();
}

class _RestartOverlayState extends State<RestartOverlay> {
  bool _buddyRequestSent = false;
  Timer? _autoNavigateTimer;

  @override
  void initState() {
    super.initState();
    // Auto-navigate to home/menu after 5 seconds
    _autoNavigateTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        _navigateHome();
      }
    });
  }

  @override
  void dispose() {
    _autoNavigateTimer?.cancel();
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
      titleColor = const Color(0xFFFFEB3B);
    } else if (isLocalWinner) {
      titleText = "YOU WIN!";
      titleColor = const Color(0xFFFFEB3B);
    } else {
      titleText = "YOU LOST!";
      titleColor = const Color(0xFFFF8A80);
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
                  color: const Color(0xFF1565C0), // Deep flat blue
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFFFFCA28),
                      width: 3), // Yellow border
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
                    // Top banner with Dynamic Outcome Text
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(
                            0xFF0D47A1), // Slightly darker blue inside
                        border: Border.all(
                            color: const Color(0xFFFFCA28), width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        titleText,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.bungee(
                          fontSize: 22,
                          color: titleColor,
                          shadows: const [
                            Shadow(
                                color: Colors.black,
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
                            child: Text(
                              winnerName,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (game.isMultiplayerMode)
                            Row(
                              children: [
                                const Icon(Icons.monetization_on,
                                    color: Colors.orange, size: 20),
                                const SizedBox(width: 4),
                                Text(
                                  isDraw ? "Score: $winnerScore" : "+ 190",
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
                        color: const Color(
                            0xFF0A2A5E), // Very dark blue for loser box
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
                                  fontSize: 17, color: Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            isDraw ? "Score: $loserScore" : "Left",
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Stats row (XP, Emojis, etc)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatIcon(Icons.military_tech, "+2"),
                        _buildStatIcon(Icons.star, "+30 XP"),
                        _buildStatIcon(Icons.thumb_up, "1"),
                        _buildStatIcon(Icons.thumb_down, "1"),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildIconButton(
                            Icons.volume_up, const Color(0xFF039BE5)), // Blue
                        BounceInUp(
                          duration: const Duration(milliseconds: 600),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 32, vertical: 12),
                              backgroundColor: const Color(0xFF00897B), // Teal
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                    color: Color(0xFFFFCA28), width: 2),
                              ),
                            ),
                            onPressed: _navigateHome,
                            child: Text(
                              game.isMultiplayerMode ? "Menu" : "Restart",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        _buildIconButton(
                            Icons.share, const Color(0xFFFF9800)), // Orange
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

  Widget _buildStatIcon(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFFFFCA28), size: 32),
        const SizedBox(height: 6),
        Text(label,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14)),
      ],
    );
  }

  Widget _buildIconButton(IconData icon, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(2), // slight padding for border
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFFFCA28), width: 2),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 24),
        constraints: const BoxConstraints(),
        padding: const EdgeInsets.all(8),
        onPressed: () {},
      ),
    );
  }
}
