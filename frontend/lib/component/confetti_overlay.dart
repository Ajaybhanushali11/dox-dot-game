import 'dart:math';

import 'package:animate_do/animate_do.dart'; // 🔥 Animation Package
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../game/dot_and_box_game.dart';

class ConfettiWinnerOverlay extends StatefulWidget {
  final DotsAndBoxesGame game;
  final String winnerText;

  const ConfettiWinnerOverlay(
    this.game, {
    Key? key,
    required this.winnerText,
  }) : super(key: key);
  static bool isSoundEnabled = true; // Ensure this is true

  @override
  _ConfettiWinnerOverlayState createState() => _ConfettiWinnerOverlayState();
}

class _ConfettiWinnerOverlayState extends State<ConfettiWinnerOverlay> {
  late ConfettiController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ConfettiController(duration: const Duration(seconds: 2));
    _controller.play();

    // Play winner sound
    // ✅ Proper async call with delay

    // AudioHelper.playWinSound();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 🎉 Confetti Animation
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _controller,
            blastDirection: pi / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 20,
            maxBlastForce: 20,
            minBlastForce: 5,
            gravity: 0.1,
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConfettiWidget(
            confettiController: _controller,
            blastDirection: -pi / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 20,
            maxBlastForce: 20,
            minBlastForce: 5,
            gravity: 0.1,
          ),
        ),

        // 🎯 **Winner Text with Bounce Animation**
        Center(
          child: BounceInUp(
            duration: Duration(seconds: 1), // Animation Speed
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.transparent,
                //.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                widget.winnerText,
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                        blurRadius: 10,
                        color: Colors.black,
                        offset: Offset(2, 2)),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
