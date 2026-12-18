import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../audio/audio_manager.dart';
import '../models/player.dart';
import '../provider/friends_provider.dart';
import '../service/friend_service.dart';
import '../service/player_feature_service.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_widget.dart';

class PlayerProfileOverlay extends StatefulWidget {
  final String? playerId;
  final String name;
  final String username;
  final String country;
  final int coins;
  final int diamonds;
  final int wins;
  final int losses;
  final String avatarUrl;
  final VoidCallback onClose;
  final VoidCallback? onOpenChat;

  /// If provided (in-game), tapping ADD BUDDY fires this instead of HTTP.
  final VoidCallback? onSendBuddyRequest;

  const PlayerProfileOverlay({
    super.key,
    this.playerId,
    required this.name,
    required this.username,
    required this.country,
    required this.coins,
    required this.diamonds,
    this.wins = 0,
    this.losses = 0,
    required this.avatarUrl,
    required this.onClose,
    this.onOpenChat,
    this.onSendBuddyRequest,
  });

  @override
  State<PlayerProfileOverlay> createState() => _PlayerProfileOverlayState();
}

class _PlayerProfileOverlayState extends State<PlayerProfileOverlay>
    with SingleTickerProviderStateMixin {
  final FriendService _friendService = FriendService();
  bool _isSendingRequest = false;
  bool _requestSent = false;
  bool _isMuted = !AudioManager.isSoundEnabled;
  late AnimationController _animController;
  late Animation<double> _scaleAnim;

  late int _liveCoins;
  late int _liveDiamonds;
  late int _liveWins;
  late int _liveLosses;
  late String _liveAvatarUrl;
  late String _liveName;
  late String _liveCountry;

  @override
  void initState() {
    super.initState();
    _liveCoins = widget.coins;
    _liveDiamonds = widget.diamonds;
    _liveWins = widget.wins;
    _liveLosses = widget.losses;
    _liveAvatarUrl = widget.avatarUrl;
    _liveName = widget.name;
    _liveCountry = widget.country;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scaleAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );
    _animController.forward();

    // Fetch dynamic live player profile data from server (Issue 2)
    _fetchLiveProfile();

    // Silently sync friends & requests so the popup always has the latest backend state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          Provider.of<FriendsProvider>(context, listen: false).silentRefresh();
        } catch (_) {}
      }
    });
  }

  Future<void> _fetchLiveProfile() async {
    final pid = widget.playerId;
    if (pid != null && pid.isNotEmpty && pid != 'guest') {
      final livePlayer = await _friendService.getLivePlayerProfile(pid);
      if (livePlayer != null && mounted) {
        setState(() {
          _liveCoins = livePlayer.coins;
          _liveDiamonds = livePlayer.diamonds;
          _liveWins = livePlayer.wins;
          _liveLosses = livePlayer.losses;
          if (livePlayer.profileImage.isNotEmpty) {
            _liveAvatarUrl = livePlayer.profileImage;
          }
          if (livePlayer.username.isNotEmpty) {
            _liveName = livePlayer.username;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _sendFriendRequest() async {
    if (_isSendingRequest || _requestSent) return;

    final fp = Provider.of<FriendsProvider>(context, listen: false);

    // Optimistically record as pending sent request immediately in memory
    final dummy = Player(
      id: widget.playerId ?? 'pending_${DateTime.now().millisecondsSinceEpoch}',
      username: widget.username,
      profileImage: widget.avatarUrl,
      coins: widget.coins,
      diamonds: widget.diamonds,
      wins: widget.wins,
      losses: widget.losses,
      averageScore: 0,
      level: 1,
      xp: 0,
      totalScore: 0,
      gamesPlayed: 0,
      usernameSet: true,
    );
    fp.addSentRequestOptimistic(dummy);

    // If an in-game socket callback is provided, use it for real-time request
    if (widget.onSendBuddyRequest != null) {
      widget.onSendBuddyRequest!();
      if (mounted) {
        setState(() => _requestSent = true);
      }

      return;
    }

    setState(() => _isSendingRequest = true);
    final success = await fp.sendFriendRequest(
      recipientId: widget.playerId,
      recipientUsername: widget.username,
      recipientPlayer: dummy,
    );

    if (mounted) {
      setState(() {
        _isSendingRequest = false;
        if (success) _requestSent = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? 'Friend request sent to ${widget.username}!'
            : 'Friend request already pending or could not be sent.'),
        backgroundColor:
            success ? const Color(0xFF1565C0) : Colors.orange.shade800,
      ));
    }
  }

  Future<void> _acceptFriendRequest() async {
    final playerId = widget.playerId;
    if (playerId == null || playerId.isEmpty) return;
    final fp = Provider.of<FriendsProvider>(context, listen: false);
    final success = await fp.acceptRequest(playerId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Buddy request accepted!' : 'Could not accept request.',
        ),
        backgroundColor:
            success ? const Color(0xFF1565C0) : Colors.orange.shade800,
      ),
    );
  }

  Future<void> _declineFriendRequest() async {
    final playerId = widget.playerId;
    if (playerId == null || playerId.isEmpty) return;
    final fp = Provider.of<FriendsProvider>(context, listen: false);
    final success = await fp.declineRequest(playerId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Buddy request declined.' : 'Could not decline request.',
        ),
        backgroundColor:
            success ? Colors.grey.shade700 : Colors.orange.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle background to close popup and slightly dim the game
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onClose,
              child: Container(
                color: Colors.black.withValues(alpha: 0.35),
              ),
            ),
          ),

          Center(
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Container(
                width: 310,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.arcadeCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.arcadeBlueMid.withValues(alpha: 0.35),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                    const BoxShadow(
                      color: Colors.black87,
                      blurRadius: 10,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Top Header Bar ──
                    _buildTopHeader(),

                    // ── Player Info Section ──
                    _buildPlayerInfo(),

                    const SizedBox(height: 10),

                    // ── Divider ──
                    Container(
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      color: AppColors.arcadeCardBorder,
                    ),

                    // ── Online Multiplayer Label ──
                    const Padding(
                      padding: EdgeInsets.only(top: 10, bottom: 4),
                      child: Text(
                        'Online Multiplayer',
                        style: TextStyle(
                          color: AppColors.arcadeText,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),

                    // ── Stats Row 1: Thumbs ──
                    _buildThumbsRow(),

                    const SizedBox(height: 12),

                    // ── Stats Row 2: Trophy Stats ──
                    _buildGameStatsRow(),

                    const SizedBox(height: 16),

                    // ── Divider ──
                    Container(
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      color: AppColors.arcadeCardBorder,
                    ),

                    // ── Action Buttons ──
                    _buildActionButtons(),

                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader() {
    final fp = Provider.of<FriendsProvider>(context);
    final socketService = Provider.of<SocketService>(context, listen: false);
    final bool isSelf = socketService.currentUserId != null &&
        widget.playerId != null &&
        socketService.currentUserId == widget.playerId;

    final bool isAlreadyBuddy = fp.isBuddy(widget.playerId, widget.username);

    final bool isIncomingRequest =
        fp.isIncomingRequest(widget.playerId, widget.username);
    final bool isPendingRequest = _requestSent ||
        fp.isRequestPending(widget.playerId, widget.username);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.arcadeBlueTop,
            AppColors.arcadeBlueBottom,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Centered Big "ADD BUDDY" / "Pending..." / "Already Buddy" button
          if (!isSelf)
            Center(
              child: isAlreadyBuddy
                  ? _largeActionBtn(
                      label: 'Already Buddy',
                      color: Colors.grey.shade700,
                      textColor: Colors.white60,
                      onTap: () {},
                    )
                  : isIncomingRequest
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _largeActionBtn(
                              label: 'ACCEPT',
                              color: AppColors.arcadeGreen,
                              textColor: Colors.white,
                              onTap: _acceptFriendRequest,
                            ),
                            const SizedBox(width: 8),
                            _largeActionBtn(
                              label: 'DECLINE',
                              color: AppColors.arcadeRed,
                              textColor: Colors.white,
                              onTap: _declineFriendRequest,
                            ),
                          ],
                        )
                      : isPendingRequest
                      ? _largeActionBtn(
                          label: 'Pending...',
                          color: const Color(0xFF546E7A),
                          textColor: Colors.white,
                          onTap: () {},
                        )
                      : _largeActionBtn(
                          label: _isSendingRequest ? '...' : 'ADD BUDDY',
                          color: const Color(0xFFFFD54F),
                          textColor: const Color(0xFF0A192F),
                          onTap: _sendFriendRequest,
                        ),
            ),

          // Close (X) Button positioned top-right
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: widget.onClose,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white70, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _largeActionBtn({
    required String label,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          // Avatar + Online Status Dot
          Consumer<SocketService>(
            builder: (context, socketService, _) {
              // Issue 3: In an active match (onSendBuddyRequest != null), the opponent is online by definition!
              final bool isOnline = widget.onSendBuddyRequest != null ||
                  socketService.isUserOnline(widget.playerId);
              return Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFFFD54F), width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFFFFD54F).withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: _buildAvatar(),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: isOnline ? Colors.greenAccent : Colors.grey,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFF0D3B8E), width: 2),
                        boxShadow: isOnline
                            ? [
                                BoxShadow(
                                  color: Colors.greenAccent
                                      .withValues(alpha: 0.7),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                )
                              ]
                            : null,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name in teal header bar
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00695C),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _liveName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 5),

                // Country + Online Status Row
                Consumer<SocketService>(
                  builder: (context, socketService, _) {
                    final bool isOnline = widget.onSendBuddyRequest != null ||
                        socketService.isUserOnline(widget.playerId);
                    return Row(
                      children: [
                        const Icon(Icons.flag_rounded,
                            size: 14, color: Color(0xFF4FC3F7)),
                        const SizedBox(width: 4),
                        Text(
                          _liveCountry,
                          style: const TextStyle(
                            color: Color(0xFF4FC3F7),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Real-time Online Indicator dot and label
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline ? Colors.greenAccent : Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isOnline ? 'Online' : 'Offline',
                          style: TextStyle(
                            color: isOnline
                                ? Colors.greenAccent
                                : Colors.grey.shade400,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        // Profile icon
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white38, width: 1),
                          ),
                          child: const Icon(Icons.person,
                              size: 14, color: Colors.white54),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 5),

                // Coins bar (live dynamic coins)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🪙', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        _formatNumber(_liveCoins),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return AvatarWidget(
      username: widget.username,
      profileImage: _liveAvatarUrl,
      radius: 32,
    );
  }

  Widget _buildThumbsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _thumbStat(
          emoji: '👍',
          value: _liveWins.toString(),
          color: const Color(0xFFFFD54F),
        ),
        const SizedBox(width: 40),
        _thumbStat(
          emoji: '👎',
          value: _liveLosses.toString(),
          color: const Color(0xFFEF9A9A),
        ),
      ],
    );
  }

  Widget _thumbStat({
    required String emoji,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 30)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildGameStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _gameStat(emoji: '🏆', value: '$_liveWins Wins'),
      ],
    );
  }

  Widget _gameStat({required String emoji, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D2B6B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: const Color(0xFF4FC3F7).withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _circleActionBtn(
            icon: Icons.block,
            label: 'Block',
            color: const Color(0xFF1565C0),
            onTap: () async {
              if (widget.playerId == null) return;
              try {
                await PlayerFeatureService().blockPlayer(widget.playerId!);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Player blocked.')),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
          ),
          _circleActionBtn(
            icon: _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            label: _isMuted ? 'Unmute' : 'Mute',
            color: _isMuted ? const Color(0xFFC62828) : const Color(0xFF1565C0),
            onTap: () {
              setState(() {
                _isMuted = !_isMuted;
                AudioManager.isSoundEnabled = !_isMuted;
                AudioManager.isMusicEnabled = !_isMuted;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isMuted ? 'Audio muted' : 'Audio unmuted'),
                  duration: const Duration(seconds: 1),
                  backgroundColor: _isMuted ? Colors.redAccent.shade700 : const Color(0xFF1565C0),
                ),
              );
            },
          ),
          _circleActionBtn(
            icon: Icons.card_giftcard_rounded,
            label: 'Gift',
            color: const Color(0xFF1565C0),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gifting feature coming soon!')),
              );
            },
          ),
          _reportBtn(),
        ],
      ),
    );
  }

  Widget _circleActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                  color: const Color(0xFF4FC3F7).withValues(alpha: 0.5),
                  width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _reportBtn() {
    return GestureDetector(
      onTap: () async {
        if (widget.playerId == null) return;
        try {
          await PlayerFeatureService()
              .reportPlayer(widget.playerId!, 'Reported in player profile');
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Player reported.')),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFF1B5E20),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF66BB6A), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withValues(alpha: 0.3),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Text(
          'Report Player',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 0)},${(n % 1000).toString().padLeft(3, '0')}';
    }
    return n.toString();
  }
}
