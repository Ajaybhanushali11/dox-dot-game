import 'package:flutter/material.dart';

class WinnerOverlay extends StatelessWidget {
  final String winnerText;

  const WinnerOverlay({Key? key, required this.winnerText}) : super(key: key);

  @override

  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            //  color: Colors.black.withOpacity(0.5), // 🔥 Dark overlay effect
          ),
          Center(
            child: Text(
              winnerText,
              style: const TextStyle(
                fontSize: 48, // ✅ BIG TEXT
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
