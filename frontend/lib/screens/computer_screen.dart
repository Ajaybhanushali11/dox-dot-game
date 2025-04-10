import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart'; // ✅ Import floating menu
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;

  const ComputerScreen({super.key, required this.isComputerMode});

  @override
  _ComputerScreenState createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  late DotsAndBoxesGame game;

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {});
    }, isComputerMode: true);
  }

  void restartGame() {
    game.initializeGame();
    game.overlays.remove('confettiWinnerOverlay');
    game.overlays.remove('restartOverlay');
  }

  void goBack() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Stack(
        children: [
          GradientBackground(
            centerColors: [Colors.white],
            cornerColors: [Colors.blue.shade700, Colors.blue.shade700],
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      GameWidget<DotsAndBoxesGame>(
                        game: game,
                        overlayBuilderMap: {
                          'scoreOverlay': (context, game) => ScoreOverlay(game),
                          'confettiWinnerOverlay': (context, game) => Stack(
                                children: [
                                  ConfettiWinnerOverlay(
                                    game,
                                    winnerText: game
                                        .winnerText, //m winnerText: game.winnerText,

                                    //  key: ValueKey(game.winnerText),
                                  ),
                                  //  WinnerOverlay(winnerText: game.winnerText),
                                ],
                              ),
                          'restartOverlay': (context, game) =>
                              RestartOverlay(game), // ✅ Add this

                          //  'confetti': (context, game) =>
                          //    ConfettiWinnerOverlay(game), // ✅ Add this
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// ✅ Floating Menu Imported
          FloatingMenu(
            onRestart: restartGame,
            onBack: goBack,
          ),
        ],
      ),
    );
  }
}
