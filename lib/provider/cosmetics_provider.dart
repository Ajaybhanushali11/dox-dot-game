import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores equipped cosmetics (Avatar, Frame, Box, Line), unlocked items, and daily reward state.
class CosmeticsProvider extends ChangeNotifier {
  String _equippedAvatar = 'avatar_default';
  String _equippedFrame = 'frame_cyan';
  String _equippedBox = 'box_emerald';
  String _equippedLine = 'line_cyan';

  final Set<String> _ownedIds = {
    'avatar_default',
    'avatar_red',
    'avatar_gold',
    'frame_cyan',
    'frame_gold',
    'box_emerald',
    'box_amber',
    'line_cyan',
    'line_gold',
  };

  int _dailyStreakDay = 3; // D1..D7
  bool _dailyClaimedToday = false;
  bool _muteOpponent = false;

  String get equippedAvatar => _equippedAvatar;
  String get equippedFrame => _equippedFrame;
  String get equippedBox => _equippedBox;
  String get equippedLine => _equippedLine;
  Set<String> get ownedIds => Set.unmodifiable(_ownedIds);
  int get dailyStreakDay => _dailyStreakDay;
  bool get dailyClaimedToday => _dailyClaimedToday;
  bool get muteOpponent => _muteOpponent;

  Color get frameColor {
    switch (_equippedFrame) {
      case 'frame_gold':
        return const Color(0xFFFFCA28);
      case 'frame_crimson':
        return const Color(0xFFEF4444);
      case 'frame_emerald':
        return const Color(0xFF22C55E);
      case 'frame_purple':
        return const Color(0xFFA855F7);
      default:
        return const Color(0xFF29B6F6);
    }
  }

  Color get localLineColor {
    switch (_equippedLine) {
      case 'line_gold':
        return const Color(0xFFFFCA28);
      case 'line_emerald':
        return const Color(0xFF22C55E);
      case 'line_purple':
        return const Color(0xFFA855F7);
      default:
        return const Color(0xFF29B6F6);
    }
  }

  Color get opponentLineColor => const Color(0xFFEF4444);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _equippedAvatar = prefs.getString('cos_avatar') ?? _equippedAvatar;
    _equippedFrame = prefs.getString('cos_frame') ?? _equippedFrame;
    _equippedBox = prefs.getString('cos_box') ?? _equippedBox;
    _equippedLine = prefs.getString('cos_line') ?? _equippedLine;
    final owned = prefs.getStringList('cos_owned');
    if (owned != null && owned.isNotEmpty) {
      _ownedIds.addAll(owned);
    }
    _dailyStreakDay = prefs.getInt('daily_streak_day') ?? 3;
    final lastClaim = prefs.getString('daily_claim_date') ?? '';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _dailyClaimedToday = (lastClaim == today);
    notifyListeners();
  }

  bool isOwned(String id) => _ownedIds.contains(id);

  bool isEquipped(String category, String id) {
    switch (category) {
      case 'Avatar':
        return _equippedAvatar == id;
      case 'Frame':
        return _equippedFrame == id;
      case 'Box':
        return _equippedBox == id;
      case 'Line':
        return _equippedLine == id;
      default:
        return false;
    }
  }

  Future<void> unlockItem(String id) async {
    _ownedIds.add(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('cos_owned', _ownedIds.toList());
    notifyListeners();
  }

  Future<void> equipItem(String category, String id) async {
    if (!_ownedIds.contains(id)) return;
    final prefs = await SharedPreferences.getInstance();
    switch (category) {
      case 'Avatar':
        _equippedAvatar = id;
        await prefs.setString('cos_avatar', id);
        break;
      case 'Frame':
        _equippedFrame = id;
        await prefs.setString('cos_frame', id);
        break;
      case 'Box':
        _equippedBox = id;
        await prefs.setString('cos_box', id);
        break;
      case 'Line':
        _equippedLine = id;
        await prefs.setString('cos_line', id);
        break;
    }
    notifyListeners();
  }

  Future<int> claimDailyReward() async {
    if (_dailyClaimedToday) return 0;
    const rewards = [50, 100, 150, 200, 300, 400, 750];
    final reward = rewards[(_dailyStreakDay - 1).clamp(0, rewards.length - 1)];
    _dailyClaimedToday = true;
    _dailyStreakDay = (_dailyStreakDay % 7) + 1;

    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString('daily_claim_date', today);
    await prefs.setInt('daily_streak_day', _dailyStreakDay);
    notifyListeners();
    return reward;
  }

  void setMuteOpponent(bool mute) {
    _muteOpponent = mute;
    notifyListeners();
  }
}
