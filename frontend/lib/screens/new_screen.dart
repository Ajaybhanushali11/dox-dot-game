// Create a new page widget
import 'dart:ui';

import 'package:flutter/material.dart';

class NewScreen extends StatelessWidget {
  final String title;
  final String prize;

  const NewScreen({Key? key, required this.title, required this.prize})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Text(
          'Welcome to $title\nPrize: $prize',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
