import 'package:flutter/material.dart';

import '../../screens/login_screen.dart';
import '../../screens/register_screen.dart';

class AuthToggleScreen extends StatefulWidget {
  const AuthToggleScreen({super.key});

  @override
  State<AuthToggleScreen> createState() => _AuthToggleScreenState();
}

class _AuthToggleScreenState extends State<AuthToggleScreen> {
  bool showLogin = true;

  void toggle() {
    setState(() {
      showLogin = !showLogin;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: showLogin
          ? LoginScreen(onToggle: toggle)
          : RegisterScreen(onToggle: toggle),
    );
  }
}
