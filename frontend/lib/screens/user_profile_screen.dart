import 'package:flutter/material.dart';

class UserProfileScreen extends StatelessWidget {
  final String username;
  final String level;
  final int coins;
  final int diamonds;

  const UserProfileScreen({
    Key? key,
    required this.username,
    required this.level,
    required this.coins,
    required this.diamonds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("$username's Profile"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.blue,
              child: Icon(Icons.person, size: 60, color: Colors.white),
            ),
            SizedBox(height: 20),
            Text("Username: $username", style: TextStyle(fontSize: 18)),
            Text("Level: $level", style: TextStyle(fontSize: 18)),
            Text("Coins: $coins", style: TextStyle(fontSize: 18)),
            Text("Diamonds: $diamonds", style: TextStyle(fontSize: 18)),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Go back to previous screen
              },
              child: Text("Back to Home"),
            ),
          ],
        ),
      ),
    );
  }
}
