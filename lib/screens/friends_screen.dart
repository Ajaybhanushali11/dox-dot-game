import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import '../models/player.dart';
import '../provider/friends_provider.dart';
import '../provider/player_provider.dart';
import 'matching_screen.dart';
import 'player_profile_overlay.dart';
import '../widgets/avatar_widget.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';

class FriendsScreen extends StatefulWidget {
  final bool showHeader;
  final bool showBackButton;
  final bool inviteMode;
  final String? roomCode;
  final int entryFee;

  const FriendsScreen({
    super.key,
    this.showHeader = true,
    this.showBackButton = true,
    this.inviteMode = false,
    this.roomCode,
    this.entryFee = 100,
  });

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _addBuddyController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Load on first open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<FriendsProvider>(context, listen: false).refresh();
      Provider.of<SocketService>(context, listen: false).loadOnlineFriends();
    });
  }

  void _sendGameInvite(Player friend) {
    final socketService = Provider.of<SocketService>(context, listen: false);
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final you = playerProvider.currentPlayer;
    if (you == null || you.id == 'guest' || you.id == 'local_player') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to invite friends.')),
      );
      return;
    }

    if (!socketService.isConnected) {
      socketService.connectAndRegister(you.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Internet / server connection required to invite friends.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final roomCode = widget.roomCode ??
        DateTime.now().millisecondsSinceEpoch.toString().substring(7);

    // Requirement 3: "The invite should stay visible for only 3–4 seconds on the sender's side."
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.sports_esports_rounded,
                color: Colors.cyanAccent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Game invite sent to ${friend.username}!',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
        backgroundColor: const Color(0xFF1565C0),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    // Requirement 5: Keep friend slot empty until accepted, start timer.
    if (widget.roomCode != null && widget.roomCode!.isNotEmpty) {
      socketService.sendGameInvite(
        fromUserId: you.id,
        fromUsername: you.username,
        fromAvatar: you.profileImage,
        toUserId: friend.id,
        roomCode: roomCode,
        entryFee: widget.entryFee,
      );
      if (mounted) Navigator.pop(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchingScreen(
          roomId: roomCode,
          you: you,
          opponent: null, // Empty until friend actually accepts
          entryFee: 100,
          isFriendMode: true,
          socket: socketService.socket,
          onInitAction: () {
            socketService.sendGameInvite(
              fromUserId: you.id,
              fromUsername: you.username,
              fromAvatar: you.profileImage,
              toUserId: friend.id,
              roomCode: roomCode,
              entryFee: 100,
            );
          },
          onRetry: () {
            socketService.sendGameInvite(
              fromUserId: you.id,
              fromUsername: you.username,
              fromAvatar: you.profileImage,
              toUserId: friend.id,
              roomCode: roomCode,
              entryFee: 100,
            );
          },
          onCancel: () {
            socketService.cancelGameInvite(
                roomCode: roomCode, toUserId: friend.id);
            socketService.socket?.emit('leave_room', roomCode);
            if (mounted) Navigator.pop(context);
          },
          onTimeout: () {
            socketService.cancelGameInvite(
                roomCode: roomCode, toUserId: friend.id);
            socketService.socket?.emit('leave_room', roomCode);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('They are not playing this time.'),
                duration: Duration(seconds: 2),
                backgroundColor: Colors.orange,
              ),
            );
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _addBuddyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FriendsProvider>(
      builder: (context, fp, _) {
        final List<Player> uniqueFriendsList = [];
        final Set<String> seenFriendIds = {};
        for (final f in fp.friends) {
          if (seenFriendIds.add(f.id)) {
            uniqueFriendsList.add(f);
          }
        }

        final filteredFriends = _searchQuery.isEmpty
            ? uniqueFriendsList
            : uniqueFriendsList
                .where((f) => f.username
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()))
                .toList();

        return Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            if (widget.showHeader) _buildHeader(fp, filteredFriends),

            // ── Search bar ───────────────────────────────────────────────────
            _buildSearchBar(),

            // ── Add buddy ───────────────────────────────────────────────────
            _buildAddBuddyField(),

            // ── Tab Bar ──────────────────────────────────────────────────────
            _buildTabBar(fp),

            // ── Tab Views ────────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: My Buddies
                  _FriendsTab(
                    friends: filteredFriends,
                    isLoading: fp.isLoading,
                    onRefresh: () async {
                      await fp.refresh();
                      if (context.mounted) {
                        await Provider.of<SocketService>(context, listen: false)
                            .loadOnlineFriends();
                      }
                    },
                    onFriendTap:
                        widget.inviteMode ? _sendGameInvite : _openProfile,
                    onDeleteFriend: _showRemoveBuddyConfirmation,
                    onInviteFriend: _sendGameInvite,
                  ),
                  // Tab 2: Requests
                  _RequestsTab(
                    requests: fp.requests,
                    sentRequests: fp.sentRequests,
                    isLoading: fp.isLoading,
                    onRefresh: () async {
                      await fp.refresh();
                      if (context.mounted) {
                        await Provider.of<SocketService>(context, listen: false)
                            .loadOnlineFriends();
                      }
                    },
                    onAccept: (id) => fp.acceptRequest(id),
                    onDecline: (id) => fp.declineRequest(id),
                    onTap: _openProfile,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(FriendsProvider fp, List<Player> friendsList) {
    final socketService = Provider.of<SocketService>(context);
    int onlineCount = 0;
    if (socketService.isConnected) {
      for (final f in friendsList) {
        if (socketService.isUserOnline(f.id)) {
          onlineCount++;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Row(
        children: [
          if (widget.showBackButton) ...[
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.arcadeCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.arcadeText,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFF4FC3F7).withValues(alpha: 0.4)),
                  ),
                  child: const Icon(Icons.group_rounded,
                      color: Color(0xFF4FC3F7), size: 24),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'My Buddies',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        '$onlineCount Online',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF4FC3F7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: fp.refresh,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.blueAccent.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: Colors.white70, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.arcadeCardBorder, width: 1),
      ),
      child: TextField(
        controller: _searchController,
        style:
            GoogleFonts.inter(color: AppColors.arcadeText, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search buddies...',
          hintStyle: GoogleFonts.inter(
              color: AppColors.arcadeTextMuted, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppColors.arcadeBlueMid, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: AppColors.arcadeTextMuted, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onChanged: (val) => setState(() => _searchQuery = val),
      ),
    );
  }

  Widget _buildAddBuddyField() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.arcadeCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_add_alt_1_rounded,
            color: AppColors.arcadeBlueMid,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _addBuddyController,
              style: GoogleFonts.inter(
                color: AppColors.arcadeText,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: 'Add buddy by username',
                hintStyle: GoogleFonts.inter(
                  color: AppColors.arcadeTextMuted,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (_) => _sendBuddyRequest(),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _sendBuddyRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.arcadeGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'ADD',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBuddyRequest() async {
    final username = _addBuddyController.text.trim();
    if (username.isEmpty) return;

    final friendsProvider =
        Provider.of<FriendsProvider>(context, listen: false);
    final success =
        await friendsProvider.sendFriendRequest(recipientUsername: username);
    if (!mounted) return;

    _addBuddyController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Buddy request sent to $username'
              : 'Could not send buddy request',
        ),
        backgroundColor:
            success ? AppColors.arcadeGreen : AppColors.arcadeRed,
      ),
    );
  }

  Widget _buildTabBar(FriendsProvider fp) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.arcadeCardSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.arcadeCardBorder),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.arcadeBlueMid,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.arcadeTextMuted,
        labelStyle:
            GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle:
            GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13),
        tabs: [
          Tab(text: 'Buddies (${fp.friends.length})'),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Requests'),
                if (fp.incomingRequestsCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${fp.incomingRequestsCount}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveBuddyConfirmation(Player friend) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0D2B6B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF4FC3F7), width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.redAccent, size: 24),
            const SizedBox(width: 8),
            Text(
              'Remove Buddy',
              style: GoogleFonts.outfit(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${friend.username}" from your buddies list?',
          style: GoogleFonts.inter(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('Cancel', style: GoogleFonts.inter(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Provider.of<FriendsProvider>(context, listen: false)
                  .removeBuddy(friend.id, buddyUsername: friend.username);
            },
            child: Text('Remove',
                style: GoogleFonts.inter(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openProfile(Player player) {
    AnimatedNavigator.navigateWithFadeAndSlide(
      context,
      PlayerProfileOverlay(
        playerId: player.id,
        username: player.username,
        name: player.username,
        country: 'Unknown',
        coins: player.coins,
        diamonds: player.diamonds,
        wins: player.wins,
        losses: player.losses,
        avatarUrl: player.profileImage.isNotEmpty
            ? player.profileImage
            : 'assets/images/profile_pic.png',
        onClose: () => Navigator.pop(context),
      ),
      opaque: false,
    );
  }
}

// ── Friends Tab ──────────────────────────────────────────────────────────────

class _FriendsTab extends StatelessWidget {
  final List<Player> friends;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final void Function(Player) onFriendTap;
  final void Function(Player) onDeleteFriend;
  final void Function(Player) onInviteFriend;

  const _FriendsTab({
    required this.friends,
    required this.isLoading,
    required this.onRefresh,
    required this.onFriendTap,
    required this.onDeleteFriend,
    required this.onInviteFriend,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.blueAccent));
    }
    if (friends.isEmpty) {
      return _emptyState(
        icon: Icons.group_off_rounded,
        title: 'No Buddies Yet',
        subtitle: 'Play multiplayer and add opponents\nas your Buddies!',
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: Colors.blueAccent,
      backgroundColor: const Color(0xFF0D3B8E),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: friends.length,
        itemBuilder: (context, i) => _FriendTile(
          friend: friends[i],
          onTap: () => onFriendTap(friends[i]),
          onDelete: () => onDeleteFriend(friends[i]),
          onInvite: () => onInviteFriend(friends[i]),
        ),
      ),
    );
  }

  Widget _emptyState(
      {required IconData icon,
      required String title,
      required String subtitle}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.blueGrey.shade700),
          const SizedBox(height: 16),
          Text(title,
              style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 14, color: Colors.blueGrey.shade400)),
        ],
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final Player friend;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onInvite;

  const _FriendTile({
    required this.friend,
    required this.onTap,
    required this.onDelete,
    required this.onInvite,
  });

  @override
  Widget build(BuildContext context) {
    final socketService = Provider.of<SocketService>(context);
    final isOnline = socketService.isUserOnline(friend.id);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.arcadeCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.arcadeCardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Avatar + Online Dot ────────────────────────────────────────
            Stack(
              children: [
                _buildAvatar(friend.profileImage, friend.username),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isOnline ? Colors.greenAccent : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFF0A192F), width: 1.5),
                      boxShadow: isOnline
                          ? [
                              BoxShadow(
                                color:
                                    Colors.greenAccent.withValues(alpha: 0.6),
                                blurRadius: 5,
                                spreadRadius: 1,
                              )
                            ]
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            // ── Info ──────────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.username,
                    style: GoogleFonts.outfit(
                        color: AppColors.arcadeText,
                        fontWeight: FontWeight.w700,
                        fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isOnline ? Colors.greenAccent : Colors.grey,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOnline ? 'Online · Challenge' : 'Offline',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: isOnline
                              ? AppColors.arcadeGreen
                              : AppColors.arcadeTextMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.emoji_events_rounded,
                          size: 13, color: Color(0xFFFFD54F)),
                      const SizedBox(width: 3),
                      Text(
                        '${friend.wins} W',
                        style: GoogleFonts.inter(
                            fontSize: 12, color: AppColors.arcadeTextMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Actions ───────────────────────────────────────────────────
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: isOnline
                      ? onInvite
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'This friend is offline. Try again when online.',
                              ),
                              duration: Duration(seconds: 2),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: isOnline
                          ? AppColors.arcadeGreen
                          : AppColors.arcadeTextMuted.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: isOnline
                          ? [
                              BoxShadow(
                                color: AppColors.arcadeGreen
                                    .withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sports_esports_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'INVITE',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _iconBtn(
                  icon: Icons.person_remove_rounded,
                  color: const Color(0xFFD32F2F),
                  onTap: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String url, String fallbackName) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: const Color(0xFF4FC3F7).withValues(alpha: 0.5), width: 1.5),
      ),
      child: AvatarWidget(
        username: fallbackName,
        profileImage: url,
        radius: 22,
      ),
    );
  }

  Widget _iconBtn(
      {required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: 1),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }
}

// ── Requests Tab ──────────────────────────────────────────────────────────────

class _RequestsTab extends StatelessWidget {
  final List<Player> requests;
  final List<Player> sentRequests;
  final bool isLoading;
  final Future<void> Function() onRefresh;
  final Future<bool> Function(String) onAccept;
  final Future<bool> Function(String) onDecline;
  final void Function(Player) onTap;

  const _RequestsTab({
    required this.requests,
    required this.sentRequests,
    required this.isLoading,
    required this.onRefresh,
    required this.onAccept,
    required this.onDecline,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.blueAccent));
    }
    if (requests.isEmpty && sentRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mark_email_unread_rounded,
                size: 64, color: Colors.blueGrey.shade700),
            const SizedBox(height: 16),
            Text('No pending requests',
                style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: Colors.blueAccent,
      backgroundColor: const Color(0xFF0D3B8E),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          if (requests.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
              child: Text(
                'INCOMING REQUESTS (${requests.length})',
                style: GoogleFonts.inter(
                  color: const Color(0xFFFFD54F),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ...requests.map((req) => _RequestTile(
                  request: req,
                  onAccept: () async {
                    final ok = await onAccept(req.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Friend request accepted!'
                            : 'Could not accept request.'),
                        backgroundColor:
                            ok ? const Color(0xFF1565C0) : Colors.red,
                      ));
                    }
                  },
                  onDecline: () async {
                    await onDecline(req.id);
                  },
                  onTap: () => onTap(req),
                )),
            const SizedBox(height: 14),
          ],
          if (sentRequests.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
              child: Text(
                'SENT REQUESTS (${sentRequests.length})',
                style: GoogleFonts.inter(
                  color: Colors.white60,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ...sentRequests.map((sent) => _SentRequestTile(
                  request: sent,
                  onTap: () => onTap(sent),
                )),
          ],
        ],
      ),
    );
  }
}

class _SentRequestTile extends StatelessWidget {
  final Player request;
  final VoidCallback onTap;

  const _SentRequestTile({
    required this.request,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.arcadeCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.arcadeCardBorder, width: 1),
        ),
        child: Row(
          children: [
            AvatarWidget(
              username: request.username,
              profileImage: request.profileImage,
              radius: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.username,
                    style: GoogleFonts.outfit(
                      color: AppColors.arcadeText,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Buddy request sent',
                    style: GoogleFonts.inter(
                      color: AppColors.arcadeTextMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.arcadeCardSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.arcadeCardBorder, width: 1),
              ),
              child: Text(
                'Pending...',
                style: GoogleFonts.inter(
                  color: AppColors.arcadeTextMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final Player request;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onTap;

  const _RequestTile({
    required this.request,
    required this.onAccept,
    required this.onDecline,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.arcadeCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.goldStart.withValues(alpha: 0.55), width: 1.5),
        ),
        child: Row(
          children: [
            AvatarWidget(
              username: request.username,
              profileImage: request.profileImage,
              radius: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.username,
                      style: GoogleFonts.outfit(
                          color: AppColors.arcadeText,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                  Text('Wants to be your Buddy!',
                      style: GoogleFonts.inter(
                          color: AppColors.goldEnd, fontSize: 11)),
                ],
              ),
            ),
            Row(
              children: [
                _actionBtn(
                  icon: Icons.check_rounded,
                  color: AppColors.arcadeGreen,
                  onTap: onAccept,
                ),
                const SizedBox(width: 6),
                _actionBtn(
                  icon: Icons.close_rounded,
                  color: AppColors.arcadeRed,
                  onTap: onDecline,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(
      {required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 6)
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}
