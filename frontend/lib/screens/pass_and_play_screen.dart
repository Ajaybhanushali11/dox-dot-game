import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class PassAndPlayScreen extends StatefulWidget {
  const PassAndPlayScreen({super.key});

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  late DotsAndBoxesGame _game;

  @override
  void initState() {
    super.initState();
    _game = DotsAndBoxesGame(() {
      setState(() {}); // ✅ Ensures UI updates properly
    }, isComputerMode: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue, // 🎨 Background color (Can be dynamic)
      body: Column(
        children: [
          // ✅ Score Overlay ke liye Game Widget
          Expanded(
            child: Stack(
              children: [
                GameWidget<DotsAndBoxesGame>(
                  game: _game,
                  overlayBuilderMap: {
                    'scoreOverlay':
                        (BuildContext context, DotsAndBoxesGame game) {
                      return ScoreOverlay(game); // ✅ Ensure this updates score
                    },
                  },
                ),
              ],
            ),
          ),

          // ✅ Restart Button
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  _game.initializeGame(); // ✅ Restart properly
                });
              },
              child: const Text("Restart Game"),
            ),
          ),
        ],
      ),
    );
  }
}