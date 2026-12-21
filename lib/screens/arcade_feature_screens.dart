import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/audio_manager.dart';
import '../provider/cosmetics_provider.dart';
import '../provider/player_provider.dart';
import '../service/player_feature_service.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough coins')));
      return;
    }
    try {
      final data =
          await PlayerFeatureService().purchaseCosmetic(id, price);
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
                      border:
                          Border.all(color: AppColors.arcadeCardBorder),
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

class _ArcadeRewardsScreenState extends State<ArcadeRewardsScreen> {
  final _service = PlayerFeatureService();
  Map<String, dynamic>? _missions;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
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
          content: Text('Daily reward claimed: ${data['coinsAwarded']} coins')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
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
                        _mission('boxesMade', 'Make 10 boxes', 10, 120,
                            missions),
                        _mission('matchesWon', 'Win 2 matches', 2, 150,
                            missions),
                        const SizedBox(height: 12),
                        GamePillButton(
                          label: 'WEEKLY LEADERBOARD',
                          icon: Icons.emoji_events_rounded,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const ArcadeLeaderboardScreen())),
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
                  style: GoogleFonts.inter(
                      color: AppColors.arcadeTextMuted)),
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

class ArcadeLeaderboardScreen extends StatefulWidget {
  const ArcadeLeaderboardScreen({super.key});

  @override
  State<ArcadeLeaderboardScreen> createState() =>
      _ArcadeLeaderboardScreenState();
}

class _ArcadeLeaderboardScreenState extends State<ArcadeLeaderboardScreen> {
  final _service = PlayerFeatureService();
  List<dynamic> _players = [];
  int? _rank;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _service.getWeeklyLeaderboard();
      if (!mounted) return;
      setState(() {
        _players = data['players'] as List<dynamic>? ?? [];
        _rank = data['rank'] as int?;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUsername =
        context.watch<PlayerProvider>().currentPlayer?.username;
    return ArcadeBackground(
      child: SafeArea(
        child: Column(
          children: [
            const TopCurrencyHeader(),
            Text('WEEKLY LEADERBOARD',
                style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
            if (_rank != null)
              Text('Your rank: $_rank',
                  style: GoogleFonts.inter(
                      color: AppColors.goldStart,
                      fontWeight: FontWeight.w800)),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _players.length,
                      itemBuilder: (_, index) {
                        final player = _players[index] as Map;
                        final isCurrent =
                            player['username']?.toString() == currentUsername;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppColors.cyanGlow.withValues(alpha: 0.22)
                                : index < 3
                                ? AppColors.goldStart.withValues(alpha: 0.16)
                                : AppColors.arcadeCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: isCurrent
                                    ? AppColors.cyanGlow
                                    : index < 3
                                    ? AppColors.goldStart
                                    : AppColors.arcadeCardBorder),
                          ),
                          child: Row(
                            children: [
                              Text('${index + 1}',
                                  style: GoogleFonts.outfit(
                                      color: AppColors.arcadeText,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(player['username'].toString(),
                                    style: GoogleFonts.outfit(
                                        color: AppColors.arcadeText,
                                        fontWeight: FontWeight.w800)),
                              ),
                              Text('${player['weeklyWins']} wins',
                                  style: GoogleFonts.inter(
                                      color: AppColors.goldStart,
                                      fontWeight: FontWeight.w800)),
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

class ArcadeSettingsScreen extends StatefulWidget {
  const ArcadeSettingsScreen({super.key});

  @override
  State<ArcadeSettingsScreen> createState() => _ArcadeSettingsScreenState();
}

class _ArcadeSettingsScreenState extends State<ArcadeSettingsScreen> {
  final _service = PlayerFeatureService();
  bool _sound = true;
  bool _vibration = true;
  bool _freeText = true;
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
      _vibration = prefs.getBool('vibration_enabled') ?? true;
      _freeText = prefs.getBool('free_text_enabled') ?? true;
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
      body: ArcadeBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.arcadeCard,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.arcadeText,
                    ),
                  ),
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
            const SizedBox(height: 18),
            Text('BLOCKED PLAYERS',
                style: GoogleFonts.outfit(
                    color: AppColors.goldStart,
                    fontWeight: FontWeight.w900)),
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
                color: AppColors.arcadeText,
                fontWeight: FontWeight.w700)),
        value: value,
        activeColor: AppColors.goldStart,
        onChanged: onChanged,
      ),
    );
  }
}
