import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../service/auth/auth_service.dart';
import 'main_menu.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onToggle;

  const LoginScreen({Key? key, required this.onToggle}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final AuthService authService = AuthService();
  String? emailError;
  String? passwordError;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    checkToken(); // Check token on app start
  }

  Future<void> checkToken() async {
    final token = await authService.getToken();

    if (token != null && token.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainMenu()),
      );
    } else {
      print("No token found, login required.");
    }
  }

  // Token ko SharedPreferences me save karne ka function
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    print('Token saved: $token');
  }

  // Validate email
  bool isValidEmail(String email) {
    final RegExp emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  bool isValidPassword(String password) {
    final RegExp passwordRegex =
        RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d]{6,}$');
    return passwordRegex.hasMatch(password);
  }

  // Login handle karne ka function
  void handleLogin() async {
    setState(() {
      emailError = null;
      passwordError = null;
      isLoading = true;
    });

    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // Input validation
    if (!isValidEmail(email)) {
      setState(() {
        emailError = "Enter a valid email address.";
        isLoading = false;
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        passwordError = "Password cannot be empty.";
        isLoading = false;
      });
      return;
    }

    if (!isValidPassword(password)) {
      setState(() {
        passwordError =
            "Password must be at least 6 characters, with letters and numbers.";
        isLoading = false;
      });
      return;
    }

    try {
      // call login Api
      final response = await authService.login(
        email,
        password,
      );

      if (response['message'] == 'Login successful') {
        final String? token = response['token']; // Token extract kar rahe hain
        if (token != null && token.isNotEmpty) {
          await saveToken(token); // Token ko save kar rahe hain
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => MainMenu()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Login failed: Token not received")),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] as String)),
        );
      }
    } on Exception catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Login failed: ${e.toString()}")),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Login Screen"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: "Email",
                errorText: emailError,
              ),
            ),
            TextField(
              controller: passwordController,
              decoration: InputDecoration(
                labelText: "Password",
                errorText: passwordError,
              ),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: handleLogin, child: const Text("Login")),
            TextButton(
                onPressed: widget.onToggle, // Toggle between Login and Register
                child: const Text("Don't have an account? Register"))
          ],
        ),
      ),
    );
  }
}
