import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import 'arcade_background.dart';
import '../component/audio_helper.dart';
import '../provider/player_provider.dart';
import '../screens/user_profile_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import 'avatar_widget.dart';
import '../service/socket_service.dart';

class HeaderSection extends StatelessWidget {
  const HeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final playerProvider = Provider.of<PlayerProvider>(context);
    final player = playerProvider.currentPlayer;

    return Container(
      width: double.infinity,
      height: screenHeight * 0.12,
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primaryContainer,
            Theme.of(context).colorScheme.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppDimensions.radiusXL),
        ),
        border: Border.all(
            color: Theme.of(context).colorScheme.secondary, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Profile Picture with Click Event (Rounded-Square style matching Profile screen)
          GestureDetector(
            onTap: () {
              AudioHelper.playLineTapSound(true);
              AnimatedNavigator.navigateWithFadeAndSlide(
                context,
                const UserProfileScreen(),
                opaque: false,
              );
            },
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Yellow Outer Border
                Container(
                  width: screenWidth * 0.14,
                  height: screenWidth * 0.14,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                // Inner Rounded-Square Avatar
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AvatarWidget(
                    username: player?.username ?? '?',
                    profileImage: player?.profileImage,
                    radius: (screenWidth * 0.13) / 2,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                // Online Status
                Positioned(
                  right: -2,
                  top: -2,
                  child: Consumer<SocketService>(
                    builder: (context, socketService, _) {
                      final bool isOnline = socketService.isConnected;
                      final Color statusColor =
                          isOnline ? Colors.greenAccent : Colors.grey;
                      return Container(
                        width: screenWidth * 0.045,
                        height: screenWidth * 0.045,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                          border: Border.all(
                              color: Theme.of(context).colorScheme.secondary,
                              width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: statusColor.withValues(alpha: 0.6),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(Icons.public,
                            size: screenWidth * 0.025,
                            color: Theme.of(context).colorScheme.onPrimary),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Username & Level
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    player?.username ?? 'Guest',
                    style: AppTextStyles.inter(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: AppDimensions.fontXL,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: screenWidth * 0.05,
                        height: screenWidth * 0.05,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        child: Center(
                          child: Text(
                            player?.level.toString() ?? '1',
                            style: AppTextStyles.inter(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              fontSize: AppDimensions.fontSM,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Level ${player?.level ?? 1}",
                        style: AppTextStyles.inter(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontSize: AppDimensions.fontMD,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Coins
          _buildCurrencySection(context, screenWidth, Icons.monetization_on,
              player?.coins.toString() ?? '0'),

          const SizedBox(width: 10),

          // Diamonds
          _buildCurrencySection(context, screenWidth, Icons.diamond,
              player?.diamonds.toString() ?? '0'),
        ],
      ),
    );
  }

  Widget _buildCurrencySection(
      BuildContext context, double screenWidth, IconData icon, String value) {
    return Row(
      children: [
        icon == Icons.monetization_on
            ? GoldCoinIcon(size: screenWidth * 0.06)
            : Icon(icon,
                color: Theme.of(context).colorScheme.secondary,
                size: screenWidth * 0.06),
        const SizedBox(width: 4),
        Text(
          value,
          style: AppTextStyles.inter(
            color: Theme.of(context).colorScheme.onPrimary,
            fontSize: AppDimensions.fontMD,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            // TODO: Add Coin/Diamond Purchase Function
          },
          child: Icon(Icons.add,
              color: Theme.of(context).colorScheme.onPrimary,
              size: screenWidth * 0.05),
        ),
      ],
    );
  }
}
