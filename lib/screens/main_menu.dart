import 'dart:math' as math;
import 'dart:async';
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
import '../widgets/arcade_background.dart';
// import '../component/set_username_dialog.dart';
import 'friends_screen.dart';
import 'play_with_online_friends_screen.dart';
import 'arcade_feature_screens.dart';
import 'wheel_of_coins_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import '../service/socket_service.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> with TickerProviderStateMixin {
  bool _isLoading = true;
  int _selectedIndex = 0;
  bool _coinAnimationActive = false;
  int _coinAnimationReward = 0;
  late final AnimationController _coinAnimationController;

  @override
  void initState() {
    super.initState();
    _coinAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _loadPlayerData();
  }

  @override
  void dispose() {
    _coinAnimationController.dispose();
    super.dispose();
  }

  Future<void> _openWheelOfCoins() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const WheelOfCoinsScreen(),
      ),
    );
    if (!mounted || result == null) return;
    final reward = (result['reward'] as num?)?.toInt() ?? 0;
    final coins = (result['coins'] as num?)?.toInt();
    if (coins != null) {
      context.read<PlayerProvider>().updatePlayerStats(coins: coins);
    }
    setState(() {
      _coinAnimationReward = reward;
      _coinAnimationActive = true;
    });
    await _coinAnimationController.forward(from: 0);
    if (mounted) setState(() => _coinAnimationActive = false);
  }

  Future<void> _loadPlayerData() async {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    await playerProvider.loadPlayer();
    if (mounted) {
      final player = playerProvider.currentPlayer;
      final socketService = Provider.of<SocketService>(context, listen: false);
      final friendsProvider =
          Provider.of<FriendsProvider>(context, listen: false);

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
      socketService.onMatchResultReceived = (data) {
        final currentId = playerProvider.currentPlayer?.id;
        final currentUsername = playerProvider.currentPlayer?.username;
        final winnerId = data['winnerId']?.toString();
        final loserId = data['loserId']?.toString();
        final wd = data['winnerData'];
        final ld = data['loserData'];

        final bool isWinner = (currentId != null &&
            (currentId == winnerId ||
                (wd != null &&
                    (currentId == wd['userId'] ||
                        currentId == wd['_id'] ||
                        currentUsername == wd['username']))));
        final bool isLoser = (currentId != null &&
            (currentId == loserId ||
                (ld != null &&
                    (currentId == ld['userId'] ||
                        currentId == ld['_id'] ||
                        currentUsername == ld['username']))));

        if (isWinner && wd != null) {
          playerProvider.updatePlayerStats(
            coins: wd['coins'],
            wins: wd['wins'],
            losses: wd['losses'],
            level: wd['level'],
            xp: wd['xp'],
            averageScore: (wd['averageScore'] as num?)?.toDouble(),
            winStreak: wd['winStreak'],
            bestWinStreak: wd['bestWinStreak'],
            weeklyWins: wd['weeklyWins'],
          );
        } else if (isLoser && ld != null) {
          playerProvider.updatePlayerStats(
            coins: ld['coins'],
            wins: ld['wins'],
            losses: ld['losses'],
            level: ld['level'],
            xp: ld['xp'],
            averageScore: (ld['averageScore'] as num?)?.toDouble(),
            winStreak: ld['winStreak'],
            bestWinStreak: ld['bestWinStreak'],
            weeklyWins: ld['weeklyWins'],
          );
        }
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
      // 1: Friends
      const ArcadeBackground(
        child: FriendsScreen(
          showHeader: true,
          showBackButton: false,
        ),
      ),
      // 2: Equipment
      const ArcadeEquipmentScreen(),
      // 3: Daily rewards / missions
      const ArcadeRewardsScreen(),
      // 4: Shop
      const ArcadeShopScreen(),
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
      height: 76,
      decoration: BoxDecoration(
        color: AppColors.arcadeBlueDeep,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(0, Icons.home_rounded, 'Home'),
          _buildNavItem(1, Icons.people_alt_rounded, 'Friends'),
          _buildNavItem(2, Icons.shield_rounded, 'Equipment'),
          _buildNavItem(3, Icons.emoji_events_rounded, 'Events'),
          _buildNavItem(4, Icons.shopping_bag_rounded, 'Shop'),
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
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Consumer<FriendsProvider>(
              builder: (context, fp, _) {
                final int badgeCount =
                    index == 1 ? fp.incomingRequestsCount : 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      width: isSelected ? 52 : 38,
                      height: isSelected ? 52 : 38,
                      margin: EdgeInsets.only(bottom: isSelected ? 0 : 4),
                      transform: isSelected
                          ? (Matrix4.identity()..translate(0.0, -3.0))
                          : Matrix4.identity(),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isSelected
                              ? const [Color(0xFFFFF3A6), Color(0xFFFFB300)]
                              : const [Color(0xFF4FC3F7), Color(0xFF1565C0)],
                        ),
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.white24,
                          width: isSelected ? 3 : 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.arcadeYellow.withValues(alpha: 0.55)
                                : const Color(0xFF1565C0)
                                    .withValues(alpha: 0.35),
                            blurRadius: isSelected ? 14 : 6,
                            offset: const Offset(0, 4),
                          ),
                          BoxShadow(
                            color: isSelected
                                ? Colors.white54
                                : Colors.transparent,
                            blurRadius: 3,
                            offset: const Offset(-1, -2),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color:
                            isSelected ? const Color(0xFF173B68) : Colors.white,
                        size: isSelected ? 32 : 26,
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
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.inter(
                color: isSelected ? AppColors.arcadeYellow : Colors.white70,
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
    return Stack(
      children: [
        ArcadeBackground(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/home_background.png',
                fit: BoxFit.cover,
              ),
              Container(color: const Color(0x18051B4A)),
              SafeArea(
                child: Column(
                  children: [
                    TopCurrencyHeader(
                      onOpenShop: () => _onItemTapped(4),
                    ),
                    const SizedBox(height: 2),
                    const DotsBoxesLogo(size: 84),
                    const SizedBox(height: 6),
                    Text(
                      'DOTS & BOXES',
                      style: AppTextStyles.bungee(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: ListView(
                            shrinkWrap: true,
                            primary: false,
                            padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
                            children: [
                              for (final item in menuData) ...[
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        item.title == 'PASS & PLAY' ? 0 : 12,
                                  ),
                                  child: GamePillButton(
                                    label: item.title.contains('MULTIPLAYER')
                                        ? 'PLAY ONLINE'
                                        : item.title.contains('COMPUTER')
                                            ? 'VS COMPUTER'
                                            : item.title,
                                    subtitle: item.title.contains('COMPUTER')
                                        ? 'Play offline solo'
                                        : item.title == 'PASS & PLAY'
                                            ? '2 players on 1 phone'
                                            : item.subtitle,
                                    icon: item.icon,
                                    height: 56,
                                    borderRadius: 18,
                                    titleFontSize: 18,
                                    subtitleFontSize: 12,
                                    iconSize: 24,
                                    borderColor: item.title
                                            .contains('MULTIPLAYER')
                                        ? const Color(0xFF63E8F8)
                                        : item.title.contains('FRIENDS')
                                            ? const Color(0xFFFFD95A)
                                            : item.title.contains('COMPUTER')
                                                ? const Color(0xFFFF8290)
                                                : const Color(0xFF83ABFF),
                                    startColor: item.title
                                            .contains('MULTIPLAYER')
                                        ? const Color(0xFF12C8E8)
                                        : item.title.contains('FRIENDS')
                                            ? const Color(0xFFFFC400)
                                            : item.title.contains('COMPUTER')
                                                ? const Color(0xFFFF4655)
                                                : const Color(0xFF3978F6),
                                    endColor: item.title.contains('MULTIPLAYER')
                                        ? const Color(0xFF0787C8)
                                        : item.title.contains('FRIENDS')
                                            ? const Color(0xFFFF8F00)
                                            : item.title.contains('COMPUTER')
                                                ? const Color(0xFFE5233A)
                                                : const Color(0xFF1D4FD7),
                                    onTap: () {
                                      AudioHelper.playLineTapSound(true);
                                      if (player != null) {
                                        MenuNavigationHandler(context,
                                                player: player)
                                            .navigate(item.title);
                                      } else {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text('Please login again'),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ),
                                if (item.title == 'PASS & PLAY')
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _compactHomeAction(
                                          icon: Icons.emoji_events_rounded,
                                          colors: const [
                                            Color(0xFFFFD54F),
                                            Color(0xFFFF8A00),
                                          ],
                                          tooltip: 'Leaderboard',
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ArcadeLeaderboardScreen(),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        _compactHomeAction(
                                          icon: Icons.settings_rounded,
                                          colors: const [
                                            Color(0xFF64B5F6),
                                            Color(0xFF1565C0),
                                          ],
                                          tooltip: 'Settings',
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ArcadeSettingsScreen(),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        _compactHomeAction(
                                          icon: Icons.donut_large_rounded,
                                          colors: const [
                                            Color(0xFFB39DDB),
                                            Color(0xFF512DA8),
                                          ],
                                          tooltip: 'Lucky Spinner',
                                          onTap: _openWheelOfCoins,
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
        if (_coinAnimationActive)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _coinAnimationController,
              builder: (_, __) {
                final progress = Curves.easeInOutCubic
                    .transform(_coinAnimationController.value);
                final target = Offset(screenSize.width * .78, 58);
                final start =
                    Offset(screenSize.width * .5, screenSize.height * .58);
                return Stack(
                  children: [
                    Positioned(
                      left: target.dx - 30,
                      top: target.dy + 24,
                      child: Opacity(
                        opacity: progress < .15
                            ? 0
                            : ((1 - progress) * 2).clamp(0.0, 1.0),
                        child: Text(
                          '+$_coinAnimationReward',
                          style: const TextStyle(
                            color: Color(0xFFFFD54F),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    ...List.generate(12, (i) {
                      final angle = (math.pi * 2 * i / 12) - math.pi / 2;
                      final spread =
                          math.sin(progress * math.pi) * (18 + i % 3 * 6);
                      final dx = math.cos(angle) * spread;
                      final dy = math.sin(angle) * spread;
                      final position = Offset(
                        start.dx + (target.dx - start.dx) * progress + dx,
                        start.dy +
                            (target.dy - start.dy) * progress +
                            dy -
                            math.sin(progress * math.pi) * 70,
                      );
                      final opacity = (1 - progress * .25).clamp(0.0, 1.0);
                      return Positioned(
                        left: position.dx - 12,
                        top: position.dy - 12,
                        child: Opacity(
                          opacity: opacity,
                          child: const GoldCoinIcon(size: 24),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _compactHomeAction({
    required IconData icon,
    required List<Color> colors,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    const sharedBgColors = [
      Color(0xFF64B5F6),
      Color(0xFF1565C0),
    ];
    final borderRadius = BorderRadius.circular(14);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: const LinearGradient(
                colors: sharedBgColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: sharedBgColors.last.withValues(alpha: 0.42),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: tooltip == 'Lucky Spinner'
                ? Padding(
                    padding: const EdgeInsets.all(4),
                    child: Image.asset(
                      'assets/images/spin_icon.png',
                      fit: BoxFit.contain,
                    ),
                  )
                : tooltip == 'Achievements' || tooltip == 'Leaderboard'
                    ? Padding(
                        padding: const EdgeInsets.all(4),
                        child: Image.asset(
                          'assets/images/leaderboard_icon.png',
                          fit: BoxFit.contain,
                        ),
                      )
                    : Icon(icon, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

class CompactLuckySpinnerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38;
    final segmentAngle = math.pi * 2 / 8;

    canvas.drawCircle(
      center,
      radius + 5,
      Paint()
        ..color = const Color(0xFF263238)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      radius + 2,
      Paint()..color = const Color(0xFFFFC107),
    );

    const colors = [
      Color(0xFF1565C0),
      Color(0xFF42A5F5),
      Color(0xFFEF5350),
      Color(0xFFFFC107),
      Color(0xFF66BB6A),
      Color(0xFF29B6F6),
      Color(0xFFAB47BC),
      Color(0xFFFF7043),
    ];

    for (var i = 0; i < 8; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 2),
        -math.pi / 2 + i * segmentAngle,
        segmentAngle,
        true,
        Paint()..color = colors[i],
      );
    }

    canvas.drawCircle(
      center,
      7,
      Paint()..color = const Color(0xFFFFC107),
    );
    canvas.drawCircle(
      center,
      4,
      Paint()..color = const Color(0xFF263238),
    );

    final pointerPath = Path()
      ..moveTo(center.dx - 5, 1)
      ..lineTo(center.dx + 5, 1)
      ..lineTo(center.dx, 9)
      ..close();
    canvas.drawPath(
      pointerPath,
      Paint()..color = const Color(0xFF263238),
    );

    canvas.drawCircle(
      Offset(center.dx - 8, center.dy - 2),
      1.2,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(center.dx + 8, center.dy - 2),
      1.2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
