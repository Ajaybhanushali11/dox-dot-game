import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../component/confetti_overlay.dart';
import '../component/floating_menu.dart';
import '../component/gradient_background.dart';
import '../component/restart_overlay.dart';
import '../game/dot_and_box_game.dart';
import '../provider/player_provider.dart';
import '../ui/score_overlay.dart';

class SharedGameScreen extends StatefulWidget {
  final DotsAndBoxesGame game;
  final bool showFloatingMenu;
  final bool isGradientBackground;
  //final Player player;

  const SharedGameScreen({
    // required this.player,
    super.key,
    required this.game,
    this.showFloatingMenu = true,
    this.isGradientBackground = true,
  });

  @override
  State<SharedGameScreen> createState() => _SharedGameScreenState();
}

class _SharedGameScreenState extends State<SharedGameScreen> {
  late DotsAndBoxesGame game;
  @override
  void initState() {
    super.initState();
    game = widget.game;
    //  game.onUpdateUI = () => setState(() {});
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
    final playerProvider = Provider.of<PlayerProvider>(context);
    final player = playerProvider.currentPlayer;

    return Scaffold(
      backgroundColor: Colors.blue,
      body: Stack(
        children: [
          widget.isGradientBackground
              ? GradientBackground(
                  centerColors: [Colors.white],
                  cornerColors: [Colors.blue.shade700, Colors.blue.shade700],
                  child: buildGameArea(),
                )
              : buildGameArea(),

          /// Floating menu optional
          if (widget.showFloatingMenu)
            FloatingMenu(
              onRestart: restartGame,
              onBack: goBack,
            ),
        ],
      ),
    );
  }

  Widget buildGameArea() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              GameWidget<DotsAndBoxesGame>(
                game: game,
                overlayBuilderMap: {
                  'scoreOverlay': (context, game) => ScoreOverlay(
                        game,
                      //  player:player,
                                            ),
                  'confettiWinnerOverlay': (context, DotsAndBoxesGame game) =>
                      Stack(
                        children: [
                          ConfettiWinnerOverlay(
                            game,
                            winnerText: game.winnerText,
                          ),
                        ],
                      ),
                  'restartOverlay': (context, game) => RestartOverlay(game),
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
