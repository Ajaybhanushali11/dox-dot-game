
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../audio/audio_manager.dart';
import '../provider/cosmetics_provider.dart';
import '../theme/app_colors.dart';
import 'audio_helper.dart';

class FloatingMenu extends StatefulWidget {
  final VoidCallback onRestart;
  final VoidCallback onBack;
  final bool showPauseMenu;
  final bool isMultiplayerMode;
  final ValueChanged<bool>? onMenuToggle;

  const FloatingMenu({
    super.key,
    required this.onRestart,
    required this.onBack,
    this.showPauseMenu = true,
    this.isMultiplayerMode = false,
    this.onMenuToggle,
  });

  @override
  State<FloatingMenu> createState() => _FloatingMenuState();
}

class _FloatingMenuState extends State<FloatingMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool isVolumeOn = true;
  bool isMusicOn = true;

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
      widget.onMenuToggle?.call(false);
    } else {
      _controller.forward();
      widget.onMenuToggle?.call(true);
    }
  }

  void toggleVolume() {
    setState(() {
      isVolumeOn = !isVolumeOn;
      AudioManager.isSoundEnabled = isVolumeOn;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cosmetics = Provider.of<CosmeticsProvider>(context);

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
                  child: _buildPausePanel(cosmetics),
                ),
                FloatingActionButton(
                  onPressed: toggleMenu,
                  backgroundColor: Colors.blue.shade900,
                  heroTag: 'menuButton',
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Icon(
                        _controller.isCompleted
                            ? Icons.close
                            : Icons.settings_rounded,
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

  Widget _buildPausePanel(CosmeticsProvider cosmetics) {
    final bool voiceChatOn = !cosmetics.muteOpponent;

    return Container(
      width: 264,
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
              color: widget.isMultiplayerMode
                  ? AppColors.arcadeBlueMid
                  : AppColors.arcadeRed,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isMultiplayerMode
                      ? Icons.settings_rounded
                      : Icons.pause_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.isMultiplayerMode ? 'SETTINGS' : 'PAUSED',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _pauseAction(
            icon: Icons.play_arrow_rounded,
            label: widget.isMultiplayerMode ? 'BACK TO GAME' : 'RESUME',
            color: AppColors.arcadeGreen,
            onTap: toggleMenu,
          ),
          const SizedBox(height: 10),
          _pauseToggle(
            icon: isVolumeOn
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            label: 'Game Sound',
            value: isVolumeOn,
            onChanged: (_) => toggleVolume(),
          ),
          const SizedBox(height: 8),
          _pauseToggle(
            icon: voiceChatOn
                ? Icons.record_voice_over_rounded
                : Icons.voice_over_off_rounded,
            label: 'Voice / Chat Sound',
            value: voiceChatOn,
            onChanged: (value) => cosmetics.setMuteOpponent(!value),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (!widget.isMultiplayerMode) ...[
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
              ],
              Expanded(
                child: _pauseAction(
                  icon: Icons.logout_rounded,
                  label: 'LEAVE',
                  color: AppColors.arcadeRed,
                  onTap: () {
                    toggleMenu();
                    widget.onBack();
                  },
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
