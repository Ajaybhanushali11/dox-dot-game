import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../game/dot_and_box_game.dart';
import 'create_join_room_screen.dart';
import 'shared_game_screen.dart';
import 'waiting_screen.dart';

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

    socket.on('start_game', (data) {
      final room = data['roomId'] ?? _roomId;
      final game = DotsAndBoxesGame(
        socket: socket,
        roomId: room,
        onUpdateUI: () => setState(() {}),
        isMultiplayerMode: true,
        isComputerMode: false,
        isPassAndPlayMode: false,
        context: context,
      );

      /// yha baki he edit krna iss me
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
    setState(() => _waiting = false);
  }

  void _share() {
    // TODO: Implement sharing, e.g., using share_plus package
    print('Share this code: $_roomId');
  }

  @override
  Widget build(BuildContext context) {
    return _waiting
        ? WaitingScreenUI(
            roomId: _roomId,
            entryFee: entryFee,
            onShare: _share,
            onCancel: _cancel,
          )
        : CreateJoinRoomScreen(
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
