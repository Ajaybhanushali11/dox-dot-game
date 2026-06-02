import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vmath;

class Line {
  final vmath.Vector2 start;
  final vmath.Vector2 end;
  final Color color;

  Line({required this.start, required this.end, required this.color});
  // ✅ New copyWith method to create a modified copy of Line
  Line copyWith({Color? color}) {
    return Line(
      start: this.start,
      end: this.end,
      color: color ?? this.color,
    );
  }
}
