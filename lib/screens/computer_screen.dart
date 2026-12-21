import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import '../provider/player_provider.dart';
import 'shared_game_screen.dart';

class ComputerScreen extends StatefulWidget {
  final bool isComputerMode;
  final int gridSize;
  final bool initialTurn;

  const ComputerScreen({
    super.key,
    required this.isComputerMode,
    this.gridSize = 5,
    this.initialTurn = true,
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
      final player = playerProvider.currentPlayer ??
          Player(
            id: 'local_player',
            username: 'Player 1',
            profileImage: 'assets/images/default_avatar.png',
            coins: 0,
            diamonds: 0,
            wins: 0,
            losses: 0,
            averageScore: 0,
            level: 1,
            xp: 0,
            totalScore: 0,
            gamesPlayed: 0,
            usernameSet: true,
          );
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
        initialTurn: widget.initialTurn,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SharedGameScreen(
      game: _game!,
    );
  }
}
