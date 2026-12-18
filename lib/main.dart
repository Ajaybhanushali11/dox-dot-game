import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'provider/friends_provider.dart';
import 'provider/cosmetics_provider.dart';
import 'provider/player_provider.dart';
import 'screens/loading_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

import 'config/api_config.dart';
import 'service/socket_service.dart';

import 'widgets/global_game_invite_overlay.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  print('Starting app...');
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: ".env");
    print('Environment loaded: ${ApiConfig.baseUrl}');
  } catch (e) {
    print('Failed to load .env: $e');
  }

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
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<PlayerProvider>(create: (_) => PlayerProvider()),
        ChangeNotifierProvider<FriendsProvider>(
            create: (_) => FriendsProvider()),
        ChangeNotifierProvider<CosmeticsProvider>(
          create: (_) {
            final provider = CosmeticsProvider();
            provider.load();
            return provider;
          },
        ),
        ChangeNotifierProvider<SocketService>(
            create: (_) => SocketService()),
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
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          debugShowCheckedModeBanner: widget.isDevelopmentMode,
          title: 'Dots and Boxes',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,

          builder: (context, child) {
            return GlobalGameInviteOverlay(
              navigatorKey: rootNavigatorKey,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          home: const LoadingScreen(),
        );
      },
    );
  }
}
