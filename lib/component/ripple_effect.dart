import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

class RestartEffect extends RectangleComponent with HasGameRef {
  RestartEffect()
      : super(
          size: Vector2(400, 400),
          paint: Paint()
            ..color = Colors.black.withValues(alpha: 0), // Pehle invisible
        ) {
    anchor = Anchor.center;
  }

  @override
  Future<void> onLoad() async {
    position = gameRef.size / 2;

    // Pehle fade-in effect (dikhai dega)
    add(
      OpacityEffect.to(
        0.8,
        EffectController(duration: 0.3),
      ),
    );

    // Fir fade-out effect (gayab ho jayega)
    add(
      OpacityEffect.to(
        0.0,
        EffectController(duration: 0.3, startDelay: 0.3),
      )..onComplete = () {
          removeFromParent(); // Effect khatam hone ke baad remove
        },
    );
  }
}
