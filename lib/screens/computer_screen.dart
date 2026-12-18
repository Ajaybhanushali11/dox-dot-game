import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/dot_and_box_game.dart';
import '../provider/player_provider.dart';
import 'shared_game_screen.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;
  final int gridSize;
//final Player player;
  const ComputerScreen({
    super.key,
    required this.isComputerMode,
    this.gridSize = 5,
    //required this.player,
  });

  @override
  State<ComputerScreen> createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  DotsAndBoxesGame? _game;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_game == null) {
      final playerProvider =
          Provider.of<PlayerProvider>(context, listen: false);
      final player = playerProvider.currentPlayer;
      if (player != null) {
        _game = DotsAndBoxesGame(
          onUpdateUI: () {
            if (mounted) setState(() {});
          },
          isComputerMode: widget.isComputerMode,
          isPassAndPlayMode: false,
          isMultiplayerMode: false,
          context: context,
          player1: player,
          player2: null, // Computer doesn't need player2
          localLineColor: Colors.green,
          opponentLineColor: Colors.red,
          gridSize: widget.gridSize,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_game == null) {
      return Scaffold(
        body: Center(
          child: Text('Please login to play computer mode'),
        ),
      );
    }

    return SharedGameScreen(
      game: _game!,
    );
  }
}
