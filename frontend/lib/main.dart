import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

//import 'audio/audio_manager.dart';
import 'screens/loading_screen.dart';

void main() async {
  print('Starting app...');
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  final prefs = await SharedPreferences.getInstance();
  String? token = prefs.getString('token'); // Token ko check karte hain

  //bool isFirstTime = prefs.getBool('isFirstTime') ?? true; // Pehli baar check

  // Token ko print karenge
  print('Token at app start: $token');
  // await AudioManager.initialize();
  // AudioManager.startBackgroundMusic(); // Start background music globally

  print('Showing ${token != null ? 'main menu' : 'login screen'}');
  runApp(MyApp(
      isLoggedIn: token !=
          null)); // Agar token hai to main menu dikhao, nahi to login screen
  // FlutterNativeSplash.remove();
}

class MyApp extends StatefulWidget {
  final bool isLoggedIn;

  const MyApp({Key? key, required this.isLoggedIn}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // bool isPlayer1Turn = true; // Initially player 1's turn

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Flutter App',
        theme: ThemeData(
          primarySwatch: Colors.blue,
        ),
        home: LoadingScreen()); //SplashScreen(),
    /* isLoggedIn
          ? MainMenu()
          : AuthToggleScreen(), */ // Direct main menu agar token available ho
  }
}
/*
class OrientationTestPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {m
    return Scaffold(
      appBar: AppBar(
        title: Text("Orientation Test"),
      ),
      body: OrientationBuilder(
        builder: (context, orientation) {
          // Checking orientation and pr
          //inting to console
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
            ),         );
        },
      ),
    );
  }
}
*/
