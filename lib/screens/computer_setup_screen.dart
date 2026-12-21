import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';
import 'computer_screen.dart';

class ComputerSetupScreen extends StatefulWidget {
  const ComputerSetupScreen({super.key});

  @override
  State<ComputerSetupScreen> createState() => _ComputerSetupScreenState();
}

class _ComputerSetupScreenState extends State<ComputerSetupScreen> {
  int _gridSize = 5;
  int _difficulty = 1;
  bool _playerStarts = true;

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
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        children: [
                          _buildDifficultySection(),
                          const SizedBox(height: 18),
                          _buildBoardSection(),
                          const SizedBox(height: 18),
                          _buildTurnSection(),
                          const SizedBox(height: 26),
                          _buildStartButton(),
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
              'VS COMPUTER',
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
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_back_rounded,
          color: AppColors.arcadeText,
        ),
      ),
    );
  }

  Widget _buildDifficultySection() {
    return _whitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('DIFFICULTY'),
          const SizedBox(height: 14),
          Row(
            children: [
              _difficultyCard(0, 'Easy', Icons.sentiment_satisfied_rounded),
              const SizedBox(width: 10),
              _difficultyCard(1, 'Medium', Icons.sentiment_neutral_rounded),
              const SizedBox(width: 10),
              _difficultyCard(2, 'Hard', Icons.whatshot_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _difficultyCard(int index, String label, IconData icon) {
    final selected = _difficulty == index;
    final colors = [
      const Color(0xFF50D9FF),
      AppColors.arcadeYellow,
      AppColors.arcadeRed,
    ];
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _difficulty = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 92,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: selected
                  ? [colors[index], colors[index].withValues(alpha: 0.72)]
                  : [
                      AppColors.arcadeCardSoft,
                      AppColors.arcadeCardSoft,
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? Colors.white : AppColors.arcadeCardBorder,
              width: selected ? 3 : 2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: colors[index].withValues(alpha: 0.38),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : AppColors.arcadeTextMuted,
                size: 30,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: selected ? Colors.white : AppColors.arcadeText,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoardSection() {
    return _whitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('BOARD SIZE'),
          const SizedBox(height: 14),
          Row(
            children: [4, 5, 6].map((size) {
              final selected = _gridSize == size;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: size == 6 ? 0 : 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _gridSize = size),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.arcadeBlueMid
                            : AppColors.arcadeCardSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? AppColors.arcadeBlueMid
                              : AppColors.arcadeCardBorder,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        '$size×$size',
                        style: GoogleFonts.outfit(
                          color: selected
                              ? Colors.white
                              : AppColors.arcadeText,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTurnSection() {
    return _whitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('WHO STARTS?'),
          const SizedBox(height: 14),
          Row(
            children: [
              _turnChip(true, 'YOU', Icons.person_rounded),
              const SizedBox(width: 10),
              _turnChip(false, 'CPU', Icons.smart_toy_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _turnChip(bool playerStarts, String label, IconData icon) {
    final selected = _playerStarts == playerStarts;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _playerStarts = playerStarts),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          decoration: BoxDecoration(
            color: selected ? AppColors.arcadeBlueMid : AppColors.arcadeCardSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.arcadeBlueMid
                  : AppColors.arcadeCardBorder,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : AppColors.arcadeTextMuted,
                size: 20,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: selected ? Colors.white : AppColors.arcadeText,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ComputerScreen(
                isComputerMode: true,
                gridSize: _gridSize,
                initialTurn: _playerStarts,
              ),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.arcadeGreen,
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: AppColors.arcadeGreen.withValues(alpha: 0.55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Colors.white, width: 2.4),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.play_arrow_rounded, size: 28),
            const SizedBox(width: 8),
            Text(
              'START',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _whitePanel({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        color: AppColors.arcadeText,
        fontSize: 16,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
