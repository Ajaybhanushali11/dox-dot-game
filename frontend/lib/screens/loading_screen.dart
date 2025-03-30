import 'package:flutter/material.dart';

import '../service/auth/auth_check.dart';
import '../service/auth/auth_service.dart'; // ✅ Import Auth Service
import 'main_menu.dart'; // ✅ Import Main Menu

class LoadingScreen extends StatefulWidget {
  @override
  _LoadingScreenState createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final AuthService authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(Duration(seconds: 2)); // ⏳ 2-second delay

    final token = await authService.getToken();
    final bool isValid = token != null && await authService.verifyToken(token);

    // Navigate to Main Menu or Login
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) =>
            isValid ? MainMenu() : AuthToggleScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.red,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            /*  Image.asset(
              'assets/logo.png', // 🕹 Your Game Logo
              width: 100,
              height: 100,
            ),*/
            Text(" thuis is loading", style: TextStyle(color: Colors.white)),
            SizedBox(height: 20),
            Text(
              "Loading...",
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            SizedBox(height: 20),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
            ),
          ],
        ),
      ),
    );
  }
}
