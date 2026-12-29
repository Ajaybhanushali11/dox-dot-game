import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../provider/player_provider.dart';
import '../service/auth/auth_service.dart';
import '../service/auth/auth_toggle_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';
import 'main_menu.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final AuthService authService = AuthService();
  bool isLoading = true; // ✅ Track loading status
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _checkAuth();
    }
  }

  Future<void> _checkAuth() async {
    await Future.wait([
      Future.delayed(const Duration(milliseconds: 800)),
      precacheImage(
        const AssetImage('assets/images/home_background.png'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/leaderboard_icon.png'),
        context,
      ),
      precacheImage(
        const AssetImage('assets/images/spin_icon.png'),
        context,
      ),
    ]);
    if (!mounted) return;

    final token = await authService.getToken();
    if (!mounted) return;

    bool canEnterMenu = false;

    if (token != null && token.isNotEmpty) {
      final status = await authService.verifyTokenStatus(token);
      if (!mounted) return;

      if (status == 'valid') {
        final player = await authService.getUserProfile(token) ??
            await authService.getPlayer();
        if (!mounted) return;
        if (player != null) {
          await authService.savePlayer(player);
          if (!mounted) return;
          Provider.of<PlayerProvider>(context, listen: false).setPlayer(player);
        }
        canEnterMenu = true;
      } else if (status == 'offline') {
        // Allow offline play (Computer & Pass & Play) using cached player
        final cachedPlayer = await authService.getPlayer();
        if (!mounted) return;
        if (cachedPlayer != null) {
          Provider.of<PlayerProvider>(context, listen: false)
              .setPlayer(cachedPlayer);
          canEnterMenu = true;
        }
      } else {
        await authService.logout();
        if (!mounted) return;
      }
    }

    if (mounted) {
      setState(() => isLoading = false);
      _navigateToScreen(canEnterMenu);
    }
  }

  void _navigateToScreen(bool isValid) {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) =>
            isValid ? const MainMenu() : const AuthToggleScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final slide = Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ));
          return SlideTransition(position: slide, child: child);
        },
      ),
      (route) => false,
    );
  }
  // Function to play tap sound when user taps anywhere on the screen
  //void _playTapSound() {
  //  AudioManager.playTapSoundFromTurn(true); // You can toggle this based on turn or state
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ArcadeBackground(
        child: SafeArea(
          child: isLoading
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 34),
                  child: Column(
                    children: [
                      Column(
                        children: [
                          Text(
                            'DOTS & BOXES',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              shadows: const [
                                Shadow(
                                  color: Colors.black38,
                                  blurRadius: 4,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const DotsBoxesLogo(size: 122),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        children: [
                          SizedBox(
                            width: 220,
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.25),
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                AppColors.arcadeYellow,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Loading...',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.82),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
