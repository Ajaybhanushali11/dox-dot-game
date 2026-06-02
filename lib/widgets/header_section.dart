import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../provider/player_provider.dart';
import '../screens/user_profile_screen.dart';

class HeaderSection extends StatelessWidget {
  const HeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final playerProvider = Provider.of<PlayerProvider>(context);
    final player = playerProvider.currentPlayer;

    return Container(
      width: double.infinity,
      height: screenHeight * 0.12,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[900]!, Colors.blue[600]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(20),
        ),
        border: Border.all(color: Colors.yellow, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 5,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Profile Picture with Click Event
          GestureDetector(
            onTap: () {
              AudioHelper.playLineTapSound(true);
              AnimatedNavigator.navigateWithFade(
                context,
                const UserProfileScreen(),
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Yellow Border
                Container(
                  width: screenWidth * 0.14,
                  height: screenWidth * 0.14,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.yellow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                // Black Border
                Container(
                  width: screenWidth * 0.135,
                  height: screenWidth * 0.135,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                // Profile Image
                Container(
                  width: screenWidth * 0.13,
                  height: screenWidth * 0.13,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(10),
                    image: DecorationImage(
                      fit: BoxFit.cover,
                      image: (player?.profileImage == null ||
                              player!.profileImage.isEmpty)
                          ? const AssetImage('assets/images/profile_pic.png')
                          : player.profileImage.startsWith('assets/')
                              ? AssetImage(player.profileImage)
                              : FileImage(File(player.profileImage))
                                  as ImageProvider,
                    ),
                  ),
                ),
                // Online Status
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: screenWidth * 0.045,
                    height: screenWidth * 0.045,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.greenAccent,
                      border: Border.all(color: Colors.yellow, width: 1),
                    ),
                    child: Icon(Icons.public,
                        size: screenWidth * 0.025, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          // Username & Level
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    player?.username ?? 'Guest',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: screenWidth * 0.05,
                        height: screenWidth * 0.05,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.yellow,
                        ),
                        child: Center(
                          child: Text(
                            player?.level.toString() ?? '1',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Level ${player?.level ?? 1}",
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Coins
          _buildCurrencySection(screenWidth, Icons.monetization_on,
              player?.coins.toString() ?? '0'),

          const SizedBox(width: 10),

          // Diamonds
          _buildCurrencySection(
              screenWidth, Icons.diamond, player?.diamonds.toString() ?? '0'),
        ],
      ),
    );
  }

  Widget _buildCurrencySection(
      double screenWidth, IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.yellow, size: screenWidth * 0.06),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            // TODO: Add Coin/Diamond Purchase Function
          },
          child: Icon(Icons.add, color: Colors.white, size: screenWidth * 0.05),
        ),
      ],
    );
  }
}
