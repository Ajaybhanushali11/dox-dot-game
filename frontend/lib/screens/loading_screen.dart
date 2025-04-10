import 'package:flutter/material.dart';

import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';
import 'main_menu.dart';

class LoadingScreen extends StatefulWidget {
  @override
  _LoadingScreenState createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final AuthService authService = AuthService();
  bool isLoading = true; // ✅ Track loading status
  bool isPlayer1Turn = true; // Example: Track player's turn

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(Duration(seconds: 2)); // Simulate loading

    final token = await authService.getToken();
    final bool isValid = token != null && await authService.verifyToken(token);

    if (mounted) {
      setState(
          () => isLoading = false); // ✅ Stop loading when auth check completes
      _navigateToScreen(isValid);
    }
  }

  void _navigateToScreen(bool isValid) {
    //AudioHelper.playLineTapSound(true);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => isValid ? MainMenu() : AuthToggleScreen(),
      ),
    );
  }
  // Function to play tap sound when user taps anywhere on the screen
  //void _playTapSound() {
  //  AudioManager.playTapSoundFromTurn(true); // You can toggle this based on turn or state
  // }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        //   AudioHelper.playLineTapSound(true);
      },
      child: Scaffold(
        backgroundColor:
            Colors.white, // 🔹 Dark background to avoid white screen
        body: Center(
          child: isLoading
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      width: 300,
                      height: 300,
                    ),
                    SizedBox(height: 20),
                    Text("Loading...",
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                    SizedBox(height: 20),
                    CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.blue.shade900),
                      strokeWidth: 5,
                    ),
                  ],
                )
              : Container(), // ✅ Hide UI once check is done
        ),
      ),
    );
  }
}
