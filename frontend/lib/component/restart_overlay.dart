import 'dart:ui'; // 🔥 Blur effect ke liye

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../game/dot_and_box_game.dart';

class RestartOverlay extends StatelessWidget {
  final DotsAndBoxesGame game;

  const RestartOverlay(this.game, {Key? key,}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent, // ✅ Background Transparent Rakho
      child: Stack(
        children: [
          // 🔥 Blur Effect for Glassmorphism
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), // Blur Intensity
            child: Container(
              color: Colors.black.withOpacity(0.3), // ✅ Semi-transparent layer
            ),
          ),

          // 🎯 Game Over + Restart Button
          Center(
            child: FadeInDown(
              duration: const Duration(milliseconds: 500),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2), // ✅ Glass Effect
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.3)), // Glass Border
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "🎉 Game Over! 🎉",
                      style: GoogleFonts.poppins(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // 🎯 Stylish Restart Button
                    BounceInUp(
                      duration: const Duration(milliseconds: 600),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 15),
                          backgroundColor:
                              Colors.blue.shade400, // 💙 Stylish color
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          game.overlays
                              .remove('restartOverlay'); // ✅ Hide overlay
                          game.initializeGame(); // ✅ Restart game
                        },
                        child: Text(
                          "🔄 Restart Game",
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
