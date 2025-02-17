/*

/// this code is a creat a gredview and drow to the col row  to the gread and display dising
/// 


import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;

class GameScreen extends StatefulWidget {
  @override
  _GameScreenState createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // 5x5 grid, initialized as empty (spaces for dots/boxes)
  List<List<String?>> grid =
      List.generate(5, (i) => List.generate(5, (j) => null));

  late IO.Socket socket;
  String currentPlayer = 'X'; // Track the current player's move
  String winner = ''; // To store winner info

  @override
  void initState() {
    super.initState();
    _connectToSocket();
    _fetchGameData(); // Fetch game data when screen is loaded
  }

  // Connect to the socket server
  void _connectToSocket() {
    socket = IO.io('http://localhost:3000', {
      'transports': ['websocket'],
      'autoConnect': true,
    });

    socket.on('connect', (_) {
      print('Connected to the server');
    });

    socket.on('disconnect', (_) {
      print('Disconnected from the server');
    });

    // Listen for move updates from the server (to sync moves between players)
    socket.on('move', (data) {
      print('Move received: $data');
      setState(() {
        grid[data['row']][data['col']] = data['player']; // Update grid
        currentPlayer = currentPlayer == 'X' ? 'O' : 'X'; // Switch turn
      });
    });

    socket.on('gameOver', (data) {
      setState(() {
        winner = data['winner'];
      });
      print('Game Over! Winner: $winner');
    });
  }

  // Fetch the current game state from the backend server
  void _fetchGameData() async {
    final response =
        await http.get(Uri.parse('http://localhost:3000/api/games'));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        grid = List.generate(
            5, (i) => List.generate(5, (j) => data['grid'][i][j]));
        currentPlayer = data['currentTurn'] ?? 'X';
      });
    } else {
      throw Exception('Failed to load game data');
    }
  }

  // Handle a player's move on the grid
  void _handleTap(int row, int col) {
    if (grid[row][col] != null) {
      // Cell already filled, don't allow move
      return;
    }

    setState(() {
      grid[row][col] = currentPlayer; // Mark current player's move
      currentPlayer = currentPlayer == 'X' ? 'O' : 'X'; // Switch turn
    });

    // Emit the move to the server
    socket.emit('move', {'row': row, 'col': col, 'player': grid[row][col]});
  }

  @override
  void dispose() {
    socket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Dot and Box Game')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('5x5 Grid', style: TextStyle(fontSize: 24)),
            if (winner.isNotEmpty)
              Text('Winner: $winner', style: TextStyle(fontSize: 24)),
            SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: 25,
              itemBuilder: (context, index) {
                int row = index ~/ 5; // Calculate row from index
                int col = index % 5; // Calculate column from index

                return GestureDetector(
                  onTap: () => _handleTap(row, col),
                  child: Container(
                    color: Colors.grey[300],
                    child: Center(
                      child: Text(
                        grid[row][col] ?? '',
                        style: TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
*/