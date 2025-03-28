import 'package:flutter/material.dart';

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
    // Get screen size
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      width: double.infinity,
      height: screenHeight * 0.1, // 10% of the screen height
      padding: EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[900]!, Colors.blue[700]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(20), // Static border radius
        ),
        border: Border.all(color: Colors.yellow, width: 2),
      ),
      child: Row(
        children: [
          // Profile Picture with Border and Globe Icon
          // Profile Picture with Border and Globe Icon
          GestureDetector(
            onTap: () {
              // Navigate to User Profile Screen on tap
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => UserProfileScreen(
                          username: username,
                          level: level,
                          coins: coins,
                          diamonds: diamonds,
                        )),
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Yellow Border
                Container(
                  width: screenWidth * 0.12,
                  height: screenWidth * 0.13,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.yellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                // Black Border
                Container(
                  width: screenWidth * 0.115,
                  height: screenWidth * 0.125,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                // Inner White Rectangle
                Container(
                  width: screenWidth * 0.11,
                  height: screenWidth * 0.12,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.person,
                      size: screenWidth * 0.07, color: Colors.grey),
                ),
                // Globe Icon
                Positioned(
                  right: -4,
                  top: -4,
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
          SizedBox(width: 12),
          // Username and Level
          Expanded(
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
                SizedBox(height: 6),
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
                  ],
                ),
              ],
            ),
          ),
          // Coins Section
          Row(
            children: [
              SizedBox(width: 4),
              Text(
                coins.toString(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.add, color: Colors.white, size: 20),
            ],
          ),
          SizedBox(width: 16),
          // Diamonds Section
          Row(
            children: [
              SizedBox(width: 4),
              Text(
                diamonds.toString(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.add, color: Colors.white, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}
