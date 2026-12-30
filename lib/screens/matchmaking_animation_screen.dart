import 'dart:async';
import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../game/dot_and_box_game.dart';
import '../widgets/arcade_background.dart';
import 'shared_game_screen.dart';

class MatchmakingAnimationScreen extends StatefulWidget {
  final IO.Socket socket;
  final String roomId;

  const MatchmakingAnimationScreen({
    Key? key,
    required this.socket,
    required this.roomId,
  }) : super(key: key);

  @override
  _MatchmakingAnimationScreenState createState() =>
      _MatchmakingAnimationScreenState();
}

class _MatchmakingAnimationScreenState
    extends State<MatchmakingAnimationScreen> {
  bool _coinsSubmitted = false;

  @override
  void initState() {
    super.initState();
    _startAnimationSequence();
  }

  void _startAnimationSequence() async {
    // Wait a bit to show VS screen
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() {
        _coinsSubmitted = true;
      });
    }
    // Coins wait in air for 1 second
    await Future.delayed(const Duration(seconds: 1));
    // Another short delay for transition
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      final game = DotsAndBoxesGame(
        socket: widget.socket,
        roomId: widget.roomId,
        onUpdateUI: () {},
        isMultiplayerMode: true,
        isComputerMode: false,
        isPassAndPlayMode: false,
        context: context,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SharedGameScreen(
            game: game,
            showFloatingMenu: true,
            isGradientBackground: false,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade900,
      body: Stack(
          children: [
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FadeInLeft(
                    duration: const Duration(seconds: 1),
                    child: _avatar('You', true),
                  ),
                  const SizedBox(width: 40),
                  ZoomIn(
                    duration: const Duration(seconds: 1),
                    child: const Text('VS',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            fontStyle: FontStyle.italic)),
                  ),
                  const SizedBox(width: 40),
                  FadeInRight(
                    duration: const Duration(seconds: 1),
                    child: _avatar('Opponent', false),
                  ),
                ],
              ),
            ),
            // Coins animation
            if (_coinsSubmitted) ...[
              Positioned(
                left: MediaQuery.of(context).size.width / 2 - 80,
                top: MediaQuery.of(context).size.height / 2 + 50,
                child: FadeInUp(
                  duration: const Duration(seconds: 1),
                  child: const GoldCoinIcon(size: 50),
                ),
              ),
              Positioned(
                right: MediaQuery.of(context).size.width / 2 - 80,
                top: MediaQuery.of(context).size.height / 2 + 50,
                child: FadeInUp(
                  duration: const Duration(seconds: 1),
                  child: const GoldCoinIcon(size: 50),
                ),
              ),
            ]
          ],
        ),
    );
  }

  Widget _avatar(String label, bool isYou) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: isYou ? Colors.blueAccent : Colors.redAccent,
          child: Text(label[0],
              style: const TextStyle(color: Colors.white, fontSize: 32)),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 18)),
      ],
    );
  }
}
