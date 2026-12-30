import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../provider/player_provider.dart';
import '../service/player_feature_service.dart';

class DailyBonusDialog extends StatefulWidget {
  final int streakDay;
  final int coinsReward;
  final int diamondsReward;

  const DailyBonusDialog({
    super.key,
    required this.streakDay,
    required this.coinsReward,
    required this.diamondsReward,
  });

  @override
  State<DailyBonusDialog> createState() => _DailyBonusDialogState();
}

class _DailyBonusDialogState extends State<DailyBonusDialog>
    with SingleTickerProviderStateMixin {
  final _service = PlayerFeatureService();
  late final AnimationController _coinController;
  bool _claiming = false;
  bool _showCoinBurst = false;

  static const _coinRewards = [50, 75, 100, 125, 150, 200];

  @override
  void initState() {
    super.initState();
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void dispose() {
    _coinController.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final result = await _service.claimDailyReward();
      final coins = (result['totalCoins'] as num?)?.toInt();
      final diamonds = (result['totalDiamonds'] as num?)?.toInt();
      if (coins == null || diamonds == null) {
        throw const FormatException('Daily reward response is incomplete.');
      }

      if (!mounted) return;
      context.read<PlayerProvider>().updatePlayerStats(
            coins: coins,
            diamonds: diamonds,
          );
      setState(() => _showCoinBurst = true);
      await _coinController.forward(from: 0);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _claiming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = math.min(440.0, screenWidth - 36);
    final dayCardWidth = (dialogWidth - 56) / 3;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: SizedBox(
        width: dialogWidth,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0D4F98), Color(0xFF071E50)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFFC928), width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 38),
                      Expanded(
                        child: Text(
                          'DAILY BONUS',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFFFE45C),
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _claiming
                            ? null
                            : () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close_rounded),
                        color: Colors.white,
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFDA304F),
                          fixedSize: const Size(36, 36),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var day = 1; day <= 6; day++)
                        _dayCard(day, dayCardWidth),
                      _daySevenCard(dayCardWidth * 3 + 16),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Come back every day for a new reward!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _claiming ? null : _claim,
                      icon: _claiming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF102A43),
                              ),
                            )
                          : const Icon(Icons.card_giftcard_rounded),
                      label: Text(_claiming ? 'CLAIMING...' : 'CLAIM REWARD'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC928),
                        foregroundColor: const Color(0xFF102A43),
                        minimumSize: const Size(double.infinity, 48),
                        textStyle: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                          side: const BorderSide(
                            color: Color(0xFFFFF1A6),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_showCoinBurst)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _coinController,
                    builder: (_, __) {
                      final progress =
                          Curves.easeOutCubic.transform(_coinController.value);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: List.generate(14, (index) {
                          final angle = math.pi * 2 * index / 14;
                          final distance =
                              18 + progress * (85 + index % 3 * 12);
                          return Positioned(
                            left: dialogWidth / 2 +
                                math.cos(angle) * distance -
                                11,
                            top: 210 +
                                math.sin(angle) * distance -
                                progress * 35,
                            child: Opacity(
                              opacity: (1 - progress).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: (1 - progress * 0.35).clamp(0.5, 1.0),
                                child: Icon(
                                  widget.diamondsReward > 0
                                      ? Icons.diamond_rounded
                                      : Icons.monetization_on_rounded,
                                  color: widget.diamondsReward > 0
                                      ? const Color(0xFF57D9FF)
                                      : const Color(0xFFFFD54F),
                                  size: 23,
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dayCard(int day, double width) {
    final isCurrent = widget.streakDay == day;
    final wasClaimed = widget.streakDay > day;
    final reward = isCurrent ? widget.coinsReward : _coinRewards[day - 1];
    return Container(
      width: width,
      height: 86,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFF104B8E) : const Color(0xFF092C64),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? const Color(0xFF43E479) : const Color(0xFFFFC928),
          width: isCurrent ? 2.5 : 1.5,
        ),
        boxShadow: isCurrent
            ? const [
                BoxShadow(
                  color: Color(0x8843E479),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'DAY $day',
            style: GoogleFonts.outfit(
              color: const Color(0xFFFFE45C),
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          wasClaimed
              ? const Icon(Icons.check_circle,
                  color: Color(0xFF43E479), size: 27)
              : const Icon(
                  Icons.monetization_on_rounded,
                  color: Color(0xFFFFC928),
                  size: 27,
                ),
          Text(
            '$reward coins',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _daySevenCard(double width) {
    final isCurrent = widget.streakDay == 7;
    final wasClaimed = widget.streakDay > 7;
    return Container(
      width: width,
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF9A164F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? const Color(0xFF43E479) : const Color(0xFFFFC928),
          width: isCurrent ? 2.5 : 1.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.card_giftcard_rounded,
            color: Color(0xFFFFD54F),
            size: 34,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'DAY 7\n${wasClaimed ? 'Claimed' : '${widget.diamondsReward} diamond'}',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (wasClaimed)
            const Icon(Icons.check_circle, color: Color(0xFF43E479))
          else
            const Icon(
              Icons.diamond_rounded,
              color: Color(0xFF57D9FF),
              size: 27,
            ),
        ],
      ),
    );
  }
}
