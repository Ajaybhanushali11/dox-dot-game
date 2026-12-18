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

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final token = await authService.getToken();
    if (!mounted) return;

    final bool isValid =
        token != null && token.isNotEmpty && await authService.verifyToken(token);
    if (!mounted) return;

    if (token != null && !isValid) {
      await authService.logout();
      if (!mounted) return;
    } else if (isValid && mounted) {
      final player = await authService.getUserProfile(token) ??
          await authService.getPlayer();
      if (!mounted) return;

      if (player != null && mounted) {
        await authService.savePlayer(player);
        if (!mounted) return;

        Provider.of<PlayerProvider>(context, listen: false).setPlayer(player);
      }
    }

    if (mounted) {
      setState(() => isLoading = false);
      _navigateToScreen(isValid);
    }
  }

  void _navigateToScreen(bool isValid) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => isValid ? const MainMenu() : const AuthToggleScreen(),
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
