import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import '../widgets/arcade_background.dart';
import 'create_join_room_screen.dart';
import 'matching_screen.dart';

class PlayWithFriend extends StatefulWidget {
  final bool isEmbedded;
  final int initialTabIndex;
  final String? roomCode;
  final int entryFee;

  const PlayWithFriend({
    Key? key,
    this.isEmbedded = false,
    this.initialTabIndex = 0,
    this.roomCode,
    this.entryFee = 100,
  }) : super(key: key);

  @override
  State<PlayWithFriend> createState() => _PlayWithFriendState();
}

class _PlayWithFriendState extends State<PlayWithFriend> {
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
          content: Text(
              "Internet / server connection required for Play with Friends."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final code = DateTime.now().millisecondsSinceEpoch.toString().substring(7);

    // Navigate to MatchingScreen in Friend mode with empty opponent slot
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, __, ___) => MatchingScreen(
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
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            if (mounted) Navigator.maybePop(context);
          },
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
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
          content:
              Text("Internet / server connection required to join a room."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    // Navigate to MatchingScreen in Friend mode
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, __, ___) => MatchingScreen(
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
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          onTimeout: () {
            socketService.socket?.emit('leave_room', code);
            if (mounted) Navigator.maybePop(context);
          },
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFF0A1D4A).withValues(alpha: 0.82),
          ),
          SafeArea(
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
                          child: Padding(
                            padding: const EdgeInsets.only(left: 14),
                            child: ArcadeBackButton(
                              size: 40,
                              onPressed: () => Navigator.pop(context),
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
                Expanded(
                  child: CreateJoinRoomScreen(
                    onCreateWithFee: _handleCreateRoom,
                    onJoin: _handleJoinRoom,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
