import 'package:flutter/material.dart';

class AnimatedNavigator {
  //is me Fade +slide he

  static void navigateWithFadeAndSlide(BuildContext context, Widget screen, {bool opaque = true}) {
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: opaque,
        barrierColor: opaque ? null : Colors.transparent,
        transitionDuration: Duration(milliseconds: 500), // Animation Speed
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, 0.1), // Neeche se slide hoke aaye
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
      ),
    );
  }

  /// Slide Transition (Right to Left)
  static void navigateWithSlide(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => Container(
          color: Colors.transparent,
          child: screen,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: Offset(1, 0), // Start from right
              end: Offset(0, 0),
            ).animate(animation),
            child: child,
          );
        },
      ),
    );
  }

  /// Fade Transition (Smooth & Clean)
  static void navigateWithFade(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  /// Scale Transition (Zoom Effect)
  static void navigateWithScale(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: animation,
            child: child,
          );
        },
      ),
    );
  }

  /// Flip (Card Style) Transition
  static void navigateWithFlip(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: 700),
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return RotationTransition(
            turns: Tween(begin: 0.5, end: 1.0).animate(animation),
            child: child,
          );
        },
      ),
    );
  }
}
