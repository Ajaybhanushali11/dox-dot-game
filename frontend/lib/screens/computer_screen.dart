import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;

  const ComputerScreen({super.key, required this.isComputerMode});

  @override
  _ComputerScreenState createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  late DotsAndBoxesGame game; // ✅ Declare once

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {}); // ✅ UI update for overlay
    }, isComputerMode: widget.isComputerMode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GameWidget<DotsAndBoxesGame>(
                  game: game,
                  overlayBuilderMap: {
                    'scoreOverlay':
                        (BuildContext context, DotsAndBoxesGame game) {
                      return ScoreOverlay(game);
                    },
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Text(
                  'Below the Game Grid',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      game.initializeGame(); // ✅ Restart the game properly
                    });
                  },
                  child: Text('Start Game'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
