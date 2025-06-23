// here are edit to a  play with multiplayer online logic

import 'package:flutter/material.dart';

class PlayWithMultiplayer extends StatefulWidget {
  const PlayWithMultiplayer({super.key});

  @override
  State<PlayWithMultiplayer> createState() => _PlayWithMultiplayerState();
}

class _PlayWithMultiplayerState extends State<PlayWithMultiplayer> {
  @override
  Widget build(BuildContext context) {
    return  Scaffold(
      body: Center(child: Text("play with multiplayer")),
    );
  }
}
