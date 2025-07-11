import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../component/audio_helper.dart';
import '../component/gradient_background.dart';
import '../data/menu_navigation.dart';
import '../models/menu_item.dart';
import '../provider/player_provider.dart';
import '../widgets/header_section.dart';
import '../widgets/menu_card.dart' show MenuCard;

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlayerData();
  }

  Future<void> _loadPlayerData() async {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
/*
    // If player is already loaded (from previous screen)
    if (playerProvider.currentPlayer != null) {
      setState(() => _isLoading = false);
      return;
    }
*/
    // Otherwise load from shared preferences
    await playerProvider.loadPlayer();
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    /* if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Loading player data..."),
            ],
          ),
        ),
      );
    }
*/
    final player = Provider.of<PlayerProvider>(context).currentPlayer;
    final screenSize = MediaQuery.of(context).size;

    return SafeArea(
      child: Scaffold(
        body: GradientBackground(
          centerColors: [Colors.white],
          cornerColors: [Colors.blue.shade600, Colors.blue.shade800],
          child: Center(
            child: Container(
              width: screenSize.width,
              height: double.infinity,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    HeaderSection(
                        /*   username: player?.username ?? 'Guest',
                      level: player?.level ?? 1,
                      coins: player?.coins ?? 0,
                      diamonds: player?.diamonds ?? 0,
                      profileImage: player?.profileImage ?? '',
                  */
                        ),
                    Image.asset(
                      'assets/images/logo2.png',
                      height: 270,
                      width: 260,
                      color: Colors.blue.shade900,
                    ),
                    Container(
                      width: 340,
                      height: 370,
                      color: Colors.white10,
                      child: ListView(
                        physics: const NeverScrollableScrollPhysics(),
                        children: menuData.map((item) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: SizedBox(
                              height: 75,
                              child: MenuCard(
                                icon: item.icon,
                                title: item.title,
                                subtitle: item.subtitle,
                                backgroundColor: item.color,
                                onTap: () {
                                  AudioHelper.playLineTapSound(true);
                                  if (player != null) {
                                    MenuNavigationHandler(context,
                                            player: player)
                                        .navigate(item.title);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Please login again'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                    // Optional: Navigate back to auth screen
                                    // Navigator.pushReplacement(
                                    //   context,
                                    //   MaterialPageRoute(builder: (_) => AuthScreen()),
                                    // );
                                  }
                                },
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const Gap(10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
