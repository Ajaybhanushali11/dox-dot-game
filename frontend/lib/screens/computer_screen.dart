import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';

class ComputerScreen extends StatelessWidget {
  const ComputerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Computer Screen')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('This is a computer screen'),
            ElevatedButton(
              onPressed: () {
                // Navigate to DotsAndBoxesGame when button is pressed
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        GameWidget(game: DotsAndBoxesGame()), // The game screen
                  ),
                );
              },
              child: Text('Start Game'),
            ),
          ],
        ),
      ),
    );
  }
}
