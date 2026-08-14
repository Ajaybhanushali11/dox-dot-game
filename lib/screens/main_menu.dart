import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../component/audio_helper.dart';
import '../component/gradient_background.dart';
import '../data/menu_navigation.dart';
import '../models/menu_item.dart';
import '../provider/friends_provider.dart';
import '../provider/player_provider.dart';
import '../widgets/header_section.dart';
import '../widgets/menu_card.dart' show MenuCard;
// import '../component/set_username_dialog.dart';
import 'friends_screen.dart';
import 'play_with_online_friends_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import '../service/socket_service.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  bool _isLoading = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPlayerData();
  }

  Future<void> _loadPlayerData() async {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    await playerProvider.loadPlayer();
    if (mounted) {
      final player = playerProvider.currentPlayer;
      final socketService = Provider.of<SocketService>(context, listen: false);
      final friendsProvider = Provider.of<FriendsProvider>(context, listen: false);
      
      socketService.onIncomingFriendRequest = (sender) {
        friendsProvider.onIncomingRequestReceived(sender);
      };
      socketService.onFriendRequestAcceptedPayload = (newFriend) {
        friendsProvider.onFriendRequestAccepted(newFriend);
      };
      socketService.onBuddyRemovedPayload = (buddyId) {
        friendsProvider.onBuddyRemoved(buddyId);
      };
      socketService.onFriendsListChanged = () {
        friendsProvider.silentRefresh();
      };

      if (player != null && player.id.isNotEmpty && player.id != 'guest') {
        socketService.updateUserId(player.id);
      }
      // Load initial friends and request count for badge
      friendsProvider.silentRefresh();
      setState(() => _isLoading = false);
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = Provider.of<PlayerProvider>(context).currentPlayer;
    final screenSize = MediaQuery.of(context).size;

    final List<Widget> _pages = <Widget>[
      // 0: Home (Main Menu)
      _buildHomeContent(player, screenSize),
      // 1: Friends / Play With Friends
      const PlayWithFriend(isEmbedded: true),
      // 2: Equipment (Placeholder)
      Center(child: Text("Equipment Coming Soon", style: AppTextStyles.headingMedium(color: Theme.of(context).colorScheme.onSurface))),
      // 3: Events (Placeholder)
      Center(child: Text("Events Coming Soon", style: AppTextStyles.headingMedium(color: Theme.of(context).colorScheme.onSurface))),
      // 4: Shop (Placeholder)
      Center(child: Text("Shop Coming Soon", style: AppTextStyles.headingMedium(color: Theme.of(context).colorScheme.onSurface))),
    ];

    return SafeArea(
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: _pages[_selectedIndex],
        ),
        bottomNavigationBar: _buildCustomBottomNav(),
      ),
    );
  }

  Widget _buildCustomBottomNav() {
    return Container(
      height: 75,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(0, Icons.dashboard_rounded, 'Home'),
          _buildNavItem(1, Icons.group_rounded, 'Friends'),
          _buildNavItem(2, Icons.security_rounded, 'Equipment'),
          _buildNavItem(3, Icons.wine_bar_rounded, 'Events'),
          _buildNavItem(4, Icons.storefront_rounded, 'Shop'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 18.0 : 12.0,
          vertical: 8.0,
        ),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Consumer<FriendsProvider>(
              builder: (context, fp, _) {
                final int badgeCount = index == 1 ? fp.requests.length : 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.2 : 1.0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        icon,
                        color: isSelected
                            ? Theme.of(context).colorScheme.secondary
                            : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                        size: AppDimensions.iconXL - 12,
                      ),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -4,
                        right: -7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1.5),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withValues(alpha: 0.5),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              badgeCount > 99 ? '99+' : '$badgeCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTextStyles.inter(
                color: isSelected ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: AppDimensions.fontXS + 1,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent(dynamic player, Size screenSize) {
    return Center(
      child: SizedBox(
        width: screenSize.width,
        height: double.infinity,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const HeaderSection(),
              Image.asset(
                'assets/images/logo2.png',
                height: 270,
                width: 260,
                color: Theme.of(context).primaryColor,
              ),
              Container(
                width: 340,
                height: 370,
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.1),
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
                              MenuNavigationHandler(context, player: player)
                                  .navigate(item.title);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please login again'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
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
    );
  }
}
