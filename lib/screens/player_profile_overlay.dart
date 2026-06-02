import 'dart:ui';
import 'package:flutter/material.dart';

class PlayerProfileOverlay extends StatelessWidget {
  final String name;
  final String username;
  final String country;
  final int coins;
  final int diamonds;
  final String avatarUrl; // Use AssetImage or NetworkImage
  final VoidCallback onClose;

  const PlayerProfileOverlay({
    super.key,
    required this.name,
    required this.username,
    required this.country,
    required this.coins,
    required this.diamonds,
    required this.avatarUrl,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Material(
      color: Colors.transparent,
      child: Stack(alignment: Alignment.center, children: [
        // Blurred Background
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),
        ),
        Container(
          width: 300,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.red.shade900,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.yellow, width: 3),
            boxShadow: [BoxShadow(blurRadius: 8, color: Colors.black54)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Close button
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: onClose,
                ),
              ),

              // Avatar + Name + Country
              Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundImage: AssetImage(avatarUrl),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              fontSize: 20,
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                      Row(
                        children: [
                          const Icon(Icons.flag, size: 16, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(country,
                              style: const TextStyle(color: Colors.white)),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(Icons.monetization_on,
                              color: Colors.amber, size: 20),
                          const SizedBox(width: 4),
                          Text(coins.toString(),
                              style: const TextStyle(
                                  color: Colors.amber, fontSize: 16)),
                          const SizedBox(width: 12),
                          const Icon(Icons.diamond,
                              color: Colors.cyanAccent, size: 20),
                          const SizedBox(width: 4),
                          Text(diamonds.toString(),
                              style: const TextStyle(
                                  color: Colors.cyanAccent, fontSize: 16)),
                        ],
                      ),
                    ],
                  )
                ],
              ),

              const SizedBox(height: 16),

              // Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: const [
                  StatIcon(icon: Icons.thumb_up, label: "471"),
                  StatIcon(icon: Icons.thumb_down, label: "208"),
                  StatIcon(icon: Icons.emoji_events, label: "3"),
                ],
              ),

              const SizedBox(height: 12),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(Icons.person_add, "Add Buddy"),
                  _actionButton(Icons.chat, "Open Chat"),
                ],
              ),
            ],
          ),
        ),
      ]),
    ));
  }

  static Widget _actionButton(IconData icon, String label) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: Colors.orangeAccent,
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }
}

class StatIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  const StatIcon({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 28, color: Colors.white),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white)),
      ],
    );
  }
}
