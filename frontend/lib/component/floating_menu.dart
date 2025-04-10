/*import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class FloatingMenu extends StatefulWidget {
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const FloatingMenu({
    Key? key,
    required this.onRestart,
    required this.onBack,
  }) : super(key: key);

  @override
  _FloatingMenuState createState() => _FloatingMenuState();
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
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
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
    });
  }

  void toggleMusic() {
    setState(() {
      isMusicOn = !isMusicOn;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        /// Floating Action Button for Menu
        Positioned(
          bottom: 40,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ScaleTransition(
                scale: _controller,
                child: Column(
                  children: [
                    _buildFloatingButton(
                      isVolumeOn
                          ? FontAwesomeIcons.volumeUp
                          : FontAwesomeIcons.volumeMute,
                      toggleVolume,
                      heroTag: 'volumeButton',
                    ),
                    SizedBox(height: 10),
                    _buildFloatingButton(
                      isMusicOn ? FontAwesomeIcons.music : FontAwesomeIcons.ban,
                      toggleMusic,
                      heroTag: 'musicButton',
                    ),
                    SizedBox(height: 10),
                    _buildFloatingButton(
                      FontAwesomeIcons.rotateRight,
                      widget.onRestart,
                      heroTag: 'restartButton',
                    ),
                  ],
                ),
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

        /// Back Button
        Positioned(
          bottom: 40,
          left: 20,
          child: FloatingActionButton(
            onPressed: widget.onBack,
            backgroundColor: Colors.red.shade700,
            heroTag: 'backButton',
            child: Icon(Icons.arrow_back, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingButton(IconData icon, VoidCallback onTap,
      {required String heroTag}) {
    return FloatingActionButton(
      mini: true,
      onPressed: onTap,
      backgroundColor: Colors.blue.shade700,
      heroTag: heroTag,
      child: FaIcon(icon, color: Colors.white, size: 20),
    );
  }
}*/
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../audio/audio_manager.dart';
import 'audio_helper.dart';

class FloatingMenu extends StatefulWidget {
  final VoidCallback onRestart;
  final VoidCallback onBack;

  const FloatingMenu({
    Key? key,
    required this.onRestart,
    required this.onBack,
  }) : super(key: key);

  @override
  _FloatingMenuState createState() => _FloatingMenuState();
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
        Positioned(
          bottom: 40,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ScaleTransition(
                scale: _controller,
                child: Column(
                  children: [
                    _buildFloatingButton(
                      isVolumeOn
                          ? FontAwesomeIcons.volumeUp
                          : FontAwesomeIcons.volumeMute,
                      () {
                        AudioHelper.playLineTapSound(true);
                        toggleVolume();
                      },
                      heroTag: 'volumeButton',
                    ),
                    /* const SizedBox(height: 10),
                    _buildFloatingButton(
                      isMusicOn ? FontAwesomeIcons.music : FontAwesomeIcons.ban,
                      toggleMusic,
                      heroTag: 'musicButton',
                    ),*/
                    const SizedBox(height: 10),
                    _buildFloatingButton(
                      FontAwesomeIcons.rotateRight,
                      () {
                        AudioHelper.playLineTapSound(true);
                        widget.onRestart();
                      },
                      heroTag: 'restartButton',
                    ),
                  ],
                ),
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
          bottom: 40,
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

  Widget _buildFloatingButton(IconData icon, VoidCallback onTap,
      {required String heroTag}) {
    return FloatingActionButton(
      mini: true,
      onPressed: onTap,
      backgroundColor: Colors.blue.shade700,
      heroTag: heroTag,
      child: FaIcon(icon, color: Colors.white, size: 20),
    );
  }
}
