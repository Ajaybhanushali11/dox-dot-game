import 'package:flutter/material.dart';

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

  bool isValidEmail(String email) {
    final RegExp emailRegex =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  void handleLogin() async {
    setState(() {
      emailError = null;
      passwordError = null;
      isLoading = true;
    });

    if (!isValidEmail(emailController.text)) {
      setState(() {
        emailError = "Enter a valid email address.";
        isLoading = false;
      });
      return;
    }

    if (passwordController.text.isEmpty) {
      setState(() {
        passwordError = "Password cannot be empty.";
        isLoading = false;
      });
      return;
    }

    try {
      final response = await authService.login(
        emailController.text,
        passwordController.text,
      );

      if (response['message'] == 'Login successful') {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => MainMenu()));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(response['message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Login failed: $e")));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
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
