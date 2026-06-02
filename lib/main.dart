import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'provider/player_provider.dart';
import 'screens/loading_screen.dart';
import 'screens/main_menu.dart';
import 'theme/app_theme.dart';

void main() async {
  print('Starting app...');
  WidgetsFlutterBinding.ensureInitialized();

  const bool isDevelopmentMode = true;

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString('token');

  print('Token at app start: $token');
  print('Showing ${token != null ? 'main menu' : 'login screen'}');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<PlayerProvider>(create: (_) => PlayerProvider()),
      ],
      child: MyApp(
        isLoggedIn: token != null,
        isDevelopmentMode: isDevelopmentMode,
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  final bool isDevelopmentMode;

  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.isDevelopmentMode,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: widget.isDevelopmentMode,
      title: 'Dots and Boxes',
      theme: AppTheme.darkTheme,
      builder: (context, child) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        );
      },
      home: widget.isLoggedIn ? const MainMenu() : LoadingScreen(),
    );
  }
}
