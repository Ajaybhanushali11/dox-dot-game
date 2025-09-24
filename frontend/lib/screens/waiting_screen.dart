import 'package:flutter/material.dart';

class WaitingScreenUI extends StatelessWidget {
  final String roomId;
  final int entryFee;
  final VoidCallback onShare;
  final VoidCallback onCancel;

  const WaitingScreenUI({
    Key? key,
    required this.roomId,
    required this.entryFee,
    required this.onShare,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      backgroundColor: Colors.blue.shade900,
      body: Stack(children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/logo2.png', height: 50),
            const SizedBox(height: 12),
            const Text(
              'Snakes & Ladders',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.yellowAccent,
              ),
            ),
            const SizedBox(height: 30),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white70),
              ),
              child: Column(children: [
                const Text('Room Code:',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 4),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    roomId,
                    style: const TextStyle(
                        color: Colors.yellowAccent,
                        fontSize: 26,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                      icon: const Icon(Icons.share, color: Colors.white),
                      onPressed: onShare),
                  IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.greenAccent),
                      onPressed: onShare),
                ]),
                const SizedBox(height: 4),
                const Text(
                  'Share this room code with friends and ask them to join',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Text(
              'Classic > Entry Amount : ₹$entryFee',
              style: TextStyle(color: Colors.greenAccent, fontSize: 18),
            ),
            const SizedBox(height: 30),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _avatar('You'),
              const SizedBox(width: 40),
              const Text('VS',
                  style: TextStyle(color: Colors.white, fontSize: 30)),
              const SizedBox(width: 40),
              _avatar('+', placeholder: true),
            ]),
            const SizedBox(height: 30),
            const Text(
              '🔍 Searching for players...',
              style: TextStyle(color: Colors.white70, fontSize: 20),
            ),
            const SizedBox(height: 8),
            const Text(
              '⏳ 00:39 remaining',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
          ],
        ),
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Center(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white70)),
              onPressed: onCancel,
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
          ),
        ),
        Positioned(
          top: 40,
          right: 24,
          child: Column(children: const [
            Icon(Icons.volume_off, size: 32, color: Colors.white70),
            SizedBox(height: 16),
            Icon(Icons.music_note, size: 32, color: Colors.white70),
          ]),
        ),
      ]),
    );
  }

  Widget _avatar(String label, {bool placeholder = false}) {
    return Column(children: [
      CircleAvatar(
        radius: 36,
        backgroundColor: placeholder ? Colors.grey[400] : Colors.blueAccent,
        child: placeholder
            ? const Icon(Icons.person_add, size: 40, color: Colors.white70)
            : Text(label[0],
                style: const TextStyle(color: Colors.white, fontSize: 28)),
      ),
      const SizedBox(height: 8),
      Text(placeholder ? 'Friend' : label,
          style: const TextStyle(color: Colors.white)),
    ]);
  }
}
