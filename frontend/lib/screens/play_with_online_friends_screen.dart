/*// lib/screens/play_online_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game_provider/game_provider.dart';
import 'carousel_screen.dart'; // Assuming CarouselScreen is a separate widget

class PlayWithOnlineFriendsScreen extends StatelessWidget {
  const PlayWithOnlineFriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Accessing the GameProvider to get the game items
    final gameProvider = Provider.of<GameProvider>(context);

    // Convert the gameItems to List<Map<String, String>> for the CarouselScreen
    List<Map<String, String>> carouselItems =
        gameProvider.gameItems.map((game) {
      return {
        'title': game.title,
        'prize': game.prize,
        'players': game.players,
        'entryFee': game.entryFee,
        'color': game.color,
      };
    }).toList();

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        body: Column(
          children: [
            // Header Section
            // Add your header widget here (like HeaderSection)
            Expanded(
              child: CarouselScreen(
                carouselItems: carouselItems,
                // Pass the correct data to CarouselScreen
              ),
            ),
          ],
        ),
      ),
    );
  }
}
*/
import 'package:flutter/material.dart';

class PlayWithOnlineFriendsScreen extends StatelessWidget {
  const PlayWithOnlineFriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Play With Online Friends Screen'),
      ),
    );
  }
}
