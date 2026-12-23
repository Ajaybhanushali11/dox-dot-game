import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../provider/player_provider.dart';
import '../service/player_feature_service.dart';

const wheelRewards = <int>[
  50,
  100,
  50,
  200,
  100,
  300,
  50,
  150,
  500,
  100,
  300,
  50,
  200,
  50,
  100,
  50,
];

class WheelOfCoinsScreen extends StatefulWidget {
  const WheelOfCoinsScreen({super.key});

  @override
  State<WheelOfCoinsScreen> createState() => _WheelOfCoinsScreenState();
}

class _WheelOfCoinsScreenState extends State<WheelOfCoinsScreen>
    with TickerProviderStateMixin {
  final PlayerFeatureService _service = PlayerFeatureService();
  late final AnimationController _controller;
  late final AnimationController _coinController;
  Duration _cooldown = Duration.zero;
  bool _spinning = false;
  bool _showCoinBurst = false;
  Timer? _cooldownTimer;
  double _wheelTurns = 0;
  double _startTurns = 0;
  double _endTurns = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final status = await _service.getLuckySpinStatus();
      if (!mounted) return;
      final seconds = (status['remainingSeconds'] as num?)?.toInt() ?? 0;
      setState(() => _cooldown = Duration(seconds: seconds));
      _startCooldownTimer();
    } catch (_) {}
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    if (_cooldown <= Duration.zero) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_cooldown.inSeconds <= 1) {
        _cooldownTimer?.cancel();
        setState(() => _cooldown = Duration.zero);
      } else {
        setState(() => _cooldown -= const Duration(seconds: 1));
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _controller.dispose();
    _coinController.dispose();
    super.dispose();
  }

  String _formatCooldown() {
    final h = _cooldown.inHours;
    final m = _cooldown.inMinutes.remainder(60);
    final s = _cooldown.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _spin() async {
    if (_spinning || _cooldown > Duration.zero) return;
    setState(() => _spinning = true);
    try {
      final data = await _service.spinLuckyWheel();
      final prizeIndex = (data['prizeIndex'] as num).toInt();
      final reward = (data['prize']['amount'] as num).toInt();
      final segment = 1 / wheelRewards.length;
      final desired = (1 - ((prizeIndex + 0.5) * segment)) % 1;
      final current = _wheelTurns % 1;
      var delta = (desired - current) % 1;
      if (delta < 0) delta += 1;
      _startTurns = _wheelTurns;
      _endTurns = _wheelTurns + 5 + delta;

      await _controller.forward(from: 0);
      _wheelTurns = _endTurns;

      if (!mounted) return;
      context.read<PlayerProvider>().updatePlayerStats(coins: data['coins']);
      setState(() => _showCoinBurst = true);
      await _coinController.forward(from: 0);
      if (!mounted) return;
      setState(() => _showCoinBurst = false);
      final nextSpinAt =
          DateTime.tryParse(data['nextSpinAt']?.toString() ?? '');
      setState(() {
        _cooldown =
            nextSpinAt?.difference(DateTime.now()) ?? const Duration(hours: 24);
      });
      _startCooldownTimer();
      if (!mounted) return;
      Navigator.pop(
        context,
        {
          'reward': reward,
          'coins': data['coins'],
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _spinning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wheelSize = math.min(size.width * 0.88, size.height * 0.48);
    return Scaffold(
      backgroundColor: Colors.black54,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xD9081A2B),
          child: Column(
            children: [
              const SizedBox(height: 18),
              Text(
                'WHEEL OF COINS',
                style: GoogleFonts.outfit(
                  color: const Color(0xFFFFD54F),
                  fontSize: math.min(30, size.width * .075),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  shadows: const [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 3,
                      offset: Offset(2, 3),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: wheelSize,
                height: wheelSize,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (_, __) {
                        final turns = _spinning
                            ? _startTurns +
                                (_endTurns - _startTurns) *
                                    Curves.easeInOutCubic
                                        .transform(_controller.value)
                            : _wheelTurns;
                        return Transform.rotate(
                          angle: turns * math.pi * 2,
                          child: CustomPaint(
                            size: Size(wheelSize, wheelSize),
                            painter: const WheelOfCoinsPainter(),
                          ),
                        );
                      },
                    ),
                    Positioned(
                      top: -8,
                      child: CustomPaint(
                        size: const Size(34, 48),
                        painter: _PointerPainter(),
                      ),
                    ),
                    if (_showCoinBurst)
                      IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _coinController,
                          builder: (_, __) {
                            final progress = Curves.easeOutCubic
                                .transform(_coinController.value);
                            return Stack(
                              clipBehavior: Clip.none,
                              children: List.generate(14, (i) {
                                final angle =
                                    (math.pi * 2 * i / 14) - math.pi / 2;
                                final spread =
                                    18 + progress * (70 + i % 3 * 18);
                                final dx = math.cos(angle) * spread;
                                final dy =
                                    math.sin(angle) * spread - progress * 52;
                                final opacity =
                                    (1 - progress * 0.78).clamp(0.0, 1.0);
                                final scale =
                                    (1 - progress * 0.25).clamp(0.55, 1.0);
                                return Positioned(
                                  left: wheelSize / 2 -
                                      12 +
                                      dx +
                                      progress * (i.isEven ? 28 : -28),
                                  top: wheelSize / 2 - 12 + dy + progress * -30,
                                  child: Opacity(
                                    opacity: opacity,
                                    child: Transform.scale(
                                      scale: scale,
                                      child: const Icon(
                                        Icons.monetization_on_rounded,
                                        color: Color(0xFFFFD54F),
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    GestureDetector(
                      onTap: _spin,
                      child: Container(
                        width: wheelSize * .24,
                        height: wheelSize * .24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFF176), Color(0xFFFFA000)],
                          ),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xAA000000),
                              blurRadius: 10,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Text(
                          _spinning ? '...' : 'SPIN',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF102A43),
                            fontWeight: FontWeight.w900,
                            fontSize: wheelSize * .052,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_cooldown > Duration.zero)
                Text(
                  'NEXT SPIN  ${_formatCooldown()}',
                  style: GoogleFonts.robotoMono(
                    color: const Color(0xFFFFD54F),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                )
              else
                Text(
                  'SPIN READY',
                  style: GoogleFonts.outfit(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 12),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('BACK'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WheelOfCoinsPainter extends CustomPainter {
  const WheelOfCoinsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final segment = math.pi * 2 / wheelRewards.length;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFFFC928)
        ..style = PaintingStyle.fill,
    );

    for (var i = 0; i < wheelRewards.length; i++) {
      final start = -math.pi / 2 + i * segment;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 9),
        start,
        segment,
        true,
        Paint()
          ..color =
              i.isEven ? const Color(0xFF1565C0) : const Color(0xFFFFC928),
      );

      final angle = start + segment / 2;
      final textRadius = (radius - 9) * .67;
      final textCenter = Offset(
        center.dx + math.cos(angle) * textRadius,
        center.dy + math.sin(angle) * textRadius,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: '${wheelRewards[i]}',
          style: TextStyle(
            color: i.isEven ? Colors.white : const Color(0xFF102A43),
            fontSize: math.max(10, size.width * .035),
            fontWeight: FontWeight.w900,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(textCenter.dx, textCenter.dy);
      canvas.rotate(angle + math.pi / 2);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      radius - 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = const Color(0xFFFFD54F),
    );
    canvas.drawCircle(
      center,
      radius - 12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white70,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(2, 4)
      ..quadraticBezierTo(size.width / 2, -8, size.width - 2, 4)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFE082)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
