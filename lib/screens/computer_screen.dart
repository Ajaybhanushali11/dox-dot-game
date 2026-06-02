import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/dot_and_box_game.dart';
import '../provider/player_provider.dart';
import 'shared_game_screen.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;
//final Player player;
  const ComputerScreen({
    super.key,
    required this.isComputerMode,
    //required this.player,
  });

  @override
  State<ComputerScreen> createState() => _ComputerScreenState();
}

class _ComputerScreenState extends State<ComputerScreen> {
  @override
  Widget build(BuildContext context) {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final player = playerProvider.currentPlayer;

    if (player == null) {
      return Scaffold(
        body: Center(
          child: Text('Please login to play computer mode'),
        ),
      );
    }

    final game = DotsAndBoxesGame(
      onUpdateUI: () => setState(() {}),
      isComputerMode: true,
      isPassAndPlayMode: false,
      isMultiplayerMode: false,
      context: context,
      player1: player,
      player2: null, // Computer doesn't need player2
      localLineColor: Colors.green,
      opponentLineColor: Colors.red,
    );

    return SharedGameScreen(
      game: game,
      // player: player,
    );
  }
}
