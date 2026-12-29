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
  static const _entryFees = [100, 500, 1000, 2500, 5000];
  int _selectedFeeIndex = 0;

  int get _entryFee => _entryFees[_selectedFeeIndex];

  void _changeEntryFee(int direction) {
    setState(() {
      _selectedFeeIndex =
          (_selectedFeeIndex + direction).clamp(0, _entryFees.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ArcadeBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight - 36),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 430),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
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
                    );
                  },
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
    final winning = (_entryFee * 1.9).round();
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
          Text(
            'SELECT ENTRY',
            style: GoogleFonts.outfit(
              color: AppColors.arcadeTextMuted,
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _feeStepButton(
                icon: Icons.remove,
                enabled: _selectedFeeIndex > 0,
                onTap: () => _changeEntryFee(-1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.arcadeCardSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.arcadeCardBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const GoldCoinIcon(size: 24),
                      const SizedBox(width: 8),
                      Text(
                        '$_entryFee',
                        style: GoogleFonts.outfit(
                          color: AppColors.arcadeText,
                          fontWeight: FontWeight.w900,
                          fontSize: 26,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _feeStepButton(
                icon: Icons.add,
                enabled: _selectedFeeIndex < _entryFees.length - 1,
                onTap: () => _changeEntryFee(1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.arcadeCardSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'WINNING',
                  style: GoogleFonts.outfit(
                    color: AppColors.arcadeTextMuted,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Row(
                  children: [
                    const GoldCoinIcon(size: 19),
                    const SizedBox(width: 5),
                    Text(
                      '$winning',
                      style: GoogleFonts.outfit(
                        color: AppColors.arcadeGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => _joinArena(_entryFee),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.arcadeGreen,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'JOIN',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _feeStepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 44,
      height: 44,
      child: ElevatedButton(
        onPressed: enabled ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1565C0),
          disabledBackgroundColor: const Color(0xFFEFF4FB),
          disabledForegroundColor: const Color(0xFF90A4AE),
          elevation: enabled ? 2 : 0,
          padding: EdgeInsets.zero,
          shape: CircleBorder(
            side: BorderSide(
              color: enabled
                  ? const Color(0xFF64B5F6)
                  : const Color(0xFFB0C4DE),
              width: 1.5,
            ),
          ),
        ),
        child: Icon(
          icon,
          size: 22,
          color: enabled ? const Color(0xFF1565C0) : const Color(0xFF90A4AE),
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
