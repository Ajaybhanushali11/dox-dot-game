import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;

class Line {
  final vmath.Vector2 start;
  final vmath.Vector2 end;
  final Color color;

  Line({required this.start, required this.end, required this.color});
}
