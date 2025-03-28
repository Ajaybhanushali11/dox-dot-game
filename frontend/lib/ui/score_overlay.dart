import 'dart:ui';

import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';

class ScoreOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;

  const ScoreOverlay(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    Color activeColor = game.isPlayer1Turn ? Colors.green : Colors.redAccent;
    String currentPlayer = game.isComputerMode
        ? (game.isPlayer1Turn ? "Player" : "Computer")
        : (game.isPlayer1Turn ? "Player 1" : "Player 2");

    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildScoreTile(
                  title: game.isComputerMode ? "👤 Player" : "👤 Player 1",
                  score: game.scorePlayer,
                  isActive: game.isPlayer1Turn,
                  activeColor: Colors.green,
                ),

                // 🟢 Small Turn Indicator
                _buildTurnIndicator(currentPlayer, activeColor),

                _buildScoreTile(
                  title: game.isComputerMode ? "🤖 Computer" : "👤 Player 2",
                  score: game.scoreComputer,
                  isActive: !game.isPlayer1Turn,
                  activeColor: Colors.redAccent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🟢 Small Turn Indicator Box
  Widget _buildTurnIndicator(String player, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        player,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildScoreTile({
    required String title,
    required int score,
    required bool isActive,
    required Color activeColor,
  }) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: EdgeInsets.symmetric(vertical: 5, horizontal: 10),
          decoration: BoxDecoration(
            color: isActive ? activeColor.withOpacity(0.7) : Colors.white24,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            "Score: $score",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
