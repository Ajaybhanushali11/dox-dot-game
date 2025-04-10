import 'package:flutter/material.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../screens/user_profile_screen.dart';

class HeaderSection extends StatelessWidget {
  final String username;
  final String level;
  final int coins;
  final int diamonds;

  const HeaderSection({
    Key? key,
    required this.username,
    required this.level,
    required this.coins,
    required this.diamonds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      width: double.infinity,
      height: screenHeight * 0.12,
      padding: EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[900]!, Colors.blue[600]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(20),
        ),
        border: Border.all(color: Colors.yellow, width: 2),
        boxShadow: [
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
                  UserProfileScreen(
                    username: username,
                    level: level,
                    coins: coins,
                    diamonds: diamonds,
                    profileImage: 'assets/images/profile_pic.png',
                  ));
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
                // Profile Icon
                Container(
                  width: screenWidth * 0.13,
                  height: screenWidth * 0.13,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.person,
                      size: screenWidth * 0.08, color: Colors.grey),
                ),
                // Green Globe Icon (Online Status)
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

          // Username & Level Section
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    username,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: screenWidth * 0.05,
                        height: screenWidth * 0.05,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.yellow,
                        ),
                        child: Center(
                          child: Text(
                            level,
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        "Level $level",
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Coins Section
          _buildCurrencySection(
              screenWidth, Icons.monetization_on, coins.toString()),

          SizedBox(width: 10),

          // Diamonds Section
          _buildCurrencySection(
              screenWidth, Icons.diamond, diamonds.toString()),
        ],
      ),
    );
  }

  // Currency UI (Coins & Diamonds)
  Widget _buildCurrencySection(
      double screenWidth, IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.yellow, size: screenWidth * 0.06),
        SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(width: 6),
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
