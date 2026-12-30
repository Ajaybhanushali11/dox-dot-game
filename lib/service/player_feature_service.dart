import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth/auth_service.dart';

class PlayerFeatureService {
  final AuthService _auth = AuthService();

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final token = await _auth.getToken();
    if (token == null) throw Exception('Please login again');
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
    final response = method == 'POST'
        ? await http.post(uri, headers: headers, body: jsonEncode(body ?? {}))
        : method == 'PATCH'
            ? await http.patch(uri,
                headers: headers, body: jsonEncode(body ?? {}))
            : await http.get(uri, headers: headers);
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception(
        'The server returned a non-JSON response '
        '(HTTP ${response.statusCode}). Restart or update the backend server.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception(
        'The server returned an unexpected response '
        '(HTTP ${response.statusCode}).',
      );
    }
    final data = decoded;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['message']?.toString() ?? 'Request failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> getMissions() =>
      _request('/api/players/missions');

  Future<Map<String, dynamic>> claimMission(String missionId) =>
      _request('/api/players/missions/claim',
          method: 'POST', body: {'missionId': missionId});

  Future<Map<String, dynamic>> claimDailyReward() => _request(
        '/api/players/daily-reward',
        method: 'PATCH',
        body: {
          'timezoneOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
        },
      );

  Future<Map<String, dynamic>> getDailyRewardStatus() => _request(
        '/api/players/daily-reward'
        '?timezoneOffsetMinutes=${DateTime.now().timeZoneOffset.inMinutes}',
      );

  Future<Map<String, dynamic>> spinLuckyWheel() =>
      _request('/api/players/spin', method: 'POST');

  Future<Map<String, dynamic>> getLuckySpinStatus() =>
      _request('/api/players/spin/status');

  Future<Map<String, dynamic>> getLuckySpinHistory() =>
      _request('/api/players/spin/history');

  Future<Map<String, dynamic>> getWeeklyLeaderboard() =>
      _request('/api/players/leaderboard/weekly');

  Future<void> blockPlayer(String playerId) async {
    await _request('/api/players/block',
        method: 'POST', body: {'playerId': playerId});
  }

  Future<void> unblockPlayer(String playerId) async {
    await _request('/api/players/unblock',
        method: 'POST', body: {'playerId': playerId});
  }

  Future<List<dynamic>> getBlockedPlayers() async {
    final data = await _request('/api/players/blocked');
    return data['blockedPlayers'] as List<dynamic>? ?? [];
  }

  Future<void> reportPlayer(String playerId, String reason) async {
    await _request('/api/players/report',
        method: 'POST', body: {'playerId': playerId, 'reason': reason});
  }

  Future<void> setFreeText(bool enabled) async {
    await _request('/api/players/chat-settings',
        method: 'PATCH', body: {'allowFreeText': enabled});
  }

  Future<Map<String, dynamic>> purchaseCosmetic(String itemId, int price) =>
      _request('/api/players/shop/purchase',
          method: 'POST', body: {'itemId': itemId, 'price': price});
}
