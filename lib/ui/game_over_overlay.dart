import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';

class GameOverOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;
  GameOverOverlay(this.game);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AlertDialog(
        title: Text("Game Over"),
        content: Text(
            "Final Score:\nPlayer 1: ${game.scorePlayer}\nComputer: ${game.scoreComputer}"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              game.initializeGame();
            },
            child: Text("Play Again"),
          ),
        ],
      ),
    );
  }
}
