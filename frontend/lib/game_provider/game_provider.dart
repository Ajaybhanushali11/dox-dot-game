// lib/providers/game_provider.dart

import 'package:flutter/material.dart';
import '../models/game_model.dart';

class GameProvider extends ChangeNotifier {
  List<GameModel> _gameItems = [
    GameModel(
      title: 'Paris Stage',
      prize: '400',
      players: '7,988',
      entryFee: '200',
      color: '0xFFDC7734',
    ),
    GameModel(
      title: 'Delhi Lounge',
      prize: '1,000',
      players: '6,123',
      entryFee: '400',
      color: '0xFF842DBD',
    ),
    GameModel(
      title: 'London Stage',
      prize: '2,000',
      players: '5,321',
      entryFee: '500',
      color: '0xFF4CAF50',
    ),
  ];

  List<GameModel> get gameItems => _gameItems;

  // Function to update the game data
  void updateGameItems(List<Map<String, String>> newData) {
    _gameItems = newData.map((item) => GameModel.fromMap(item)).toList();
    notifyListeners();  // Notify the listeners when data changes
  }
}
