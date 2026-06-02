import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/player.dart';
import '../../provider/player_provider.dart';

class AuthService {
  final String baseUrl = 'http://192.168.0.104:3000';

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
      print('Fetched Token: $token');

      // Token null hua to thodi der ke liye retry karega
      if (token == null) {
        print('Token null, retrying in 1 second...');
        await Future.delayed(const Duration(seconds: 1));
        final retryToken = prefs.getString('token');
        print('Retry Fetched Token: $retryToken');
        return retryToken;
      }

      return token;
    } catch (e) {
      print('Token fetch error: $e');
      return null;
    }
  }

  /// Logout function (token clear karega)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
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

  /// Token verify karega backend se
  Future<bool> verifyToken(String token) async {
    try {
      print('Verifying token with backend...');
      final response = await http.post(
        Uri.parse('$baseUrl/verifyToken'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token'
        },
      );

      print('Token verification response: ${response.body}');
      print('Response status code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Decoded verification data: $data');
        return data['valid'] ?? false;
      }
    } catch (e) {
      print('Token verification error: $e');
    }
    return false;
  }

  /// Registration API call
  Future<Map<String, dynamic>> register(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 201) {
      final data = json.decode(response.body);

      if (data['token'] == null) {
        throw Exception('Token missing in response');
      }
      final token = data['token'];
      final playerJson = data['player'];

      if (token != null && token.isNotEmpty) {
        await saveToken(token);
        final player = Player.fromJson(playerJson); // convert Map to Player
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
    return {'success': false, 'message': 'Registration failed'};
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
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = json.decode(response.body);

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
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }
}
