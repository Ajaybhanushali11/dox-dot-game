import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/player.dart';
import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import 'create_join_room_screen.dart';
import 'friends_screen.dart';
import 'matching_screen.dart';

class PlayWithFriend extends StatefulWidget {
  final bool isEmbedded;
  final int initialTabIndex;

  const PlayWithFriend({
    Key? key,
    this.isEmbedded = false,
    this.initialTabIndex = 0,
  }) : super(key: key);

  @override
  State<PlayWithFriend> createState() => _PlayWithFriendState();
}

class _PlayWithFriendState extends State<PlayWithFriend>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleCreateRoom(int entryFee) {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final socketService = Provider.of<SocketService>(context, listen: false);
    final you = playerProvider.currentPlayer;

    if (you == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login to create a room."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final code =
        DateTime.now().millisecondsSinceEpoch.toString().substring(7);

    // Navigate to MatchingScreen in Friend mode with empty opponent slot
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchingScreen(
          roomId: code,
          you: you,
          opponent: null, // Empty until opponent joins
          entryFee: entryFee,
          isFriendMode: true,
          socket: socketService.socket,
          onInitAction: () {
            print('🏠 Emitting create_room for $code by ${you.id}');
            socketService.socket?.emit('create_room', {
              'roomId': code,
              'userId': you.id,
              'entryFee': entryFee,
            });
          },
          onCancel: () {
            socketService.socket?.emit('leave_room', code);
            Navigator.pop(context);
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _handleJoinRoom(String code) {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final socketService = Provider.of<SocketService>(context, listen: false);
    final you = playerProvider.currentPlayer;

    if (you == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login to join a room."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Navigate to MatchingScreen in Friend mode
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchingScreen(
          roomId: code,
          you: you,
          opponent: null, // Socket start_game will populate real opponent
          entryFee: 100,
          isFriendMode: true,
          socket: socketService.socket,
          onInitAction: () {
            print('👥 Emitting join_room for $code by ${you.id}');
            socketService.socket?.emit('join_room', {
              'roomId': code,
              'userId': you.id,
            });
          },
          onCancel: () {
            socketService.socket?.emit('leave_room', code);
            Navigator.pop(context);
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A192F),
        elevation: 0,
        title: Text(
          "Play with Friends",
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w800,
            color: Colors.white,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        leading: widget.isEmbedded
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 18),
                onPressed: () => Navigator.pop(context),
              ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0D2B6B).withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: Colors.blueAccent.withValues(alpha: 0.2)),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: const Color(0xFF1565C0),
                borderRadius: BorderRadius.circular(12),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              labelStyle: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              unselectedLabelStyle: GoogleFonts.inter(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              tabs: const [
                Tab(
                  iconMargin: EdgeInsets.only(bottom: 2),
                  icon: Icon(Icons.meeting_room_rounded, size: 18),
                  text: "Room",
                ),
                Tab(
                  iconMargin: EdgeInsets.only(bottom: 2),
                  icon: Icon(Icons.people_alt_rounded, size: 18),
                  text: "Buddies",
                ),
              ],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A192F), Color(0xFF0D2B6B), Color(0xFF1565C0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Room (Create / Join)
            CreateJoinRoomScreen(
              onCreateWithFee: _handleCreateRoom,
              onJoin: _handleJoinRoom,
            ),

            // Tab 2: Buddies (Reuses complete FriendsScreen with invite & requests flow)
            const FriendsScreen(showHeader: false),
          ],
        ),
      ),
    );
  }
}
