import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/main_menu.dart';
import 'service/auth/auth_toggle_screen.dart'; 


void main() async {
  print('Starting app...');
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  String? token = prefs.getString('token'); // Token ko check karte hain

  // Token ko print karenge
  print('Token at app start: $token');

  print('Showing ${token != null ? 'main menu' : 'login screen'}');
  runApp(MyApp(
      isLoggedIn: token !=
          null)); // Agar token hai to main menu dikhao, nahi to login screen
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({Key? key, required this.isLoggedIn}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),

      home: isLoggedIn
          ? MainMenu()
          : AuthToggleScreen(), // Direct main menu agar token available ho
    );
  }
}
