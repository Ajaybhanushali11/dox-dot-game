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
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  child: _buildPlayerBox(
                    context: context, //ye 12/7
                    username: player1Name,
                    imagePath: player1Image,
                    score: game.scorePlayer,
                    isActive: isPlayer1Active,
                    activeColor: Colors.greenAccent,
                  ),
                ),
                _buildTurnText(isLocalTurn ? player1Name : player2Name),
                _buildPlayerBox(
                  context: context,
                  username: player2Name,
                  imagePath: player2Image,
                  score: game.scoreComputer,
                  isActive: !isPlayer2Active,
                  activeColor: Colors.redAccent,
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
  }) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              padding: EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive ? activeColor : Colors.transparent,
                  width: 2,
                ),
              ),
              child: GestureDetector(
                onTap: () {
                  AnimatedNavigator.navigateWithFadeAndSlide(
                      context,
                      PlayerProfileOverlay(
                        username: username,
                        name: '',
                        country: '',
                        coins: 200,
                        avatarUrl: '',
                        onClose: () {
                          Navigator.pop(context);
                        },
                      ));
                },
                child: CircleAvatar(
                  radius: 24,
                  backgroundImage: imagePath.isEmpty
                      ? AssetImage('assets/images/profile_pic.png')
                      : imagePath.startsWith('assets/')
                          ? AssetImage(imagePath) as ImageProvider
                          : FileImage(File(imagePath)),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 6),
        Text(
          username,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 4),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            "Score: $score",
            style: TextStyle(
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
