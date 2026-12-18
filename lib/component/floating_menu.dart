
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../audio/audio_manager.dart';
import '../theme/app_colors.dart';
import 'audio_helper.dart';

class FloatingMenu extends StatefulWidget {
  final VoidCallback onRestart;
  final VoidCallback onBack;
  final bool showPauseMenu;

  const FloatingMenu({
    super.key,
    required this.onRestart,
    required this.onBack,
    this.showPauseMenu = true,
  });

  @override
  State<FloatingMenu> createState() => _FloatingMenuState();
}

class _FloatingMenuState extends State<FloatingMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool isVolumeOn = true;
  bool isMusicOn = true;
  bool _muteOpponent = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    isVolumeOn = AudioManager.isSoundEnabled;
    isMusicOn = AudioManager.isMusicEnabled;
  }

  void toggleMenu() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  void toggleVolume() {
    setState(() {
      isVolumeOn = !isVolumeOn;
      AudioManager.isSoundEnabled = isVolumeOn;
    });
  }

/*  void toggleMusic() {
    setState(() {
      isMusicOn = !isMusicOn;
      AudioManager.isMusicEnabled = isMusicOn;
      isMusicOn
          ? AudioManager.startBackgroundMusic()
          : AudioManager.stopBackgroundMusic();
    });
  }*/

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (widget.showPauseMenu)
          Positioned(
            bottom: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ScaleTransition(
                  scale: _controller,
                  alignment: Alignment.bottomRight,
                  child: _buildPausePanel(),
                ),
                FloatingActionButton(
                  onPressed: toggleMenu,
                  backgroundColor: Colors.blue.shade900,
                  heroTag: 'menuButton',
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Icon(
                        _controller.isCompleted ? Icons.close : Icons.menu,
                        color: Colors.white,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        Positioned(
          bottom: 20,
          left: 20,
          child: FloatingActionButton(
            onPressed: () {
              AudioHelper.playLineTapSound(true);
              widget.onBack();
            },
            backgroundColor: Colors.red.shade700,
            heroTag: 'backButton',
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildPausePanel() {
    return Container(
      width: 260,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.arcadeRed,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: const Text(
              'PAUSED',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _pauseAction(
            icon: Icons.play_arrow_rounded,
            label: 'RESUME',
            color: AppColors.arcadeGreen,
            onTap: toggleMenu,
          ),
          const SizedBox(height: 10),
          _pauseToggle(
            icon: Icons.volume_up_rounded,
            label: 'Sound',
            value: isVolumeOn,
            onChanged: (_) => toggleVolume(),
          ),
          const SizedBox(height: 8),
          _pauseToggle(
            icon: Icons.person_off_rounded,
            label: 'Mute opponent',
            value: _muteOpponent,
            onChanged: (value) => setState(() => _muteOpponent = value),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _pauseAction(
                  icon: FontAwesomeIcons.rotateRight,
                  label: 'RESTART',
                  color: AppColors.arcadeBlueMid,
                  onTap: () {
                    AudioHelper.playLineTapSound(true);
                    widget.onRestart();
                    toggleMenu();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _pauseAction(
                  icon: Icons.logout_rounded,
                  label: 'LEAVE',
                  color: AppColors.arcadeRed,
                  onTap: widget.onBack,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pauseAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 46,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 3,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pauseToggle({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.arcadeBlueMid, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.arcadeText,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.arcadeGreen,
          ),
        ],
      ),
    );
  }

}
