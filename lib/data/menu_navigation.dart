import 'package:flutter/material.dart';
import '../component/animated_navigator.dart';
import '../models/player.dart';
import '../play_with_multiplayer.dart';
import '../screens/computer_screen.dart';
import '../screens/pass_and_play_screen.dart';
import '../screens/play_with_online_friends_screen.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';

// Main navigation handler for the menu items
class MenuNavigationHandler {
  final BuildContext context;
  final Player player;

  MenuNavigationHandler(
    this.context, {
    required this.player,
  });

  void navigate(String menuTitle) {
    switch (menuTitle) {
      case 'COMPUTER':
        AnimatedNavigator.navigateWithFadeAndSlide(
            context,
            const ComputerScreen(
              isComputerMode: true,
            ));
        print('this is a play with computer');
        break;
      case 'PASS & PLAY':
        showDialog(
            context: context,
            builder: (BuildContext dialogContext) {
              final TextEditingController p1Controller =
                  TextEditingController(text: player.username);
              final TextEditingController p2Controller =
                  TextEditingController(text: 'Player 2');

              return AlertDialog(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.radiusMDBorder),
                title: Text('Enter Player Names',
                    style: AppTextStyles.bodyLarge(color: AppColors.white)),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: p1Controller,
                      style: AppTextStyles.bodyMedium(color: AppColors.white),
                      decoration: InputDecoration(
                        labelText: 'Player 1 Name',
                        labelStyle:
                            AppTextStyles.bodySmall(color: AppColors.white70),
                        enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: AppColors.white30)),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).primaryColor)),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.lg),
                    TextField(
                      controller: p2Controller,
                      style: AppTextStyles.bodyMedium(color: AppColors.white),
                      decoration: InputDecoration(
                        labelText: 'Player 2 Name',
                        labelStyle:
                            AppTextStyles.bodySmall(color: AppColors.white70),
                        enabledBorder: const OutlineInputBorder(
                            borderSide: BorderSide(color: AppColors.white30)),
                        focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: Theme.of(context).primaryColor)),
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text('CANCEL',
                        style:
                            AppTextStyles.bodyMedium(color: AppColors.white70)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);

                      final p2 = Player(
                        id: 'pass_and_play_p2',
                        username: p2Controller.text.trim().isEmpty
                            ? 'Player 2'
                            : p2Controller.text.trim(),
                        profileImage: 'assets/images/default_avatar.png',
                        coins: 0,
                        diamonds: 0,
                        wins: 0,
                        losses: 0,
                        averageScore: 0,
                        level: 1,
                        xp: 0,
                        totalScore: 0,
                        gamesPlayed: 0,
                        usernameSet: true,
                      );

                      final p1 = player.copyWith(
                        username: p1Controller.text.trim().isEmpty
                            ? player.username
                            : p1Controller.text.trim(),
                      );

                      AnimatedNavigator.navigateWithFadeAndSlide(
                          context,
                          PassAndPlayScreen(
                            player1: p1,
                            player2: p2,
                          ));
                    },
                    child: const Text('START'),
                  ),
                ],
              );
            });
        print('this is a pass & play');
        break;
      case 'PLAY WITH MULTIPLAYER':
        AnimatedNavigator.navigateWithFadeAndSlide(
          context,
          const PlayWithMultiplayer(),
        );
        print('This is a play with multiplayer');
        break;
      case 'PLAY WITH FRIENDS':
        AnimatedNavigator.navigateWithFadeAndSlide(
          context,
          const PlayWithFriend(),
        );
        print('This is a play with online friends');
        break;
      default:
        break;
    }
  }
}
