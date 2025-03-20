import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
  
class ScoreOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;

  const ScoreOverlay(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 10,
      left: 10,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Text(
              game.isComputerMode
                  ? "Player: ${game.scorePlayer}" // ✅ Computer Mode
                  : "Player 1: ${game.scorePlayer}", // ✅ Pass-and-Play Mode
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: game.isPlayer1Turn
                    ? Colors.blue
                    : Colors.white, // ✅ Highlight Turn
              ),
            ),
            Text(
              game.isComputerMode
                  ? "Computer: ${game.scoreComputer}" // ✅ Computer Mode
                  : "Player 2: ${game.scoreComputer}", // ✅ Pass-and-Play Mode
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: game.isPlayer1Turn
                    ? Colors.white
                    : Colors.red, // ✅ Highlight Turn
              ),
            ),
          ],
        ),
      ),
    );
  }
}
