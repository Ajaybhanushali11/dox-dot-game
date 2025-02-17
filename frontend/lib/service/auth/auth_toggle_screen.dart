import 'package:flutter/material.dart';
import '../../screens/login_screen.dart';
import '../../screens/register_screen.dart';


class AuthToggleScreen extends StatefulWidget {
  @override
  _AuthToggleScreenState createState() => _AuthToggleScreenState();
}

class _AuthToggleScreenState extends State<AuthToggleScreen> {
  bool showLogin = true;

  void toggle() {
    setState(() {
      showLogin = !showLogin;  // This toggles between screens
      print("Toggle called. showLogin is now: $showLogin");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(showLogin ? 'Login' : 'Register'),
      ),
      body: Center(
        child: showLogin
            ? LoginScreen(onToggle: toggle)
            : RegisterScreen(onToggle: toggle),
      ),
    );
  }
}
