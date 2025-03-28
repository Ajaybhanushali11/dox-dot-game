import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart'
    show FaIcon, FontAwesomeIcons;

import '../component/gradient_background.dart';
import '../component/ripple_effect.dart';
import '../game/dot_and_box_game.dart';
import '../ui/score_overlay.dart';

class PassAndPlayScreen extends StatefulWidget {
  const PassAndPlayScreen({super.key});

  @override
  _PassAndPlayScreenState createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  late DotsAndBoxesGame game; // ✅ Game instance

  @override
  void initState() {
    super.initState();
    game = DotsAndBoxesGame(() {
      setState(() {}); // ✅ UI update for overlay
    }, isComputerMode: false); // ❌ No computer, Pass and Play mode
  }

  void startGame() {
    game.initializeGame(); // ✅ Start game logic
  }

  void restartGame() {
    RestartEffect(); // ✅ Ripple on Restart
    game.initializeGame(); // ✅ Restart game logic
  }

  void goHome() {
    Navigator.pop(context); // ✅ Go back to home screen
  }

  void toggleVolume() {
    // ✅ Implement volume toggle logic
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.blue,
        body: GradientBackground(
          centerColors: [
            Colors.white,
            //const Color.fromRGBO(100, 181, 246, 1)
          ], // Center Color
          cornerColors: [
            //  Colors.blue.shade800,
            // Colors.blue.shade800,
            Colors.blue.shade800,
            Colors.blue.shade800,
          ],
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    GameWidget<DotsAndBoxesGame>(
                      game: game,
                      overlayBuilderMap: {
                        'scoreOverlay':
                            (BuildContext context, DotsAndBoxesGame game) {
                          return ScoreOverlay(game);
                        },
                      },
                    ),
                  ],
                ),
              ),

              /// 🔥 Bottom UI with Home, Restart, and Volume
              Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                color: Colors.blue.shade600, // ✅ Background Color
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBottomButton(FontAwesomeIcons.home, "HOME", goHome),
                    _buildBottomButton(
                        FontAwesomeIcons.rotateRight, "RESTART", restartGame),
                    _buildBottomButton(
                        FontAwesomeIcons.volumeUp, "VOLUME", toggleVolume),
                  ],
                ),
              ),
            ],
          ),
        ));
  }

  Widget _buildBottomButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        IconButton(
          icon: FaIcon(icon, color: Colors.black, size: 28),
          onPressed: onTap,
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}
