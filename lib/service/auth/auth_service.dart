import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/player.dart';
import '../../provider/player_provider.dart';
import '../../config/api_config.dart';

class AuthService {
  String get baseUrl => ApiConfig.baseUrl;

  /// Token save karne ka function
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.reload();
    print('Token saved: $token');

    // Save hone ke baad confirm karne ke liye
    final savedToken = await getToken();
    print('Saved token after storing: $savedToken');
  }

  /// Token fetch karne ka function
  Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      return token;
    } catch (e) {
      print('Token fetch error: $e');
      return null;
    }
  }

  /// Logout function (token & player clear karega)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('player');
    print('User logged out.');
  }

  /// Login status check karne ka function
  Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      if (token == null) return false;

      // Backend se token verify karega
      final response = await http.post(
        Uri.parse('$baseUrl/verifyToken'),
        headers: {'Authorization': 'Bearer $token'},
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Token verification error: $e');
      return false;
    }
  }

  Future<Player?> getUserProfile(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Player.fromJson(data);
      } else {
        print("getUserProfile failed: ${response.statusCode}");
      }
    } catch (e) {
      print("getUserProfile error: $e");
    }
    return null;
  }

  /// Token status check: returns 'valid', 'invalid', or 'offline'
  Future<String> verifyTokenStatus(String token) async {
    try {
      print('Verifying token with backend...');
      final response = await http.post(
        Uri.parse('$baseUrl/verifyToken'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      ).timeout(const Duration(seconds: 5));

      print('Token verification response: ${response.body}');
      print('Response status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Decoded verification data: $data');
        return (data['valid'] ?? false) ? 'valid' : 'invalid';
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        return 'invalid';
      }
      return 'offline';
    } catch (e) {
      print('Token verification offline/error: $e');
      return 'offline';
    }
  }

  /// Token verify karega backend se
  Future<bool> verifyToken(String token) async {
    return (await verifyTokenStatus(token)) == 'valid';
  }

  /// Registration API call
  Future<Map<String, dynamic>> register(String email, String password) async {
    print("📤 Sending request to: $baseUrl/register");
    final requestBody = jsonEncode({'email': email, 'password': password});
    print("📤 Request body: $requestBody");

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException("Request timed out"),
      );
      print("📥 Response status: ${response.statusCode}");
      print("📥 Response body: ${response.body}");

      if (response.statusCode == 201) {
        final data = json.decode(response.body);

        if (data['token'] == null || data['player'] == null) {
          throw Exception('Token or player data missing in response');
        }
        final token = data['token'] as String;
        final playerJson = data['player'] as Map<String, dynamic>;

        if (token.isNotEmpty) {
          await saveToken(token);
          final player = Player.fromJson(playerJson);
          await savePlayer(player);
          return {
            'success': true,
            'message': 'User registered successfully',
            'player': player,
            'token': token,
          };
        } else {
          return {'success': false, 'message': 'Token missing in response'};
        }
      }

      String errorMessage = 'Registration failed (${response.statusCode})';
      try {
        final errorData = json.decode(response.body);
        if (errorData is Map && errorData['message'] != null) {
          errorMessage = errorData['message'].toString();
        }
      } catch (_) {}
      return {'success': false, 'message': errorMessage};
    } on TimeoutException catch (e) {
      print("⏱️ TIMEOUT ERROR: $e");
      rethrow;
    } catch (e, stackTrace) {
      print("❌ ERROR TYPE: ${e.runtimeType}");
      print("❌ ERROR MESSAGE: $e");
      print("❌ STACK TRACE: $stackTrace");
      rethrow;
    }
  }

  Future<void> savePlayer(Player player) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('player', jsonEncode(player.toJson()));
  }

  Future<Player?> getPlayer() async {
    final prefs = await SharedPreferences.getInstance();
    final playerJson = prefs.getString('player');

    if (playerJson != null) {
      print('Loaded player: $playerJson');

      return Player.fromJson(jsonDecode(playerJson));
    }
    return null;
  }

  Future<Map<String, dynamic>> login(
    String email,
    String password,
    BuildContext context,
  ) async {
    print("📤 Sending request to: $baseUrl/login");
    final requestBody = jsonEncode({'email': email, 'password': password});
    print("📤 Request body: $requestBody");

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException("Request timed out"),
      );
      print("📥 Response status: ${response.statusCode}");
      print("📥 Response body: ${response.body}");

      Map<String, dynamic> data = {};
      try {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}

      if (response.statusCode == 200) {
        if (data['token'] == null || data['player'] == null) {
          throw Exception('Token or player data missing in response');
        }

        final token = data['token'] as String;
        final playerData = data['player'] as Map<String, dynamic>;
        final player = Player.fromJson(playerData);

        await saveToken(token);
        await savePlayer(player);

        Provider.of<PlayerProvider>(context, listen: false).setPlayer(player);

        return {
          'success': true,
          'message': 'Login successful',
          'player': player
        };
      } else {
        final errorMsg =
            data['message'] ?? 'Login failed due to an unknown error.';
        throw Exception(errorMsg);
      }
    } on TimeoutException catch (e) {
      print("⏱️ TIMEOUT ERROR: $e");
      rethrow;
    } catch (e, stackTrace) {
      print("❌ ERROR TYPE: ${e.runtimeType}");
      print("❌ ERROR MESSAGE: $e");
      print("❌ STACK TRACE: $stackTrace");
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateUsername(
    String newUsername, {
    String country = '',
    String profileImage = '',
  }) async {
    final token = await getToken();
    if (token == null) throw Exception("Token not found");

    final response = await http.post(
      Uri.parse('$baseUrl/update-username'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'username': newUsername,
        'country': country,
        'profileImage': profileImage,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      final player = Player.fromJson(data['player']);
      await savePlayer(player);
      return {'success': true, 'player': player};
    } else {
      throw Exception(data['message'] ?? 'Failed to update username');
    }
  }
}
