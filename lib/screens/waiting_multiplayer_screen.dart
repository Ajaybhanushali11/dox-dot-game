import 'package:flutter/material.dart';

import '../models/player.dart';
import '../widgets/avatar_widget.dart';

class MultiplayerWaitingScreen extends StatelessWidget {
  final String roomId;
  final Player you;
  final Player? opponent;
  final int entryFee;
  final Duration elapsed;
  final VoidCallback onCancel;

  const MultiplayerWaitingScreen({
    Key? key,
    required this.roomId,
    required this.you,
    required this.opponent,
    required this.entryFee,
    required this.elapsed,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext c) {
    final timerStr = '00:${elapsed.inSeconds.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: Theme.of(c).scaffoldBackgroundColor,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          children: [
            Image.asset('assets/images/logo2.png', height: 50),
            const SizedBox(height: 12),
            const Text(
              'Snakes & Ladders',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.yellowAccent),
            ),
            const SizedBox(height: 24),
            Text('Entry Amount : ₹$entryFee',
                style:
                    const TextStyle(color: Colors.greenAccent, fontSize: 18)),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _buildAvatar(you.username, you.profileImage),
              const SizedBox(width: 24),
              _buildAvatar(
                opponent?.username ?? 'Friend',
                opponent?.profileImage ?? 'assets/images/default_avatar.png',
                placeholder: opponent == null,
              ),
            ]),
            const SizedBox(height: 24),
            Text('⏱ $timerStr',
                style: const TextStyle(color: Colors.white, fontSize: 20)),
            const SizedBox(height: 16),
            const Text(
              '🔍 SEARCHING FOR PLAYERS...',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: onCancel,
        backgroundColor: Colors.white,
        child: const Icon(Icons.close, color: Colors.black),
      ),
    );
  }

  Widget _buildAvatar(String name, String assetPath,
      {bool placeholder = false}) {
    return Column(
      children: [
        if (placeholder)
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.grey[400],
            child: const Icon(Icons.person_add, size: 40, color: Colors.white70),
          )
        else
          AvatarWidget(
            username: name,
            profileImage: assetPath,
            radius: 36,
          ),
        const SizedBox(height: 8),
        Text(name, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}
