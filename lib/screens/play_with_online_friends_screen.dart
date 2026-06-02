import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../game/dot_and_box_game.dart';
import '../models/player.dart';
import '../provider/player_provider.dart';
import 'create_join_room_screen.dart';
import 'matching_screen.dart';
import 'shared_game_screen.dart';

class PlayWithFriend extends StatefulWidget {
  const PlayWithFriend({Key? key}) : super(key: key);

  @override
  _PlayWithFriendState createState() => _PlayWithFriendState();
}

class _PlayWithFriendState extends State<PlayWithFriend> {
  late IO.Socket socket;
  bool _waiting = false;
  String _roomId = '';
  final int entryFee = 100;
  Player? _opponent;

  @override
  void initState() {
    super.initState();
    socket = IO.io(
      'http://192.168.0.107:3000',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    )..connect();

    socket.on('connect', (_) => print('Socket connected'));

    socket.on('start_game', (data) async {
      final room = (data is Map && data.containsKey('roomId'))
          ? (data['roomId'] ?? _roomId)
          : _roomId;

      setState(() {
        _opponent = Player(
          id: "friend_player",
          username: "Friend",
          profileImage: "assets/images/default_avatar.png",
          coins: 100,
          diamonds: 5,
          wins: 0,
          losses: 0,
          averageScore: 0,
          level: 1,
          xp: 0,
          totalScore: 0,
          gamesPlayed: 0,
        );
      });

      // Wait 1.5 seconds for visual ring completion transition
      await Future.delayed(const Duration(milliseconds: 1500));

      if (mounted) {
        final game = DotsAndBoxesGame(
          socket: socket,
          roomId: room,
          onUpdateUI: () => setState(() {}),
          isMultiplayerMode: true,
          isComputerMode: false,
          isPassAndPlayMode: false,
          context: context,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SharedGameScreen(
              game: game,
              showFloatingMenu: true,
              isGradientBackground: false,
            ),
          ),
        );
      }
    });

    socket.on('error', (msg) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      setState(() => _waiting = false);
    });
  }

  void _createRoom() {
    final code = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    socket.emit('join_room', code);
    setState(() {
      _waiting = true;
      _roomId = code;
    });
  }

  void _joinRoom(String code) {
    socket.emit('join_room', code);
    setState(() {
      _waiting = true;
      _roomId = code;
    });
  }

  void _cancel() {
    socket.emit('leave_room', _roomId);
    setState(() {
      _waiting = false;
      _opponent = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_waiting) {
      final provider = Provider.of<PlayerProvider>(context);
      final you = provider.currentPlayer ?? Player.development();

      return MatchingScreen(
        roomId: _roomId,
        you: you,
        opponent: _opponent,
        entryFee: entryFee,
        isFriendMode: true,
        onCancel: _cancel,
        onTimeout: () {
          _cancel();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      );
    }

    return CreateJoinRoomScreen(
      onCreate: (_) => _createRoom(),
      onJoin: _joinRoom,
    );
  }

  @override
  void dispose() {
    socket.dispose();
    super.dispose();
  }
}

