import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart';
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class PassAndPlayScreen extends StatefulWidget {
  const PassAndPlayScreen({super.key, required bool isComputerMode});

  @override
  _PassAndPlayScreenState createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  late DotsAndBoxesGame game;

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {});
    }, isComputerMode: false);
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
                                    winnerText: game.winnerText,
                                    //winnerText,
                                  ),
                                  // WinnerOverlay(winnerText: game.winnerText),
                                ],
                              ),
                          'restartOverlay': (context, game) =>
                              RestartOverlay(game),
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// ✅ Floating Menu Added
          FloatingMenu(
            onRestart: restartGame,
            onBack: goBack,
          ),
        ],
      ),
    );
  }
}
