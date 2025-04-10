import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final String baseUrl =
      'http://192.168.0.104:3000'; //'http://192.168.0.104:3000';// change local host this and server.js
  /*final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId:
        '514641810836-mvq33esdbs4frldcmtbd9cpc3vtdifba.apps.googleusercontent.com',
  );*/

  /// 🟢 Google Sign-In function
  /*
  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null)
        return {
          'success': false,
          'message': 'Google Sign-In cancelled',
        };

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 🟢 Send Google Token to Backend
      final response = await http.post(
        Uri.parse('$baseUrl/google-login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': googleAuth.idToken}),
      );

      final responseData = jsonDecode(response.body);
      if (response.statusCode == 200 && responseData['success']) {
        await saveToken(responseData['token']);
        return {'success': true, 'message': 'Google login successful'};
      }

      return {'success': false, 'message': responseData['message']};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
*/ /*
  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      // 🚨 User ने Sign-In Cancel किया हो तो
      if (googleUser == null) {
        return {'success': false, 'message': 'Sign-In Cancelled'};
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 🚨 Token Null Check जरूर करें
      if (googleAuth.idToken == null) {
        return {
          'success': false,
          'message': 'Google Token Not Received. Check Configuration!'
        };
      }

      // ✅ Token को Debug करें
      print('Valid Google Token: ${googleAuth.idToken!.substring(0, 20)}...');

      // Rest of the code...
      return {
        'success': true,
        'message': 'Google Sign-In Successful',
        'token': googleAuth.idToken,
      };
    } catch (e) {
      print("Google SignIn Error: $e");
      return {'success': false, 'message': 'Google login failed'};
    }

    // Optional: Fallback return statement to satisfy the return type
    //  return {'success': false, 'message': 'Unknown error occurred'};
  }
*/
////
//////
  /* Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      print("🟡 Google Sign-In Process Started...");

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      print("🔵 Google User: $googleUser");

      // 🚨 User ने Sign-In Cancel किया हो तो
      if (googleUser == null) {
        print("❌ User Canceled Google Sign-In");
        return {'success': false, 'message': 'Sign-In Cancelled'};
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 🚨 Token Null Check जरूर करें
      if (googleAuth.idToken == null) {
        print(
            "🔵 Google Authentication Access Token: ${googleAuth.accessToken}");
        print("🔵 Google Authentication ID Token: ${googleAuth.idToken}");
        print("❌ Google Token Not Received. Check Configuration!");
        return {'success': false, 'message': 'Google Token Not Received'};
      }

      // ✅ Token को Debug करें
      print('✅ Valid Google Token: ${googleAuth.idToken!.substring(0, 20)}...');

      // 🟡 Backend को Token भेजें
      final response = await http.post(
        Uri.parse('$baseUrl/google-login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"token": googleAuth.idToken}),
      );

      final responseData = jsonDecode(response.body);
      print("🔵 Backend Response: $responseData");

      return {
        'success': true,
        'message': responseData['message'],
        'token': responseData['token'],
      };
    } catch (e) {
      print("🔥 Google Sign-In Error: $e");
      return {'success': false, 'message': 'Google login failed'};
    }
  }
*/
  /// 🟢 Token save karne ka function
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.reload();
    print('Token saved: $token');

    // 🟢 Save hone ke baad confirm karne ke liye
    final savedToken = await getToken();
    print('Saved token after storing: $savedToken');
  }

  /// 🟢 Token fetch karne ka function
  Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      print('Fetched Token: $token');

      // 🟢 Token null hua to thodi der ke liye retry karega
      if (token == null) {
        print('Token null, retrying in 1 second...');
        await Future.delayed(Duration(seconds: 1));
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

  /// 🟢 Logout function (token clear karega)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    print('User logged out.');
  }

  /// 🟢 Login status check karne ka function
  Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      if (token == null) return false;

      // Backend से Token Verify करें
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

  /* Future<bool> isLoggedIn() async {
    try {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        return await verifyToken(token);
      }
    } catch (e) {
      print('Token check error: $e');
    }
    return false;
  }
*/
  /// 🟢 Token verify karega backend se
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

  /// 🟢 Registration API call
  Future<Map<String, dynamic>> register(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 201) {
      final data = json.decode(response.body);
      final token = data['token'];
      if (token != null && token.isNotEmpty) {
        await saveToken(token);
        return {'success': true, 'message': 'User registered successfully'};
      } else {
        return {'success': false, 'message': 'Token missing in response'};
      }
    }
    return {'success': false, 'message': 'Registration failed'};
  }

  /// 🟢 Login API call
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('Login response data: $data');

      final token = data['token'];
      if (token != null && token.isNotEmpty) {
        await saveToken(token);
        return {'success': true, 'message': 'Login successful', 'token': token};
      } else {
        return {'success': false, 'message': 'Token missing in response'};
      }
    }
    return {'success': false, 'message': 'Login failed'};
  }
}
