/*import 'dart:ui';

import 'package:flutter/material.dart';

class HandGuideOverlay extends StatefulWidget {
  final VoidCallback onTutorialComplete;
  final List<Offset> dotPositions;

  const HandGuideOverlay({
    super.key,
    required this.onTutorialComplete,
    required this.dotPositions,
  });

  @override
  State<HandGuideOverlay> createState() => HandGuideOverlayState();
}

class HandGuideOverlayState extends State<HandGuideOverlay>
    with SingleTickerProviderStateMixin {
  int currentStep = 0;
  bool isWaitingForLineDraw = false;

  late AnimationController _controller;
  late Animation<Offset> _positionAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    _startStep();
  }

  void _startStep() {
    if (currentStep >= widget.dotPositions.length - 1) {
      widget.onTutorialComplete();
      return;
    }

    setState(() {
      isWaitingForLineDraw = false;
    });

    _positionAnimation = Tween<Offset>(
      begin: widget.dotPositions[currentStep],
      end: widget.dotPositions[currentStep + 1],
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.forward(from: 0.0).then((_) {
      setState(() {
        isWaitingForLineDraw = true;
      });
    });
  }

  void onLineDrawn() {
    if (isWaitingForLineDraw) {
      setState(() {
        isWaitingForLineDraw = false;
      });
    }
  }

  void _onTap() {
    if (!isWaitingForLineDraw) {
      if (currentStep < widget.dotPositions.length - 1) {
        setState(() {
          currentStep++;
        });
        _startStep();
      } else {
        widget.onTutorialComplete();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Stack(
        children: [
          // Background blur
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),

          // Animated hand icon
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Positioned(
                left: _positionAnimation.value.dx,
                top: _positionAnimation.value.dy,
                child: child!,
              );
            },
            child: const Icon(Icons.pan_tool, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
*/