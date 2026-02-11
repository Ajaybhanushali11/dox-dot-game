import 'package:flutter/material.dart' show BuildContext;

import '../component/animated_navigator.dart';
import '../models/player.dart';
import '../play_with_multiplayer.dart';
import '../screens/computer_screen.dart';
import '../screens/pass_and_play_screen.dart';
import '../screens/play_with_online_friends_screen.dart';

// main center vala contqainer he
class MenuNavigationHandler {
  final BuildContext context;
  final Player player;

  MenuNavigationHandler(
    this.context, {
    required this.player,
  });

  void navigate(String menuTitle) {
    switch (menuTitle) {
      /*   case 'PLAY\nONLINE':
        Navigator.push(
            context, MaterialPageRoute(builder: (_) => PlayOnlineScreen()));
        print('this is a play online screen');
        break;
      case 'PLAY WITH\nFRIENDS':
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlayWithFriendsScreen()));
        print('this is a play with frinds');
        break;*/
      case 'COMPUTER':
        AnimatedNavigator.navigateWithFadeAndSlide(
            context,
            ComputerScreen(
              isComputerMode: true,
              // player: player,
            ));
        print('this is a  play with computer ');
        break;
      case 'PASS & PLAY':
        AnimatedNavigator.navigateWithFadeAndSlide(
            context,
            PassAndPlayScreen(
              player: player,
              //  isComputerMode: false,
            ));
        print('this is a pass & play');
        break;
      case 'PLAY WITH MULTIPLAYER':
        AnimatedNavigator.navigateWithFadeAndSlide(
            context,
            PlayWithMultiplayer(
                //  isComputerMode: false,

//player: player,
                ));
        print('THis is a play with multiplayer');
        break;
      case 'PLAY WITH FRIENDS':
        AnimatedNavigator.navigateWithFadeAndSlide(
            context,
            PlayWithFriend(
                //  isComputerMode: false,

                ));
        print('THis is a play with online friends');
        break;
      default:
        // Default behavior if needed
        break;
    }
    /* Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
           destination (),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0); // Slide in from the right
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);

          return SlideTransition(
            position: offsetAnimation,
            child: child,
          );
        },
      ),
    );*/
  }
}

// ye contener ke niche jo 3 mini container he use function ki helps se call krte he
// Function to get page based on index
/*Widget _getPageForIndex(int index) {
  switch (index) {
    case 0:
      return Page1();
    case 1:
      return Page2();
    case 2:
      return Page3();
    default:
      return Page1(); // Default page
  }
}

// Function to get icon for each button
IconData _getIconForIndex(int index) {
  switch (index) {
    case 0:
      return Icons.home;
    case 1:
      return Icons.settings;
    case 2:
      return Icons.star;
    default:
      return Icons.home;
  }
}*/
