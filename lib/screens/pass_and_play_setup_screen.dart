import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/player.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';
import 'pass_and_play_screen.dart';

class PassAndPlaySetupScreen extends StatefulWidget {
  final Player player;

  const PassAndPlaySetupScreen({super.key, required this.player});

  @override
  State<PassAndPlaySetupScreen> createState() =>
      _PassAndPlaySetupScreenState();
}

class _PassAndPlaySetupScreenState extends State<PassAndPlaySetupScreen> {
  final _player1Controller = TextEditingController();
  final _player2Controller = TextEditingController(text: 'Player 2');
  int _gridSize = 5;
  int _selectedColor = 0;
  bool _player1Starts = true;

  static const _colors = [
    Color(0xFFFF5A55),
    Color(0xFF35CF72),
    Color(0xFFFFC928),
    Color(0xFF38BDF8),
  ];

  @override
  void initState() {
    super.initState();
    _player1Controller.text = widget.player.username;
  }

  @override
  void dispose() {
    _player1Controller.dispose();
    _player2Controller.dispose();
    super.dispose();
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        children: [
                          _buildPlayerCount(),
                          const SizedBox(height: 16),
                          _buildColorSection(),
                          const SizedBox(height: 16),
                          _buildBoardSection(),
                          const SizedBox(height: 16),
                          _buildTurnSection(),
                          const SizedBox(height: 16),
                          _buildNamesSection(),
                          const SizedBox(height: 24),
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
              'GET READY',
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

  Widget _buildPlayerCount() {
    return _whitePanel(
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.arcadeYellow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.arcadeYellow,
            width: 2,
          ),
        ),
        child: Text(
          '2 PLAYERS',
          style: GoogleFonts.outfit(
            color: AppColors.arcadeText,
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildColorSection() {
    return _whitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('CHOOSE YOUR COLOR'),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(_colors.length, (index) {
              final selected = _selectedColor == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _colors[index],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? Colors.white : _colors[index],
                      width: selected ? 4 : 2,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: _colors[index].withValues(alpha: 0.45),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, color: Colors.white)
                      : null,
                ),
              );
            }),
          ),
        ],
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
              _turnChip(false, 'RANDOM', Icons.shuffle_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _turnChip(bool playerStarts, String label, IconData icon) {
    final selected = _player1Starts == playerStarts;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _player1Starts = playerStarts),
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

  Widget _buildNamesSection() {
    return _whitePanel(
      child: Column(
        children: [
          _nameField(_player1Controller, 'PLAYER 1'),
          const SizedBox(height: 12),
          _nameField(_player2Controller, 'PLAYER 2'),
        ],
      ),
    );
  }

  Widget _nameField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      style: GoogleFonts.outfit(
        color: AppColors.arcadeText,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          color: AppColors.arcadeTextMuted,
          fontWeight: FontWeight.w700,
        ),
        filled: true,
        fillColor: AppColors.arcadeCardSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.arcadeCardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.arcadeCardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.arcadeBlueMid,
            width: 2,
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
        onPressed: _startGame,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.arcadeGreen,
          foregroundColor: Colors.white,
          elevation: 8,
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
              'START GAME',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startGame() {
    final player1Name = _player1Controller.text.trim();
    final player2Name = _player2Controller.text.trim();
    final player1 = widget.player.copyWith(
      username: player1Name.isEmpty ? widget.player.username : player1Name,
    );
    final player2 = Player(
      id: 'pass_and_play_p2',
      username: player2Name.isEmpty ? 'Player 2' : player2Name,
      profileImage: 'assets/images/default_avatar.png',
      coins: 0,
      diamonds: 0,
      wins: 0,
      losses: 0,
      averageScore: 0,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
      usernameSet: true,
    );
    final startsPlayer1 = _player1Starts || Random().nextBool();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PassAndPlayScreen(
          player1: player1,
          player2: player2,
          gridSize: _gridSize,
          player1LineColor: _colors[_selectedColor],
          player2LineColor: _colors[(_selectedColor + 1) % _colors.length],
          initialTurn: startsPlayer1,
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
