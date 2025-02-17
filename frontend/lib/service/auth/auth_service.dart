import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final String baseUrl = 'http://192.168.0.103:3000';

  // Logout function
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token'); // Token ko remove karte hain

    // Token ko print karenge (confirm karne ke liye logout ke baad token remove ho gaya hai)
    print('Token after logout: ${prefs.getString('token')}');
  }

  // Register User
  Future<String> register(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 201) {
      return 'User registered successfully';
    } else {
      return 'Error: ${jsonDecode(response.body)['message']}';
    }
  }

  // Login User
  Future<Map<String, dynamic>> login(String email, String password) async {
    print('Sending login request for email: $email');
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    print('Received response with status: ${response.statusCode}');

    final responseData = json.decode(response.body);

    print('Response data: $responseData');
    if (response.statusCode == 200) {
      // Store token in SharedPreferences after successful login
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', responseData['token']); // Save token

      // Token ko print karenge (login ke baad token store ho gaya hai)
      print('Token after login: ${prefs.getString('token')}');

      return responseData; // Return response data including token
    } else {
      throw Exception('Failed to login: ${responseData['message']}');
    }
  }
}
