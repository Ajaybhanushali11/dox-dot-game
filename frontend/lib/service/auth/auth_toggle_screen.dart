import 'package:flutter/material.dart';

import '../../component/animated_navigator.dart';
import '../../models/player.dart';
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
          final Player? player = await authService.getPlayer();
          if (player != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              AnimatedNavigator.navigateWithFadeAndSlide(
                  context,
                  MainMenu(
                   //m player: player,
                  ));
            });
          }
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

/*
  void onLoginSuccess() {
    AnimatedNavigator.navigateWithFadeAndSlide(context, MainMenu());
  }
*/
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      //sappBar: AppBar(title: Text(showLogin ? 'Login' : 'Register')),
      body: /*isLoading
          ? LoadingScreen()
          : Container(
              color: Colors.transparent,
              child: Center(
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: 500),
                  child: */

          showLogin
              ? LoginScreen(onToggle: toggle)
              : RegisterScreen(onToggle: toggle),
    );
    /*    ),
            ),
    );*/
  }
}
