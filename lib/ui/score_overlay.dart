import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../component/animated_navigator.dart';
import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import '../screens/player_profile_overlay.dart';

class ScoreOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;

  const ScoreOverlay(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    final bool isComputerMode = game.isComputerMode;
    final Player player1 = game.player1!;
    final Player player2 = game.player2!;
    final bool isLocalTurn = game.isLocalPlayerTurn;

    final String player1Name = player1.username;
    final String player2Name = isComputerMode ? "Computer" : player2.username;

    final String player1Image = player1.profileImage;
    final String player2Image = isComputerMode
        ? 'assets/images/computer_avatar.png'
        : player2.profileImage;

    // player1 active है जब वही local player है
    final bool isPlayer1Active = isLocalTurn;
    final bool isPlayer2Active = !isLocalTurn;

    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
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
                    activeColor: Colors.greenAccent,
                    playerModel: player1,
                  ),
                ),
                _buildTurnText(isLocalTurn ? player1Name : player2Name),
                _buildPlayerBox(
                  context: context,
                  username: player2Name,
                  imagePath: player2Image,
                  score: game.scoreComputer,
                  isActive: isPlayer2Active,
                  activeColor: Colors.redAccent,
                  playerModel: player2,
                ),
              ],
            ),
          ),
        ),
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
  }) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (isActive)
              SizedBox(
                width: 56,
                height: 56,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(
                      "timer_${isActive}_${username}_${game.lines.length}"), // Reset animation when turn changes or a new line is drawn
                  tween: Tween<double>(begin: 1.0, end: 0.0),
                  duration: const Duration(seconds: 15), // 15 seconds per turn
                  onEnd: () {
                    if (isActive) {
                      game.handlePlayerTimeout(
                          isPlayer1: username == game.player1?.username);
                    }
                  },
                  builder: (context, value, child) {
                    return CircularProgressIndicator(
                      value: value,
                      strokeWidth: 4,
                      backgroundColor: Colors.transparent,
                      valueColor: AlwaysStoppedAnimation<Color>(
                          Color.lerp(Colors.red, activeColor, value)!),
                    );
                  },
                ),
              ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive
                      ? Colors.transparent
                      : Colors.transparent, // Replaced by progress indicator
                  width: 2,
                ),
              ),
              child: GestureDetector(
                onTap: () {
                  AnimatedNavigator.navigateWithFadeAndSlide(
                      context,
                      PlayerProfileOverlay(
                        username: username,
                        name: username,
                        country: 'Unknown',
                        coins: playerModel.coins,
                        diamonds: playerModel.diamonds,
                        avatarUrl: imagePath.isEmpty
                            ? 'assets/images/profile_pic.png'
                            : imagePath,
                        onClose: () {
                          Navigator.pop(context);
                        },
                      ));
                },
                child: CircleAvatar(
                  radius: 22,
                  backgroundImage: imagePath.isEmpty
                      ? const AssetImage('assets/images/profile_pic.png')
                      : imagePath.startsWith('assets/')
                          ? AssetImage(imagePath) as ImageProvider
                          : FileImage(File(imagePath)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          username,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            "Score: $score",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTurnText(String currentPlayerName) {
    return Column(
      children: [
        Icon(Icons.play_arrow_rounded, color: Colors.white70, size: 26),
        SizedBox(height: 4),
        Text(
          "Turn\n$currentPlayerName",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white60,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
