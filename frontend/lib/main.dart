import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/main_menu.dart';
import 'service/auth/auth_service.dart';
import 'service/auth/auth_toggle_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedPreferences.getInstance();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: AuthChecker(), // Decide screen with AuthChecker
    );
  }
}

class AuthChecker extends StatefulWidget {
  const AuthChecker({Key? key}) : super(key: key);

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

/// 🟢 Token verify karne ke liye centralized function
class _AuthCheckerState extends State<AuthChecker> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkAuthStatus();
    });
  }

  Future<void> checkAuthStatus() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final isLoggedIn = await _authService.isLoggedIn();

      if (!mounted) return;

      setState(() {
        _isLoggedIn = isLoggedIn;
        _isLoading = false;
      });

      // ✅ Navigate based on login status
      if (isLoggedIn && mounted) {
        print('🚀 User is logged in, navigating to MainMenu...');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => MainMenu()),
            );
          }
        });
      } else {
        print('🔒 User not logged in, showing login screen...');
      }
    } catch (e) {
      if (!mounted) return;
      print('⚠️ Auth check error: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🟡 Show loading indicator or the appropriate screen
    return _isLoading
        ? Scaffold(body: Center(child: CircularProgressIndicator()))
        : _isLoggedIn
            ? MainMenu()
            : AuthToggleScreen();
  }
}
