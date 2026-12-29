import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/arcade_background.dart';

class WaitingScreenUI extends StatefulWidget {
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
  State<WaitingScreenUI> createState() => _WaitingScreenUIState();
}

class _WaitingScreenUIState extends State<WaitingScreenUI>
    with TickerProviderStateMixin {
  Timer? _searchTimer;
  int _searchIndex = 0;
  late AnimationController _pulseController;
  late AnimationController _vsController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _vsScaleAnimation;

  final List<String> _fakeInitials = ['A', 'M', 'R', 'S', 'P', 'J', 'K', 'N'];
  final List<Color> _fakeColors = [
    const Color(0xFF1565C0),
    const Color(0xFF0D47A1),
    const Color(0xFF1976D2),
    const Color(0xFF0277BD),
    const Color(0xFF01579B),
    const Color(0xFF0288D1),
  ];

  final List<String> _tips = [
    'Tip: Complete boxes to earn extra turns!',
    'Tip: Try to avoid giving the 3rd line of a box',
    'Tip: Think ahead - plan your moves!',
    'Tip: Corner boxes are often the hardest to defend',
    'Tip: Force your opponent into making chains',
  ];
  late String _currentTip;

  @override
  void initState() {
    super.initState();
    _currentTip = _tips[Random().nextInt(_tips.length)];

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _vsController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _vsScaleAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _vsController, curve: Curves.easeInOut),
    );

    _searchTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      setState(() {
        _searchIndex = (_searchIndex + 1) % _fakeInitials.length;
      });
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _pulseController.dispose();
    _vsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.2,
            colors: [
              Color(0xFF1976D2), // Lighter blue center
              Color(0xFF0D47A1), // Medium blue
              Color(0xFF0A1628), // Very dark blue edge
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              // Top bar with coins/diamonds
              _buildTopBar(),
              const SizedBox(height: 24),
              // Game title badge
              _buildTitleBadge(),
              const Spacer(flex: 2),
              // VS Section with player avatars
              _buildVsSection(),
              const Spacer(flex: 1),
              // Entry fee / coins section
              _buildEntryFeeSection(),
              const Spacer(flex: 1),
              // Room code section
              _buildRoomCodeSection(),
              const SizedBox(height: 16),
              // Searching indicator
              _buildSearchingIndicator(),
              const Spacer(flex: 1),
              // Tip text
              _buildTipSection(),
              const SizedBox(height: 12),
              // Cancel button
              _buildCancelButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _buildCurrencyChip(
            icon: Icons.monetization_on,
            iconColor: const Color(0xFFFFD54F),
            value: '${widget.entryFee}',
            bgColor: const Color(0xFF1B5E20).withValues(alpha: 0.6),
          ),
          const SizedBox(width: 10),
          _buildCurrencyChip(
            icon: Icons.diamond,
            iconColor: const Color(0xFF4FC3F7),
            value: '500',
            bgColor: const Color(0xFF0D47A1).withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyChip({
    required IconData icon,
    required Color iconColor,
    required String value,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon == Icons.monetization_on
              ? const GoldCoinIcon(size: 20)
              : Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFCA28), width: 2.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFCA28).withValues(alpha: 0.3),
            blurRadius: 12,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'DOTS & BOXES',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFFCA28),
              letterSpacing: 2,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 4,
                  offset: Offset(1, 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFCA28),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'CLASSIC MODE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Player 1 (You)
          _buildPlayerAvatar(
            label: 'You',
            initial: 'Y',
            color: const Color(0xFF1565C0),
            borderColor: const Color(0xFFFFCA28),
            playerNumber: 1,
            isSearching: false,
          ),
          const SizedBox(width: 24),
          // VS text
          AnimatedBuilder(
            animation: _vsScaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _vsScaleAnimation.value,
                child: child,
              );
            },
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFFFFD54F), Color(0xFFFF8F00), Color(0xFFFFD54F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(bounds),
              child: const Text(
                'VS',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 3,
                  shadows: [
                    Shadow(
                      color: Colors.black45,
                      blurRadius: 6,
                      offset: Offset(2, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          // Player 2 (Opponent - searching)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: _buildPlayerAvatar(
              key: ValueKey(_searchIndex),
              label: 'Searching...',
              initial: _fakeInitials[_searchIndex],
              color: _fakeColors[_searchIndex % _fakeColors.length],
              borderColor: Colors.white.withValues(alpha: 0.5),
              playerNumber: 2,
              isSearching: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerAvatar({
    Key? key,
    required String label,
    required String initial,
    required Color color,
    required Color borderColor,
    required int playerNumber,
    required bool isSearching,
  }) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Player number badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFFFCA28),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star, color: const Color(0xFFFF8F00), size: 12),
              const SizedBox(width: 2),
              Text(
                '$playerNumber',
                style: const TextStyle(
                  color: Color(0xFF0D47A1),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Avatar circle
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: isSearching ? _pulseAnimation.value : 1.0,
              child: child,
            );
          },
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 3),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.4),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 38,
              backgroundColor: color,
              child: isSearching
                  ? Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : const Icon(Icons.person, color: Colors.white, size: 40),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Name
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: isSearching ? 0.7 : 1.0),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildEntryFeeSection() {
    return Column(
      children: [
        const GoldCoinIcon(size: 40),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0D47A1).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFFFFCA28).withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Text(
            '${widget.entryFee}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoomCodeSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.vpn_key_rounded, color: Color(0xFFFFCA28), size: 18),
          const SizedBox(width: 8),
          Text(
            widget.roomId,
            style: const TextStyle(
              color: Color(0xFFFFCA28),
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: widget.roomId));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Room code copied!'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.copy, color: Colors.white70, size: 16),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: widget.onShare,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.share, color: Colors.white70, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchingIndicator() {
    return Column(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(
              const Color(0xFFFFCA28).withValues(alpha: 0.8),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Waiting for opponent...',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildTipSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Text(
        _currentTip,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.5),
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: widget.onCancel,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
        child: const Text(
          'Cancel',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
