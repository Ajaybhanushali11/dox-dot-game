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
    final player = Provider.of<PlayerProvider>(context).currentPlayer;
    final game =
     DotsAndBoxesGame(
      onUpdateUI: () => {setState(() {})},
      isComputerMode: true,
      isPassAndPlayMode: false,
      isMultiplayerMode: false,
      player1:player, context: context,
    );

    return SharedGameScreen(
      game: game,
     // player: player,
    );
  }
}
