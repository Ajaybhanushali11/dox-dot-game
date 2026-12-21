import 'package:flutter/material.dart';

import '../models/player.dart';
import '../service/auth/auth_service.dart';

class PlayerProvider extends ChangeNotifier {
  Player? _currentPlayer;
  Player? _opponentPlayer;
  bool _isLoading = true;
  bool _isDevelopmentMode = false;
  bool isDisposed = false; // Track disposal state

  Player? get currentPlayer => _currentPlayer;
  Player? get opponentPlayer => _opponentPlayer;
  bool get isLoading => _isLoading;
  bool get isDevelopmentMode => _isDevelopmentMode;

  // Initialize with development player
  Future<void> initDevelopmentMode() async {
    _isDevelopmentMode = true;
    _currentPlayer = Player.development();
    _opponentPlayer = Player.computer();
    notifyListeners();
  }

  // Set current player
  void setPlayer(Player player) {
    _currentPlayer = player;
    // Save to shared preferences if needed
    //final prefs = await SharedPreferences.getInstance();
    //await prefs.setString('player', jsonEncode(player.toJson()));
    notifyListeners();
  }

  // Set opponent player
  Future<void> setOpponent(Player? opponent) async {
    _opponentPlayer = opponent;
    notifyListeners();
  }

  // Update player stats
  Future<void> updatePlayerStats({
    int? coins,
    int? diamonds,
    int? wins,
    int? losses,
    double? averageScore,
    int? level,
    int? xp,
    int? totalScore,
    int? gamesPlayed,
    int? winStreak,
    int? bestWinStreak,
    int? weeklyWins,
  }) async {
    if (_currentPlayer == null) return;

    _currentPlayer = _currentPlayer!.copyWith(
      coins: coins,
      diamonds: diamonds,
      wins: wins,
      losses: losses,
      averageScore: averageScore,
      level: level,
      xp: xp,
      totalScore: totalScore,
      gamesPlayed: gamesPlayed,
      winStreak: winStreak,
      bestWinStreak: bestWinStreak,
      weeklyWins: weeklyWins,
    );
    notifyListeners();
  }

  // Clear player data
  Future<void> clearPlayerData() async {
    _currentPlayer = null;
    _opponentPlayer = null;
    notifyListeners();
  }

  // For testing two human players in dev mode
  void setTestOpponent() {
    if (!_isDevelopmentMode) return;

    _opponentPlayer = Player(
      id: "test_opponent_123",
      username: "Test Friend",
      profileImage: "assets/images/test_avatar.png",
      coins: 5000,
      diamonds: 50,
      wins: 10,
      losses: 5,
      averageScore: 75.5,
      level: 3,
      xp: 1200,
      totalScore: 7550,
      gamesPlayed: 15,
      usernameSet: true,
    );
    notifyListeners();
  }

  // Load player from shared preferences/backend
  Future<void> loadPlayer() async {
    _isLoading = true;

    final authService = AuthService();
    final token = await authService.getToken();

    if (token != null) {
      final status = await authService.verifyTokenStatus(token);
      if (status == 'valid') {
        final fetchedPlayer = await authService.getUserProfile(token);
        if (fetchedPlayer != null) {
          _currentPlayer = fetchedPlayer;
          await authService.savePlayer(fetchedPlayer); // save updated data
        } else {
          final savedPlayer = await authService.getPlayer();
          _currentPlayer = savedPlayer ?? Player.fromJson({});
        }
      } else if (status == 'offline') {
        final savedPlayer = await authService.getPlayer();
        _currentPlayer = savedPlayer ?? Player.fromJson({});
      } else {
        _currentPlayer = Player.fromJson({}); // guest fallback
      }
    } else {
      _currentPlayer = Player.fromJson({}); // guest fallback
    }

    _isLoading = false;
    notifyListeners();
  }
}
