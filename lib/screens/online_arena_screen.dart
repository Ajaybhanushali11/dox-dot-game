import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../play_with_multiplayer.dart';
import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';

class OnlineArenaScreen extends StatefulWidget {
  const OnlineArenaScreen({super.key});

  @override
  State<OnlineArenaScreen> createState() => _OnlineArenaScreenState();
}

class _OnlineArenaScreenState extends State<OnlineArenaScreen> {
  static const _arenas = [
    (100, 100, 190),
    (500, 500, 950),
    (1000, 1000, 1900),
    (2500, 2500, 4750),
    (5000, 5000, 9500),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ArcadeBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        children: [
                          _buildArenaPanel(),
                          const SizedBox(height: 16),
                          Text(
                            '1240 players online',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: [
          _roundBackButton(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'PLAY ONLINE',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _roundBackButton() {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.arcadeCard,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          color: AppColors.arcadeText,
        ),
      ),
    );
  }

  Widget _buildArenaPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _tableHeader(),
          const SizedBox(height: 10),
          ..._arenas.map(_buildArenaRow),
        ],
      ),
    );
  }

  Widget _tableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'ENTRY',
              style: GoogleFonts.outfit(
                color: AppColors.arcadeTextMuted,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              'WINNING',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: AppColors.arcadeTextMuted,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 66),
        ],
      ),
    );
  }

  Widget _buildArenaRow((int, int, int) arena) {
    final entry = arena.$1;
    final winning = arena.$3;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: AppColors.arcadeCardSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.arcadeCardBorder,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: AppColors.goldStart,
                    size: 18,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$entry',
                    style: GoogleFonts.outfit(
                      color: AppColors.arcadeText,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: AppColors.goldStart,
                    size: 18,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$winning',
                    style: GoogleFonts.outfit(
                      color: AppColors.arcadeGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 58,
              height: 38,
              child: ElevatedButton(
                onPressed: () => _joinArena(entry),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.arcadeGreen,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'JOIN',
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _joinArena(int entryFee) {
    final socketService = Provider.of<SocketService>(context, listen: false);
    final player = Provider.of<PlayerProvider>(context, listen: false).currentPlayer;

    if (player == null || player.id.isEmpty || player.id == 'guest' || player.id == 'local_player') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Online login is required to play Online Arena.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!socketService.isConnected) {
      socketService.connectAndRegister(player.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connecting to server... Check your internet connection.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayWithMultiplayer(entryFee: entryFee),
      ),
    );
  }
}
