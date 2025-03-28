import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  final List<Color> centerColors;
  final List<Color> cornerColors;
  final Widget child;

  const GradientBackground({
    Key? key,
    required this.centerColors,
    required this.cornerColors,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Generate dynamic stops
    List<Color> allColors = [...centerColors, ...cornerColors];
    List<double> stops = List.generate(
      allColors.length,
      (index) => index / (allColors.length - 1),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.5,
          colors: allColors,
          stops: stops,
        ),
      ),
      child: child,
    );
  }
}
