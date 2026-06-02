import 'dart:ui';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../game/dot_and_box_game.dart';
import '../screens/main_menu.dart';

class RestartOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;

  const RestartOverlay(
    this.game, {
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Determine winner
    bool p1Wins = game.p1WonByTimeout != null
        ? game.p1WonByTimeout!
        : game.scorePlayer > game.scoreComputer;
    bool isDraw = game.p1WonByTimeout != null
        ? false
        : game.scorePlayer == game.scoreComputer;

    String p1Name = game.player1?.username ?? "Player 1";
    String p1Img = game.player1?.profileImage ?? 'assets/images/default_avatar.png';
    int p1Score = game.scorePlayer;

    String p2Name = game.isComputerMode ? "Computer" : (game.player2?.username ?? "Player 2");
    String p2Img = game.isComputerMode ? "assets/images/computer_avatar.png" : (game.player2?.profileImage ?? 'assets/images/default_avatar.png');
    int p2Score = game.scoreComputer;

    String winnerName = isDraw ? "Draw" : (p1Wins ? p1Name : p2Name);
    String winnerImg = p1Wins ? p1Img : p2Img;
    int winnerScore = p1Wins ? p1Score : p2Score;
    
    String loserName = p1Wins ? p2Name : p1Name;
    String loserImg = p1Wins ? p2Img : p1Img;
    int loserScore = p1Wins ? p2Score : p1Score;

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
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0), // Deep flat blue
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFFCA28), width: 3), // Yellow border
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 5)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D47A1), // Slightly darker blue inside
                        border: Border.all(color: const Color(0xFFFFCA28), width: 2),
                        borderRadius: BorderRadius.circular(12), // Less circular, more professional
                      ),
                      child: Text(
                        isDraw ? "IT'S A DRAW!" : "CONGRATULATIONS!",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.bungee(
                          fontSize: 22,
                          color: const Color(0xFFFFEB3B),
                          shadows: const [Shadow(color: Colors.black, blurRadius: 4, offset: Offset(2, 2))],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 1st Place
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE082), // Light beige/yellow
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.grey.shade300,
                                backgroundImage: AssetImage(winnerImg),
                                child: winnerImg.contains('default') ? const Icon(Icons.person, color: Colors.white, size: 30) : null,
                              ),
                              Positioned(
                                top: -8,
                                left: -8,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.orange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.star, color: Colors.white, size: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              winnerName,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (game.isMultiplayerMode)
                            Row(
                              children: [
                                const Icon(Icons.monetization_on, color: Colors.orange, size: 22),
                                const SizedBox(width: 6),
                                Text(
                                  isDraw ? "Score: $winnerScore" : "+ 190",
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                                ),
                              ],
                            )
                          else
                            Text(
                              "Score: $winnerScore",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Loser (2nd place)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A2A5E), // Very dark blue for loser box
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: AssetImage(loserImg),
                            child: loserImg.contains('default') ? const Icon(Icons.person, color: Colors.white, size: 30) : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              loserName,
                              style: const TextStyle(fontSize: 18, color: Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            isDraw ? "Score: $loserScore" : "Left",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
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
                        _buildIconButton(Icons.volume_up, const Color(0xFF039BE5)), // Blue
                        BounceInUp(
                          duration: const Duration(milliseconds: 600),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                              backgroundColor: const Color(0xFF00897B), // Teal
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12), // Match the banner border radius
                                side: const BorderSide(color: Color(0xFFFFCA28), width: 2),
                              ),
                            ),
                            onPressed: () {
                              game.overlays.remove('restartOverlay');
                              if (game.isMultiplayerMode) {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(builder: (_) => const MainMenu()),
                                  (route) => false,
                                );
                              } else {
                                game.initializeGame();
                              }
                            },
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
                        _buildIconButton(Icons.share, const Color(0xFFFF9800)), // Orange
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

  Widget _buildStatIcon(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFFFFCA28), size: 32),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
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
