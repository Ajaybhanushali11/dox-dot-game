import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/player.dart';
import 'auth/auth_service.dart';
import '../config/api_config.dart';

class FriendService {
  final String baseUrl = ApiConfig.baseUrl;
  final AuthService _authService = AuthService();

  // Get current friends, incoming requests, and outgoing sent requests
  Future<Map<String, List<Player>>> getFriendsAndRequests() async {
    final token = await _authService.getToken();
    if (token == null) {
      print('FriendService: No token found');
      return {'friends': [], 'requests': [], 'sentRequests': []};
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/players/friends'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> friendsJson = data['friends'] ?? [];
        final List<dynamic> requestsJson = data['friendRequests'] ?? [];
        final List<dynamic> sentRequestsJson = data['sentRequests'] ?? [];

        final List<Player> rawFriends =
            friendsJson.map((p) => Player.fromJson(p)).toList();
        final List<Player> rawRequests =
            requestsJson.map((p) => Player.fromJson(p)).toList();
        final List<Player> rawSentRequests =
            sentRequestsJson.map((p) => Player.fromJson(p)).toList();

        // Client-side deduplication safeguard
        final seenFriendIds = <String>{};
        final List<Player> friends = [];
        for (final f in rawFriends) {
          if (seenFriendIds.add(f.id)) {
            friends.add(f);
          }
        }

        final seenReqIds = <String>{};
        final List<Player> requests = [];
        for (final r in rawRequests) {
          if (seenReqIds.add(r.id)) {
            requests.add(r);
          }
        }

        final seenSentIds = <String>{};
        final List<Player> sentRequests = [];
        for (final s in rawSentRequests) {
          if (seenSentIds.add(s.id)) {
            sentRequests.add(s);
          }
        }

        return {
          'friends': friends,
          'requests': requests,
          'sentRequests': sentRequests,
        };
      } else {
        print(
            'FriendService: Failed to fetch friends list: ${response.statusCode}');
      }
    } catch (e) {
      print('FriendService: Error in getFriendsAndRequests: $e');
    }
    return {'friends': [], 'requests': [], 'sentRequests': []};
  }

  // Get live player profile by userId or _id (Issue 2)
  Future<Player?> getLivePlayerProfile(String playerIdOrUserId) async {
    final token = await _authService.getToken();
    if (token == null || playerIdOrUserId.isEmpty) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/players/live/$playerIdOrUserId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Player.fromJson(data);
      }
    } catch (e) {
      print('FriendService: Error in getLivePlayerProfile: $e');
    }
    return null;
  }

  // Remove a buddy
  Future<bool> removeBuddy(
      {String? recipientId, String? recipientUsername}) async {
    final token = await _authService.getToken();
    if (token == null) {
      print('FriendService: No token found');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/players/friends/remove'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          if (recipientId != null) 'buddyId': recipientId,
          if (recipientUsername != null) 'buddyUsername': recipientUsername,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        print(
            'FriendService: Failed to remove buddy: ${data['message'] ?? response.statusCode}');
      }
    } catch (e) {
      print('FriendService: Error in removeBuddy: $e');
    }
    return false;
  }

  // Add mutual buddy (for in-game accepted requests)
  Future<bool> addMutualBuddy(
      {String? recipientId, String? recipientUsername}) async {
    final token = await _authService.getToken();
    if (token == null) {
      print('FriendService: No token found');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/players/friends/add-mutual'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          if (recipientId != null) 'buddyId': recipientId,
          if (recipientUsername != null) 'buddyUsername': recipientUsername,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        print(
            'FriendService: Failed to add mutual buddy: ${data['message'] ?? response.statusCode}');
      }
    } catch (e) {
      print('FriendService: Error in addMutualBuddy: $e');
    }
    return false;
  }

  // Send a friend request
  Future<bool> sendFriendRequest(
      {String? recipientId, String? recipientUsername}) async {
    final token = await _authService.getToken();
    if (token == null) {
      print('FriendService: No token found');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/players/friend-request/send'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          if (recipientId != null) 'recipientId': recipientId,
          if (recipientUsername != null) 'recipientUsername': recipientUsername,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        print(
            'FriendService: Failed to send friend request: ${data['message'] ?? response.statusCode}');
      }
    } catch (e) {
      print('FriendService: Error in sendFriendRequest: $e');
    }
    return false;
  }

  // Accept a friend request
  Future<bool> acceptFriendRequest(String requesterId) async {
    final token = await _authService.getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/players/friend-request/accept'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requesterId': requesterId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('FriendService: Error in acceptFriendRequest: $e');
    }
    return false;
  }

  // Decline a friend request
  Future<bool> declineFriendRequest(String requesterId) async {
    final token = await _authService.getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/players/friend-request/decline'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'requesterId': requesterId}),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('FriendService: Error in declineFriendRequest: $e');
    }
    return false;
  }

  // Search for players by username
  Future<List<Player>> searchPlayers(String query) async {
    final token = await _authService.getToken();
    if (token == null || query.trim().isEmpty) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/players/search?username=$query'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((p) => Player.fromJson(p)).toList();
      } else {
        print(
            'FriendService: Failed to search players: ${response.statusCode}');
      }
    } catch (e) {
      print('FriendService: Error in searchPlayers: $e');
    }
    return [];
  }
}
