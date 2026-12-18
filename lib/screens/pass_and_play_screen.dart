import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import 'shared_game_screen.dart';

class PassAndPlayScreen extends StatefulWidget {
  final Player player1;
  final Player player2;
  final int gridSize;
  final Color player1LineColor;
  final Color player2LineColor;
  final bool? initialTurn;
  const PassAndPlayScreen({
    super.key,
    required this.player1,
    required this.player2,
    this.gridSize = 5,
    this.player1LineColor = Colors.green,
    this.player2LineColor = Colors.red,
    this.initialTurn,
  });

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  late final DotsAndBoxesGame _game;

  @override
  void initState() {
    super.initState();
    _game = DotsAndBoxesGame(
      onUpdateUI: () {
        if (mounted) setState(() {});
      },
      isComputerMode: false,
      isPassAndPlayMode: true,
      isMultiplayerMode: false,
      context: context,
      player1: widget.player1,
      player2: widget.player2,
      localLineColor: widget.player1LineColor,
      opponentLineColor: widget.player2LineColor,
      gridSize: widget.gridSize,
      initialTurn: widget.initialTurn,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SharedGameScreen(
      game: _game,
      showFloatingMenu: true,
      isGradientBackground: true,
    );
  }
}
