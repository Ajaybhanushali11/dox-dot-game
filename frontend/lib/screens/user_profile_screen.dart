import 'dart:ui';

import 'package:flutter/material.dart';

import '../component/audio_helper.dart';
import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';

class UserProfileScreen extends StatelessWidget {
  final String username;
  final String level;
  final int coins;
  final int diamonds;
  final String profileImage;
  final AuthService authService = AuthService(); // Create an instance

  UserProfileScreen({
    Key? key,
    required this.username,
    required this.level,
    required this.coins,
    required this.diamonds,
    required this.profileImage,
  }) : super(key: key);
  final bool isPlayer1Turn =
      true; // You can modify this value based on the actual game state

  void handleLogout(BuildContext context) async {
    //AudioHelper.playLineTapSound(true);
    await authService.logout(); // Token ko remove karenge
    // Navigator ko use karke AuthToggleScreen pe redirect karenge
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AuthToggleScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("Profile", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
            onPressed: () {
              AudioHelper.playLineTapSound(true);
              Navigator.pop(context);
            },
            icon: Icon(
              Icons.arrow_back,
              color: Colors.white,
            )),
        actions: [
          IconButton(
              icon: Icon(Icons.logout, color: Colors.white),
              onPressed: () {
                AudioHelper.playLineTapSound(true);
                handleLogout(context);
              }),
        ],
      ),
      body: Stack(
        children: [
          /// **Background Gradient**
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade900, Colors.blue.shade500],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          /// **Glassmorphism Card**
          Positioned(
            top: MediaQuery.of(context).size.height * 0.15,
            left: 20,
            right: 20,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      /// **Profile Avatar**
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 47,
                          backgroundImage: AssetImage(profileImage),
                        ),
                      ),
                      SizedBox(height: 15),
                      Text(
                        username,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        "Level $level",
                        style: TextStyle(fontSize: 16, color: Colors.white70),
                      ),
                      SizedBox(height: 20),

                      /// **Coins & Diamonds**
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatCard(Icons.monetization_on, "Coins",
                              coins.toString(), Colors.amber),
                          _buildStatCard(Icons.diamond, "Diamonds",
                              diamonds.toString(), Colors.blueAccent),
                        ],
                      ),
                      SizedBox(height: 30),

                      /// **Edit Profile & Back Button**
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          /*  _buildButton(Icons.edit, "Edit Profile", Colors.green,
                              () {
                            // Edit Profile Functionality
                          }),*/
                          _buildButton(
                              Icons.arrow_back, "Back to Home", Colors.red, () {
                            AudioHelper.playLineTapSound(true);
                            Navigator.pop(context);
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// **Stat Card for Coins & Diamonds**
  Widget _buildStatCard(
      IconData icon, String label, String value, Color color) {
    return Container(
      width: 130,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          SizedBox(height: 5),
          Text(label, style: TextStyle(fontSize: 16, color: Colors.white70)),
          Text(
            value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// **Edit Profile & Back Button**
  Widget _buildButton(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label, style: TextStyle(fontSize: 14)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      ),
    );
  }
}
