import 'dart:async';

import 'package:flutter/material.dart';

import 'tutorial_helper.dart';

class HandGuideOverlay extends StatefulWidget {
  final VoidCallback onTutorialComplete;

  const HandGuideOverlay({Key? key, required this.onTutorialComplete})
      : super(key: key);

  @override
  _HandGuideOverlayState createState() => _HandGuideOverlayState();
}

class _HandGuideOverlayState extends State<HandGuideOverlay> {
  int step = 0;
  List<Offset> positions = [
    Offset(100, 200) / 2, // Pehla move (first dot/line)
    Offset(200, 200) / 2, // Dusra move
    Offset(300, 200) / 2, // Teesra move
  ];

  @override
  void initState() {
    super.initState();
    _startTutorial();
  }

  void _startTutorial() {
    Timer.periodic(Duration(seconds: 2), (timer) {
      if (step < positions.length - 1) {
        setState(() {
          step++; // Hand ko agle position pe move karna
        });
      } else {
        timer.cancel();
        TutorialHelper.setTutorialShown(); // ✅ Tutorial completed
        widget.onTutorialComplete(); // ✅ Remove Hand Guide
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: positions[step].dx,
      top: positions[step].dy,
      child: Icon(Icons.touch_app, size: 50, color: Colors.red), // Hand icon
    );
  }
}
