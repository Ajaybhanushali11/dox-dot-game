import 'package:flutter/material.dart';
import '../service/auth/auth_service.dart';
import 'main_menu.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onToggle;
  const RegisterScreen({Key? key, required this.onToggle}) : super(key: key);

  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final AuthService authService = AuthService();
  bool isLoading = false;

  String? passwordError;

  bool isValidPassword(String password) {
    return password.length >= 6 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password);
  }

  void handleRegister() async {
    setState(() => isLoading = true);

    if (passwordController.text != confirmPasswordController.text) {
      setState(() {
        passwordError = "Passwords do not match.";
        isLoading = false;
      });
      return;
    }

    if (!isValidPassword(passwordController.text)) {
      setState(() {
        passwordError = "Password must be at least 6 chars, include a number & uppercase letter.";
        isLoading = false;
      });
      return;
    }

    final response = await authService.register(
      emailController.text,
      passwordController.text,
    );

    if (response['success']) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainMenu()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message'])));
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
            TextField(controller: passwordController, decoration: const InputDecoration(labelText: "Password"), obscureText: true),
            TextField(controller: confirmPasswordController, decoration: const InputDecoration(labelText: "Confirm Password"), obscureText: true),
            if (passwordError != null) Text(passwordError!, style: TextStyle(color: Colors.red)),
            const SizedBox(height: 20),
            isLoading ? CircularProgressIndicator() : ElevatedButton(onPressed: handleRegister, child: const Text("Sign Up")),
            TextButton(onPressed: widget.onToggle, child: const Text("Already have an account? Login")),
          ],
        ),
      ),
    );
  }
}
