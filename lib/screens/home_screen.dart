// lib/screens/home_screen.dart

import 'package:flutter/material.dart';

import '../models/player.dart';
import '../service/auth/auth_service.dart';
import 'main_menu.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Player? player;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadPlayer();
  }

  Future<void> loadPlayer() async {
    // Get the stored Player (or null if not logged in)
    final p = await AuthService().getPlayer();
    setState(() {
      player = p;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // While we're waiting for SharedPreferences:
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // If no player was found (not logged in):
    if (player == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in or register')),
      );
    }

    // Finally, pass the loaded Player into MainMenu:
    return Scaffold(
      body: Column(
        children: [
          MainMenu(),
        ],
      ),
    );
  }
}
