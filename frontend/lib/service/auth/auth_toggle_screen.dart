import 'package:flutter/material.dart';

import '../../screens/login_screen.dart';
import '../../screens/main_menu.dart';
import '../../screens/register_screen.dart';
import '../../service/auth/auth_service.dart';

class AuthToggleScreen extends StatefulWidget {
  @override
  _AuthToggleScreenState createState() => _AuthToggleScreenState();
}

class _AuthToggleScreenState extends State<AuthToggleScreen> {
  bool showLogin = true;
  bool isLoading = true;
  final AuthService authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  Future<void> _checkToken() async {
    try {
      final token = await authService.getToken();
      if (token != null && token.isNotEmpty) {
        bool isValidToken = await authService.verifyToken(token);
        if (isValidToken) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => MainMenu()),
          );
        } else {
          _showSnackBar("Session expired. Please log in again.");
          await authService.logout();
        }
      } else {
        _showSnackBar("No token found. Please log in.");
      }
    } catch (e) {
      print(e);
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showSnackBar(String message) {
    try {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      print(e);
    }
  }

  void toggle() {
    try {
      setState(() {
        showLogin = !showLogin;
      });
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //sappBar: AppBar(title: Text(showLogin ? 'Login' : 'Register')),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Center(
              child: showLogin
                  ? LoginScreen(onToggle: toggle)
                  : RegisterScreen(onToggle: toggle),
            ),
    );
  }
}
