import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'game_provider/game_provider.dart';
import 'screens/main_menu.dart';

void main() {
  runApp(MultiProvider(
    providers: [ChangeNotifierProvider(create: (context) => GameProvider())],
    child: MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: MainMenu(),
    );
  }
}
