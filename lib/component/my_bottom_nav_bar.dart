/*import 'package:flutter/material.dart';
import 'package:ionicons/ionicons.dart';
import 'package:provider/provider.dart';

import '../game_provider/main_screen_provider.dart';
import '../screens/computer_screen.dart';
import '../screens/main_menu.dart';
import '../screens/play_with_friends_screen.dart';

class MyBottomNavBar extends StatefulWidget {
  MyBottomNavBar({super.key});

  @override
  State<MyBottomNavBar> createState() => _MyBottomNavBarState();
}

class _MyBottomNavBarState extends State<MyBottomNavBar> {
  final List<Widget> pageList = [
    MainMenu(),
    PlayWithFriendsScreen(),
    ComputerScreen(
      isComputerMode: true,
    ),

    // MainMenu is the first page
    /*   Center(child: Text('Orders Page')), // Placeholder for Orders Page
    Center(child: Text('Search Page')), // Placeholder for Search Page
    Center(child: Text('Saved Page')), // Placeholder for Saved Page
    Center(child: Text('Profile Page')), // Placeholder for Profile Page
  */
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<MainScreenNotifier>(
      builder: (context, mainScreenNotifier, child) {
        return Scaffold(
          body: pageList[mainScreenNotifier.pageIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: mainScreenNotifier.pageIndex,
            onDestinationSelected: (index) {
              mainScreenNotifier
                  .updatePageIndex(index); // Update the active tab
            },
            destinations: [
              NavigationDestination(
                icon: Icon(
                  mainScreenNotifier.pageIndex == 0
                      ? Ionicons.home
                      : Ionicons.home_outline,
                ),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(
                  mainScreenNotifier.pageIndex == 1
                      ? Ionicons.bag_add
                      : Ionicons.bag_add_outline,
                ),
                label: 'Orders',
              ),
              NavigationDestination(
                icon: Icon(
                  mainScreenNotifier.pageIndex == 2
                      ? Ionicons.search
                      : Ionicons.search_outline,
                ),
                label: 'Search',
              ),
              /* NavigationDestination(
                icon: Icon(
                  mainScreenNotifier.pageIndex == 3
                      ? Ionicons.heart
                      : Ionicons.heart_outline,
                ),
                label: 'Saved',
              ),
              NavigationDestination(
                icon: Icon(
                  mainScreenNotifier.pageIndex == 4
                      ? Ionicons.person
                      : Ionicons.person_outline,
                ),
                label: 'Profile',
              ),*/
            ],
          ),
        );
      },
    );
  }
}
*/
