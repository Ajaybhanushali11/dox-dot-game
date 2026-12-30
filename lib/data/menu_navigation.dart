import 'package:flutter/material.dart';
import '../component/animated_navigator.dart';
import '../models/player.dart';
import '../screens/computer_setup_screen.dart';
import '../screens/online_arena_screen.dart';
import '../screens/pass_and_play_setup_screen.dart';
import '../screens/play_with_online_friends_screen.dart';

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
          const ComputerSetupScreen(),
          opaque: false,
        );
        print('this is a play with computer');
        break;
      case 'PASS & PLAY':
        AnimatedNavigator.navigateWithFadeAndSlide(
          context,
          PassAndPlaySetupScreen(player: player),
          opaque: false,
        );
        print('this is a pass & play');
        break;
      case 'PLAY WITH MULTIPLAYER':
        AnimatedNavigator.navigateWithFadeAndSlide(
          context,
          const OnlineArenaScreen(),
          opaque: false,
        );
        print('This is a play with multiplayer');
        break;
      case 'PLAY WITH FRIENDS':
        AnimatedNavigator.navigateWithFadeAndSlide(
          context,
          const PlayWithFriend(),
          opaque: false,
        );
        print('This is a play with online friends');
        break;
      default:
        break;
    }
  }
}
