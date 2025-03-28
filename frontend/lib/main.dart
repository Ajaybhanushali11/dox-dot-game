import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/main_menu.dart';
import 'service/auth/auth_toggle_screen.dart';

void main() async {
  print('Starting app...');
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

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
/*
class OrientationTestPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Orientation Test"),
      ),
      body: OrientationBuilder(
        builder: (context, orientation) {
          // Checking orientation and printing to console
          if (orientation == Orientation.portrait) {
            print("Portrait Mode");
          } else {
            print("Landscape Mode");
          }

          String orientationText = orientation == Orientation.portrait
              ? "Portrait Mode"
              : "Landscape Mode";

          return Center(
            child: Text(
              "Current Orientation: $orientationText",
              style: TextStyle(fontSize: 24),
            ),
          );
        },
      ),
    );
  }
}
*/
