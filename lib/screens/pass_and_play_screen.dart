import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import 'shared_game_screen.dart';

class PassAndPlayScreen extends StatefulWidget {
  final Player player1;
  final Player player2;
  const PassAndPlayScreen({super.key, required this.player1, required this.player2});

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  @override
  Widget build(BuildContext context) {
    final game = DotsAndBoxesGame(
      onUpdateUI: () => setState(() {}),
      isComputerMode: false,
      isPassAndPlayMode: true,
      isMultiplayerMode: false,
      context: context,
      player1: widget.player1,
      player2: widget.player2,
      localLineColor: Colors.green,
      opponentLineColor: Colors.red,
    );

    return SharedGameScreen(
      //  player: widget.player,
      game: game,
      showFloatingMenu: true,
      isGradientBackground: true,
    );
  }
}
