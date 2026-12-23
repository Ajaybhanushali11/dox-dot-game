import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import '../theme/app_colors.dart';
import '../widgets/arcade_background.dart';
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

  void _handleCreateRoom(int entryFee, int boardSize) {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final socketService = Provider.of<SocketService>(context, listen: false);
    final you = playerProvider.currentPlayer;

    if (you == null || you.id == 'guest' || you.id == 'local_player') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login to create a room."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!socketService.isConnected) {
      socketService.connectAndRegister(you.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Internet / server connection required for Play with Friends."),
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
          gridSize: boardSize,
          isFriendMode: true,
          socket: socketService.socket,
          onInitAction: () {
            print('🏠 Emitting create_room for $code by ${you.id}');
            socketService.socket?.emit('create_room', {
              'roomId': code,
              'userId': you.id,
              'entryFee': entryFee,
              'gridSize': boardSize,
            });
          },
          onCancel: () {
            socketService.socket?.emit('leave_room', code);
            if (mounted) Navigator.maybePop(context);
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            if (mounted) Navigator.maybePop(context);
          },
        ),
      ),
    );
  }

  void _handleJoinRoom(String code) {
    final playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    final socketService = Provider.of<SocketService>(context, listen: false);
    final you = playerProvider.currentPlayer;

    if (you == null || you.id == 'guest' || you.id == 'local_player') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login to join a room."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!socketService.isConnected) {
      socketService.connectAndRegister(you.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Internet / server connection required to join a room."),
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
            if (mounted) Navigator.maybePop(context);
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            if (mounted) Navigator.maybePop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.arcadeBlueDeep,
      body: ArcadeBackground(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!widget.isEmbedded)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    Text(
                      "Play with Friends",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 48,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColors.arcadeBlueMid,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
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
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    CreateJoinRoomScreen(
                      onCreateWithFee: _handleCreateRoom,
                      onJoin: _handleJoinRoom,
                      onInvite: () => _tabController.animateTo(1),
                    ),
                    const FriendsScreen(
                      showHeader: false,
                      inviteMode: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
