import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/main_menu.dart';
import 'auth_toggle_screen.dart'; // Import AuthToggleScreen

class AuthCheck extends StatelessWidget {
  const AuthCheck({Key? key}) : super(key: key);

  // Function to check if the user has an authentication token
  Future<bool> _hasToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasToken(), // Check if the token is present
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // While checking for the token, show a loading indicator
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If token is found, navigate to the MainMenu, else navigate to AuthToggleScreen
        if (snapshot.hasData && snapshot.data == true) {
          print("it is a mainmenu");
          return MainMenu(); // Show MainMenu if token is available
        } else {
          print("it is a auth toggele");
          return AuthToggleScreen(); // Show AuthToggleScreen if no token
        }
      },
    );
  }
}
