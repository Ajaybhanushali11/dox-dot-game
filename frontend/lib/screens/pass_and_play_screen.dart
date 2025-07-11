import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import 'shared_game_screen.dart';

class PassAndPlayScreen extends StatefulWidget {
  final Player player;
  const PassAndPlayScreen({super.key, required this.player});

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  @override
  Widget build(BuildContext context) {
    final game = DotsAndBoxesGame(
      onUpdateUI: () => {
        setState(() {})},
      isComputerMode: false,
      isPassAndPlayMode: true,
      isMultiplayerMode: false, context: context,
    );

    return SharedGameScreen(
    //  player: widget.player,
      game: game,
      showFloatingMenu: true,
      isGradientBackground: true,
    );
  }
}
