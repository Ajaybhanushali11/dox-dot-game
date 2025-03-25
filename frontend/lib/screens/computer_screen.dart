import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../component/ripple_effect.dart';
import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;

  const ComputerScreen({super.key, required this.isComputerMode});

  @override
  _ComputerScreenState createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  late DotsAndBoxesGame game; // ✅ Game instance

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {}); // ✅ UI update for overlay
    }, isComputerMode: widget.isComputerMode);
  }

  void startGame() {
    (); // ✅ Ripple on Start
    game.initializeGame(); // ✅ Start game logic
  }

  void restartGame() {
    RestartEffect(); // ✅ Ripple on Restart
    game.initializeGame(); // ✅ Restart game logic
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
                  onPressed: startGame,
                  child: Text('Start Game'),
                ),
                ElevatedButton(
                  onPressed: restartGame,
                  child: Text('Restart Game'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
