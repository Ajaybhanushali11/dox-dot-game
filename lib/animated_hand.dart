import 'package:flutter/material.dart';

class AnimatedHand extends StatefulWidget {
  final Offset start;
  final Offset end;

  const AnimatedHand(
      {super.key,
      required this.start,
      required this.end,
      required bool showTapIcon});

  @override
  State<AnimatedHand> createState() => _AnimatedHandState();
}

class _AnimatedHandState extends State<AnimatedHand>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _position;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);

    _position = Tween<Offset>(
      begin: widget.start,
      end: widget.end,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _position,
      builder: (context, child) {
        return Positioned(
          left: _position.value.dx - 24,
          top: _position.value.dy - 24,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Image.asset(
                'assets/images/hand.png'), //  Place your hand image here
          ),
        );
      },
    );
  }
}
