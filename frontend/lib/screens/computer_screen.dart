/*import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart'; // ✅ Import floating menu
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../component/winner_overlay.dart';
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
    }, isComputerMode: widget.isComputerMode);
  }

  void restartGame() {
    game.initializeGame();
    game.overlays.remove('confettiWinnerOverlay');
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
                                  ConfettiWinnerOverlay(game),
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
*/
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart';
import '../component/gradient_background.dart';
import '../component/hand_guide.dart';
import '../component/restart_overlay.dart';
import '../component/tutorial_helper.dart';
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
  bool showTutorial = false; // ✅ Show tutorial only first time

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {});
    }, isComputerMode: widget.isComputerMode);

    _checkFirstTime(); // ✅ Check if tutorial is needed
  }

  void _checkFirstTime() async {
    bool isFirstTime = await TutorialHelper.isFirstTimeComputerMode();
    if (isFirstTime) {
      setState(() {
        showTutorial = true;
      });
    }
  }

  void restartGame() {
    game.initializeGame();
    game.overlays.remove('confettiWinnerOverlay');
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
                                  ConfettiWinnerOverlay(game),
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

          /// ✅ Floating Menu
          FloatingMenu(
            onRestart: restartGame,
            onBack: goBack,
          ),

          /// ✅ Hand Guide Overlay (Only First Time)
          if (showTutorial)
            HandGuideOverlay(
              onTutorialComplete: () {
                setState(() {
                  showTutorial = false; // ✅ Hide hand guide after first use
                });
              },
            ),
        ],
      ),
    );
  }
}
