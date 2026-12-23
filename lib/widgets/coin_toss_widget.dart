import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/player.dart';
import 'avatar_widget.dart';

class CoinTossWidget extends StatefulWidget {
  final Player player1;
  final Player player2;
  final String startingPlayerId;
  final VoidCallback onComplete;

  const CoinTossWidget({
    super.key,
    required this.player1,
    required this.player2,
    required this.startingPlayerId,
    required this.onComplete,
  });

  @override
  State<CoinTossWidget> createState() => _CoinTossWidgetState();
}

class _CoinTossWidgetState extends State<CoinTossWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed) {
        _completed = true;
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startingIsPlayer1 = widget.startingPlayerId == widget.player1.id;
    final winner = startingIsPlayer1 ? widget.player1 : widget.player2;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final p = Curves.easeInOutCubic.transform(_controller.value);
        final toss = Curves.easeOut.transform(
          (_controller.value / 0.72).clamp(0.0, 1.0),
        );
        final airHeight = math.sin(toss * math.pi) * 82;
        final bounce = _controller.value > 0.72
            ? math.sin((_controller.value - 0.72) / 0.28 * math.pi) * 8
            : 0.0;
        final rotations = 5.0 + (1.0 * p);
        final angle = rotations * math.pi * 2 * p;
        final scale = 0.72 +
            (0.28 *
                Curves.easeOutBack.transform(
                  (_controller.value / 0.22).clamp(0.0, 1.0),
                ));
        final reveal = (_controller.value - 0.72).clamp(0.0, 0.28) / 0.28;

        return SizedBox(
          width: double.infinity,
          height: 310,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 18,
                top: 94,
                child: _profile(widget.player1),
              ),
              Positioned(
                right: 18,
                top: 94,
                child: _profile(widget.player2),
              ),
              Positioned(
                top: 18,
                child: Text(
                  'BOTH PLAYERS CONNECTED',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Positioned(
                top: 72 - airHeight - bounce,
                child: Transform.scale(
                  scale: scale,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: _coin(startingIsPlayer1),
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                child: Opacity(
                  opacity: reveal,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF102A43),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFFD54F),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      '${winner.username} gets first turn',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _profile(Player player) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AvatarWidget(
          username: player.username,
          profileImage: player.profileImage,
          radius: 30,
        ),
        const SizedBox(height: 5),
        Text(
          player.username,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _coin(bool player1Side) {
    final player = player1Side ? widget.player1 : widget.player2;
    final initials = player.username.isNotEmpty
        ? player.username.substring(0, 1).toUpperCase()
        : '?';
    return Container(
      width: 92,
      height: 92,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFFFFF2A6), Color(0xFFFFC928), Color(0xFFB77900)],
          stops: [0.0, 0.65, 1.0],
        ),
        border: Border.all(color: const Color(0xFFFFE082), width: 5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 14,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8A5700), width: 2),
        ),
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            color: const Color(0xFF5C3500),
            fontWeight: FontWeight.w900,
            fontSize: 30,
          ),
        ),
      ),
    );
  }
}
