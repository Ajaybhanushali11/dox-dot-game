import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/audio_manager.dart';
import '../provider/cosmetics_provider.dart';
import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import '../service/player_feature_service.dart';
import '../theme/theme_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';
import '../widgets/glass_toast.dart';

class ArcadeEquipmentScreen extends StatelessWidget {
  const ArcadeEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cosmetics = context.watch<CosmeticsProvider>();
    final categories = <String, List<String>>{
      'Avatar': ['avatar_default', 'avatar_red', 'avatar_gold'],
      'Frame': ['frame_cyan', 'frame_gold', 'frame_crimson'],
      'Box': ['box_emerald', 'box_amber', 'box_purple'],
      'Line': ['line_cyan', 'line_gold', 'line_emerald'],
    };
    return ArcadeBackground(
      child: SafeArea(
        child: Column(
          children: [
            const TopCurrencyHeader(),
            const SizedBox(height: 8),
            Text('EQUIPMENT',
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: categories.entries.map((entry) {
                  return _category(context, entry.key, entry.value, cosmetics);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _category(BuildContext context, String category, List<String> ids,
      CosmeticsProvider cosmetics) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(category,
              style: GoogleFonts.outfit(
                  color: AppColors.arcadeText,
                  fontWeight: FontWeight.w900,
                  fontSize: 17)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: ids.map((id) {
              final owned = cosmetics.isOwned(id);
              final equipped = cosmetics.isEquipped(category, id);
              return GestureDetector(
                onTap: owned
                    ? () async {
                        await cosmetics.equipItem(category, id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$category equipped')));
                        }
                      }
                    : null,
                child: Container(
                  width: 92,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: equipped
                        ? AppColors.arcadeBlueMid.withValues(alpha: 0.12)
                        : AppColors.arcadeCardSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: equipped
                            ? AppColors.arcadeBlueMid
                            : AppColors.arcadeCardBorder,
                        width: equipped ? 2 : 1),
                  ),
                  child: Column(
                    children: [
                      Icon(
                          category == 'Avatar'
                              ? Icons.person_rounded
                              : category == 'Frame'
                                  ? Icons.crop_square_rounded
                                  : category == 'Box'
                                      ? Icons.grid_view_rounded
                                      : Icons.timeline_rounded,
                          color: owned
                              ? AppColors.arcadeText
                              : AppColors.arcadeTextMuted,
                          size: 32),
                      const SizedBox(height: 6),
                      Text(owned ? (equipped ? 'Equipped' : 'Owned') : 'Locked',
                          style: GoogleFonts.inter(
                              color: owned
                                  ? AppColors.arcadeText
                                  : AppColors.arcadeTextMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class ArcadeShopScreen extends StatefulWidget {
  const ArcadeShopScreen({super.key});

  @override
  State<ArcadeShopScreen> createState() => _ArcadeShopScreenState();
}

class _ArcadeShopScreenState extends State<ArcadeShopScreen> {
  final _items = const [
    ('avatar_gold', 'Gold Avatar', 500),
    ('frame_gold', 'Gold Frame', 350),
    ('box_amber', 'Amber Box', 300),
    ('line_gold', 'Gold Line', 250),
  ];

  Future<void> _buy(String id, int price) async {
    final playerProvider = context.read<PlayerProvider>();
    final cosmeticsProvider = context.read<CosmeticsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final player = playerProvider.currentPlayer;
    if (player == null || player.coins < price) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Not enough coins')));
      return;
    }
    try {
      final data = await PlayerFeatureService().purchaseCosmetic(id, price);
      await cosmeticsProvider.unlockItem(id);
      await playerProvider.updatePlayerStats(coins: data['coins']);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      return;
    }
    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text('Item unlocked')));
  }

  @override
  Widget build(BuildContext context) {
    final cosmetics = context.watch<CosmeticsProvider>();
    return ArcadeBackground(
      child: SafeArea(
        child: Column(
          children: [
            const TopCurrencyHeader(),
            Text('SHOP',
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900)),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.88),
                itemCount: _items.length,
                itemBuilder: (_, index) {
                  final item = _items[index];
                  final owned = cosmetics.isOwned(item.$1);
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.arcadeCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.arcadeCardBorder),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.auto_awesome_rounded,
                            color: AppColors.goldStart, size: 46),
                        const SizedBox(height: 10),
                        Text(item.$2,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                                color: AppColors.arcadeText,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        GamePillButton(
                          label: owned ? 'OWNED' : 'BUY · ${item.$3}',
                          onTap: owned ? null : () => _buy(item.$1, item.$3),
                          height: 42,
                          borderRadius: 14,
                          startColor: AppColors.arcadeGreen,
                          endColor: const Color(0xFF17A852),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ArcadeRewardsScreen extends StatefulWidget {
  const ArcadeRewardsScreen({super.key});

  @override
  State<ArcadeRewardsScreen> createState() => _ArcadeRewardsScreenState();
}

class _ArcadeRewardsScreenState extends State<ArcadeRewardsScreen>
    with TickerProviderStateMixin {
  final _service = PlayerFeatureService();
  Map<String, dynamic>? _missions;
  bool _loading = true;
  late AnimationController _wheelController;
  late AnimationController _coinController;
  double _wheelTurns = 0;
  double _wheelStartTurns = 0;
  double _wheelEndTurns = 0;
  bool _spinning = false;
  bool _showPrizeCoins = false;
  Timer? _cooldownTimer;
  Timer? _coinTimer;
  Duration _spinCooldown = Duration.zero;

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _loadSpinStatus();
    _load();
  }

  Future<void> _loadSpinStatus() async {
    try {
      final status = await _service.getLuckySpinStatus();
      if (!mounted) return;
      final seconds = (status['remainingSeconds'] as num?)?.toInt() ?? 0;
      setState(() => _spinCooldown = Duration(seconds: seconds));
      _startCooldownTimer();
    } catch (_) {}
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    if (_spinCooldown <= Duration.zero) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_spinCooldown.inSeconds <= 1) {
        _cooldownTimer?.cancel();
        setState(() => _spinCooldown = Duration.zero);
      } else {
        setState(() => _spinCooldown -= const Duration(seconds: 1));
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _coinTimer?.cancel();
    _wheelController.dispose();
    _coinController.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    if (_spinning) return;
    setState(() => _spinning = true);
    try {
      final data = await _service.spinLuckyWheel();
      final prizeIndex = (data['prizeIndex'] as num).toInt();
      final prize = data['prize'] as Map<String, dynamic>;
      _wheelStartTurns = _wheelTurns;
      _wheelEndTurns = _wheelTurns + 5 + ((6 - prizeIndex) * (1 / 6));
      await _wheelController.forward(from: 0);
      _wheelTurns = _wheelEndTurns;
      if (!mounted) return;
      setState(() => _showPrizeCoins = true);
      _coinController.forward(from: 0);
      _coinTimer?.cancel();
      _coinTimer = Timer(const Duration(milliseconds: 950), () {
        if (mounted) setState(() => _showPrizeCoins = false);
      });
      context.read<PlayerProvider>().updatePlayerStats(
            coins: data['coins'],
            diamonds: data['diamonds'],
          );
      final label = prize['type'] == 'diamonds'
          ? '${prize['amount']} diamonds'
          : '${prize['amount']} coins';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You won $label!')),
      );
      final nextSpinAt = DateTime.tryParse(
        data['nextSpinAt']?.toString() ?? '',
      );
      if (nextSpinAt != null) {
        setState(() => _spinCooldown = nextSpinAt.difference(DateTime.now()));
        _startCooldownTimer();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _spinning = false);
    }
  }

  String _formatCooldown() {
    final hours = _spinCooldown.inHours;
    final minutes = _spinCooldown.inMinutes.remainder(60);
    final seconds = _spinCooldown.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    try {
      final data = await _service.getMissions();
      if (!mounted) return;
      setState(() {
        _missions = data['missions'] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _claim(String id) async {
    try {
      final data = await _service.claimMission(id);
      if (!mounted) return;
      context.read<PlayerProvider>().updatePlayerStats(coins: data['coins']);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _claimDaily() async {
    try {
      final data = await _service.claimDailyReward();
      if (!mounted) return;
      context.read<PlayerProvider>().updatePlayerStats(
            coins: data['totalCoins'],
            diamonds: data['totalDiamonds'],
          );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text('Daily reward claimed: ${data['coinsAwarded']} coins')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openLeaderboard() async {
    final player = context.read<PlayerProvider>().currentPlayer;
    if (player == null ||
        player.id.isEmpty ||
        player.id == 'guest' ||
        player.id == 'local_player') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to view the leaderboard.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final socketService = context.read<SocketService>();
    var connected =
        socketService.isConnected && socketService.socket?.connected == true;
    if (!connected) {
      showGlassToast(
        context,
        'Checking connection...',
        duration: const Duration(seconds: 2),
      );
      try {
        connected = await socketService.ensureConnected(player.id);
      } catch (error) {
        debugPrint('Leaderboard connection check failed: $error');
        connected = false;
      } finally {
        GlassToast.dismiss();
      }
    }

    if (!mounted) return;
    if (!connected) {
      showGlassToast(
        context,
        'Could not reach the online server. Check your connection and try again.',
        duration: const Duration(seconds: 2),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ArcadeLeaderboardScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missions = _missions;
    return ArcadeBackground(
      child: SafeArea(
        child: Column(
          children: [
            const TopCurrencyHeader(),
            Text('DAILY MISSIONS',
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900)),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF263238), Color(0xFF102A43)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFFFFD54F),
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 14,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 34, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFD54F),
                                      Color(0xFFFF8F00),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: Colors.white70, width: 2),
                                ),
                                child: Text(
                                  'WHEEL OF COINS',
                                  style: GoogleFonts.outfit(
                                    color: const Color(0xFF102A43),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: 250,
                                height: 250,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _wheelController,
                                      builder: (_, __) {
                                        final turns = _spinning
                                            ? (_wheelStartTurns +
                                                (_wheelEndTurns -
                                                        _wheelStartTurns) *
                                                    Curves.easeOutCubic
                                                        .transform(
                                                            _wheelController
                                                                .value))
                                            : _wheelTurns;
                                        return Transform.rotate(
                                          angle: turns * math.pi * 2,
                                          child: CustomPaint(
                                            size: const Size(230, 230),
                                            painter: _LuckyWheelPainter(),
                                          ),
                                        );
                                      },
                                    ),
                                    Container(
                                      width: 54,
                                      height: 54,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFF176),
                                            Color(0xFFFFB300),
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white, width: 3),
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Color(0xFF102A43),
                                      ),
                                    ),
                                    Positioned(
                                      top: 0,
                                      child: Container(
                                        width: 24,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE53935),
                                          borderRadius: BorderRadius.vertical(
                                            bottom: Radius.circular(9),
                                          ),
                                          border: Border.all(
                                              color: Colors.white70, width: 2),
                                        ),
                                      ),
                                    ),
                                    if (_showPrizeCoins)
                                      AnimatedBuilder(
                                        animation: _coinController,
                                        builder: (_, __) {
                                          final progress = Curves.easeOut
                                              .transform(_coinController.value);
                                          return Stack(
                                            clipBehavior: Clip.none,
                                            children: List.generate(10, (i) {
                                              final angle =
                                                  (math.pi * 2 * i / 10) -
                                                      (math.pi / 2);
                                              final distance =
                                                  28 + progress * 82;
                                              final left = 125 +
                                                  math.cos(angle) * distance;
                                              final top = 125 +
                                                  math.sin(angle) * distance -
                                                  progress * 18;
                                              final scale =
                                                  (1 - (progress * 0.35))
                                                      .clamp(0.55, 1.0);
                                              final opacity = (1 - progress)
                                                  .clamp(0.0, 1.0);
                                              return Positioned(
                                                left: left - 10,
                                                top: top - 10,
                                                child: Opacity(
                                                  opacity: opacity,
                                                  child: Transform.scale(
                                                    scale: scale,
                                                    child: const GoldCoinIcon(
                                                        size: 20),
                                                  ),
                                                ),
                                              );
                                            }),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_spinCooldown > Duration.zero)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Next spin in ${_formatCooldown()}',
                                    style: GoogleFonts.robotoMono(
                                      color: AppColors.goldStart,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              GamePillButton(
                                label: _spinning
                                    ? 'SPINNING...'
                                    : _spinCooldown > Duration.zero
                                        ? 'COME BACK LATER'
                                        : 'SPIN',
                                icon: Icons.casino_rounded,
                                onTap:
                                    _spinning || _spinCooldown > Duration.zero
                                        ? null
                                        : _spin,
                                startColor: const Color(0xFFFFD54F),
                                endColor: const Color(0xFFFF8F00),
                              ),
                            ],
                          ),
                        ),
                        GamePillButton(
                          label: 'CLAIM DAILY REWARD',
                          icon: Icons.card_giftcard_rounded,
                          onTap: _claimDaily,
                          startColor: AppColors.arcadeGreen,
                          endColor: const Color(0xFF17A852),
                        ),
                        const SizedBox(height: 14),
                        _mission('matchesPlayed', 'Play 3 matches', 3, 100,
                            missions),
                        _mission(
                            'boxesMade', 'Make 10 boxes', 10, 120, missions),
                        _mission(
                            'matchesWon', 'Win 2 matches', 2, 150, missions),
                        const SizedBox(height: 12),
                        GamePillButton(
                          label: 'WEEKLY LEADERBOARD',
                          icon: Icons.emoji_events_rounded,
                          onTap: _openLeaderboard,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mission(String id, String title, int target, int reward,
      Map<String, dynamic>? data) {
    final progress = (data?[id] as num?)?.toInt() ?? 0;
    final claimed = (data?['claimed'] as Map?)?[id] == true;
    final complete = progress >= target;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.outfit(
                  color: AppColors.arcadeText,
                  fontWeight: FontWeight.w800,
                  fontSize: 16)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (progress / target).clamp(0.0, 1.0).toDouble(),
            color: AppColors.goldStart,
            backgroundColor: AppColors.arcadeCardBorder,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('$progress / $target',
                  style: GoogleFonts.inter(color: AppColors.arcadeTextMuted)),
              const Spacer(),
              GamePillButton(
                label: claimed
                    ? 'CLAIMED'
                    : complete
                        ? 'CLAIM +$reward'
                        : '+$reward',
                onTap: complete && !claimed ? () => _claim(id) : null,
                height: 38,
                borderRadius: 12,
                startColor: AppColors.arcadeGreen,
                endColor: const Color(0xFF17A852),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LuckyWheelPainter extends CustomPainter {
  static const labels = [
    '25',
    '50',
    '💎1',
    '100',
    '250',
    '💎5',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final colors = [
      const Color(0xFFFFC928),
      const Color(0xFF35C9FF),
      const Color(0xFF9C27B0),
      const Color(0xFF35D07F),
      const Color(0xFFFF6B6B),
      const Color(0xFF5C6BC0),
    ];
    final segment = (math.pi * 2) / labels.length;

    for (var i = 0; i < labels.length; i++) {
      final paint = Paint()..color = colors[i];
      final start = -math.pi / 2 + i * segment;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        segment,
        true,
        paint,
      );

      final angle = start + segment / 2;
      final textRadius = radius * 0.68;
      final textCenter = Offset(
        center.dx + math.cos(angle) * textRadius,
        center.dy + math.sin(angle) * textRadius,
      );
      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        textCenter - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ArcadeLeaderboardScreen extends StatefulWidget {
  const ArcadeLeaderboardScreen({super.key});

  @override
  State<ArcadeLeaderboardScreen> createState() =>
      _ArcadeLeaderboardScreenState();
}

enum _LeaderboardPeriod { day, week, month, year, all }

class _ArcadeLeaderboardScreenState extends State<ArcadeLeaderboardScreen> {
  final _service = PlayerFeatureService();
  List<dynamic> _players = [];
  int? _rank;
  bool _loading = true;
  String? _loadError;
  _LeaderboardPeriod _period = _LeaderboardPeriod.week;

  static const _tabs = <(_LeaderboardPeriod, String)>[
    (_LeaderboardPeriod.day, 'Day'),
    (_LeaderboardPeriod.week, 'Week'),
    (_LeaderboardPeriod.month, 'Month'),
    (_LeaderboardPeriod.year, 'Year'),
    (_LeaderboardPeriod.all, 'All'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final player = context.read<PlayerProvider>().currentPlayer;
      final connected = player != null &&
          player.id.isNotEmpty &&
          player.id != 'guest' &&
          player.id != 'local_player' &&
          await context.read<SocketService>().ensureConnected(player.id);
      if (!connected) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _loadError =
              'Could not reach the online server. Check your connection and try again.';
        });
        return;
      }

      final data = await _service.getWeeklyLeaderboard();
      if (!mounted) return;
      setState(() {
        _players = data['players'] as List<dynamic>? ?? [];
        _rank = data['rank'] as int?;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('Leaderboard load failed: $error');
      setState(() {
        _loading = false;
        _loadError = 'Unable to load leaderboard. Check your connection.';
      });
    }
  }

  int _scoreFor(Map player) {
    final base = (player['weeklyWins'] as num?)?.toInt() ??
        (player['wins'] as num?)?.toInt() ??
        0;
    return switch (_period) {
      _LeaderboardPeriod.day => (base / 7).ceil(),
      _LeaderboardPeriod.week => base,
      _LeaderboardPeriod.month => base * 4,
      _LeaderboardPeriod.year => base * 12,
      _LeaderboardPeriod.all =>
        (player['totalWins'] as num?)?.toInt() ?? base * 15,
    };
  }

  @override
  Widget build(BuildContext context) {
    final currentPlayer = context.watch<PlayerProvider>().currentPlayer;
    final currentUsername = currentPlayer?.username;

    final sortedPlayers = [..._players];
    sortedPlayers
        .sort((a, b) => _scoreFor(b as Map).compareTo(_scoreFor(a as Map)));

    Map? currentEntry;
    int? currentRank = _rank;
    for (var i = 0; i < sortedPlayers.length; i++) {
      final p = sortedPlayers[i] as Map;
      if (p['username']?.toString() == currentUsername) {
        currentEntry = p;
        currentRank = i + 1;
        break;
      }
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Image.asset(
                'assets/images/home_background.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const Positioned.fill(
            child: ColoredBox(color: Color(0x330A1D4A)),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: Row(
                    children: [
                      ArcadeBackButton(
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'LEADERBOARD',
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFFFFC828),
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                shadows: const [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 6,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      _roundHeaderButton(
                        icon: Icons.refresh_rounded,
                        onTap: _load,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Row(
                    children: _tabs.map((tab) {
                      final selected = _period == tab.$1;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _period = tab.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFFD54F),
                                        Color(0xFFFF9800),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    )
                                  : const LinearGradient(
                                      colors: [
                                        Color(0xFF1E56A0),
                                        Color(0xFF11356B),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFFFFF3C4)
                                    : const Color(0xFF4F89D4),
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              tab.$2,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: selected ? Colors.white : Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: const Color(0xFFFFB300),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _loadError != null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _loadError!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white70,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton.icon(
                                    onPressed: _load,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Retry'),
                                  ),
                                ],
                              ),
                            )
                          : sortedPlayers.isEmpty
                              ? Center(
                                  child: Text(
                                    'No leaderboard data yet',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white70,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 10, 12, 12),
                                  itemCount: sortedPlayers.length,
                                  itemBuilder: (_, index) {
                                    final player = sortedPlayers[index] as Map;
                                    final username =
                                        player['username']?.toString() ??
                                            'Player';
                                    final score = _scoreFor(player);
                                    return _LeaderboardRow(
                                      rank: index + 1,
                                      username: username,
                                      score: score,
                                      isCurrent: username == currentUsername,
                                    );
                                  },
                                ),
                ),
                if (currentUsername != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: _LeaderboardRow(
                      rank: currentRank ?? 0,
                      username: currentUsername,
                      score: currentEntry != null ? _scoreFor(currentEntry) : 0,
                      isCurrent: true,
                      isBottomPinned: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundHeaderButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Color(0xFF64B5F6), Color(0xFF1565C0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1565C0).withValues(alpha: 0.42),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.rank,
    required this.username,
    required this.score,
    this.isCurrent = false,
    this.isBottomPinned = false,
  });

  final int rank;
  final String username;
  final int score;
  final bool isCurrent;
  final bool isBottomPinned;

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors;
    final Color borderColor;
    final Color rankColor;

    if (isBottomPinned || isCurrent) {
      gradientColors = const [Color(0xFF00BFA5), Color(0xFF00897B)];
      borderColor = const Color(0xFF80CBC4);
      rankColor = const Color(0xFF00695C);
    } else if (rank == 1) {
      gradientColors = const [Color(0xFFFFCA28), Color(0xFFFF8F00)];
      borderColor = const Color(0xFFFFF8E1);
      rankColor = const Color(0xFF5D3A00);
    } else if (rank == 2) {
      gradientColors = const [Color(0xFFCFD8DC), Color(0xFF78909C)];
      borderColor = const Color(0xFFECEFF1);
      rankColor = const Color(0xFF263238);
    } else if (rank == 3) {
      gradientColors = const [Color(0xFFD78A3E), Color(0xFF8D4E1A)];
      borderColor = const Color(0xFFFFE0B2);
      rankColor = const Color(0xFF3E2723);
    } else {
      gradientColors = const [Color(0xFF1A4F96), Color(0xFF11356B)];
      borderColor = const Color(0xFF4285F4).withValues(alpha: 0.7);
      rankColor = Colors.white;
    }

    final initial =
        username.trim().isNotEmpty ? username.trim()[0].toUpperCase() : '?';

    return Container(
      margin: EdgeInsets.only(bottom: isBottomPinned ? 0 : 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: rank > 0 && rank <= 3 && !isBottomPinned
                ? Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor, width: 2),
                    ),
                    child: Text(
                      '$rank',
                      style: GoogleFonts.outfit(
                        color: rankColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                : Text(
                    rank > 0 ? '$rank' : '-',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white70, width: 1.2),
            ),
            child: Text(
              initial,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Icon(
            Icons.workspace_premium_rounded,
            color: Color(0xFFFFD54F),
            size: 22,
          ),
          const SizedBox(width: 4),
          Text(
            '$score',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class ArcadeSettingsScreen extends StatefulWidget {
  const ArcadeSettingsScreen({super.key});

  @override
  State<ArcadeSettingsScreen> createState() => _ArcadeSettingsScreenState();
}

class _ArcadeSettingsScreenState extends State<ArcadeSettingsScreen> {
  final _service = PlayerFeatureService();
  bool _sound = true;
  bool _backgroundMusic = true;
  bool _vibration = true;
  bool _freeText = true;
  String _language = 'English';
  List<dynamic> _blocked = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final blocked = await _service.getBlockedPlayers();
    if (!mounted) return;
    setState(() {
      _sound = prefs.getBool('sound_enabled') ?? true;
      _backgroundMusic = prefs.getBool('background_music_enabled') ?? true;
      _vibration = prefs.getBool('vibration_enabled') ?? true;
      _freeText = prefs.getBool('free_text_enabled') ?? true;
      _language = prefs.getString('language') ?? 'English';
      _blocked = blocked;
      AudioManager.isSoundEnabled = _sound;
    });
  }

  Future<void> _setPref(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: const Color(0xFF0A1D4A).withValues(alpha: 0.82),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  ArcadeBackButton(
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SETTINGS',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 16),
              _switch('Sound', _sound, (value) {
                setState(() => _sound = value);
                AudioManager.isSoundEnabled = value;
                _setPref('sound_enabled', value);
              }),
              _switch('Background music', _backgroundMusic, (value) {
                setState(() => _backgroundMusic = value);
                _setPref('background_music_enabled', value);
              }),
              _switch('Vibration', _vibration, (value) {
                setState(() => _vibration = value);
                if (value) HapticFeedback.lightImpact();
                _setPref('vibration_enabled', value);
              }),
              _switch('Free text with buddies', _freeText, (value) async {
                setState(() => _freeText = value);
                await _setPref('free_text_enabled', value);
                await _service.setFreeText(value);
              }),
              _settingRow(
                'Language',
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _language,
                    dropdownColor: const Color(0xFF102A43),
                    style: const TextStyle(color: Colors.white),
                    items: const [
                      DropdownMenuItem(
                          value: 'English', child: Text('English')),
                      DropdownMenuItem(value: 'Hindi', child: Text('Hindi')),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      setState(() => _language = value);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('language', value);
                    },
                  ),
                ),
              ),
              _settingRow(
                'Tutorial',
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tutorial will open here')),
                    );
                  },
                  child: const Text('Play'),
                ),
              ),
              _settingRow(
                'Theme',
                TextButton(
                  onPressed: () => context.read<ThemeProvider>().toggleTheme(),
                  child: const Text('Change'),
                ),
              ),
              _settingRow(
                'Privacy Policy',
                TextButton(
                  onPressed: () => _showInfoDialog(
                    'Privacy Policy',
                    'Privacy policy information will be shown here.',
                  ),
                  child: const Text('View'),
                ),
              ),
              _settingRow(
                'Support Email',
                TextButton(
                  onPressed: () => _showInfoDialog(
                    'Support',
                    'support@dotsandboxes.game',
                  ),
                  child: const Text('Compose'),
                ),
              ),
              const SizedBox(height: 18),
              Text('BLOCKED PLAYERS',
                  style: GoogleFonts.outfit(
                      color: AppColors.goldStart, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              if (_blocked.isEmpty)
                const Text('No blocked players',
                    style: TextStyle(color: AppColors.arcadeTextMuted)),
              ..._blocked.map((item) {
                final player = item as Map;
                return ListTile(
                  title: Text(player['username'].toString(),
                      style: const TextStyle(color: AppColors.arcadeText)),
                  trailing: TextButton(
                    child: const Text('Unblock'),
                    onPressed: () async {
                      await _service.unblockPlayer(player['_id'].toString());
                      await _load();
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingRow(String label, Widget action) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                color: AppColors.arcadeText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          action,
        ],
      ),
    );
  }

  void _showInfoDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: SwitchListTile(
        title: Text(label,
            style: GoogleFonts.outfit(
                color: AppColors.arcadeText, fontWeight: FontWeight.w700)),
        value: value,
        activeColor: AppColors.goldStart,
        onChanged: onChanged,
      ),
    );
  }
}
