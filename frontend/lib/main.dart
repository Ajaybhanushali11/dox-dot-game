import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'component/my_bottom_nav_bar.dart';
import 'game_provider/game_provider.dart';
import 'game_provider/main_screen_provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => GameProvider()),
        ChangeNotifierProvider(create: (context) => MainScreenNotifier()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: MyBottomNavBar(),
    );
  }
}
