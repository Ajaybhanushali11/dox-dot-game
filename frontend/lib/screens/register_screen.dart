import 'package:flutter/material.dart';
import '../service/auth/auth_service.dart';
import 'main_menu.dart';

// Email Validator Function
bool isValidEmail(String email) {
  final RegExp emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  return emailRegex.hasMatch(email);
}

// Password Validator Function
bool isValidPassword(String password) {
  final RegExp passwordRegex = RegExp(
      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[!@#$%^&*])[A-Za-z\d!@#$%^&*]{8,}$');
  return passwordRegex.hasMatch(password);
}

class RegisterScreen extends StatefulWidget {
  final VoidCallback onToggle;

  const RegisterScreen({Key? key, required this.onToggle}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final AuthService authService = AuthService();
  String? emailError;
  String? passwordError;
  String? confirmPasswordError;
  bool isLoading = false;

  void handleRegister() async {
    setState(() {
      emailError = null;
      passwordError = null;
      confirmPasswordError = null;
      isLoading = true;
    });

    if (!isValidEmail(emailController.text)) {
      setState(() {
        emailError = "Enter a valid email address.";
        isLoading = false;
      });
      return;
    }

    if (!isValidPassword(passwordController.text)) {
      setState(() {
        passwordError =
            "Password must be at least 8 characters, include an uppercase letter, a number, and a special character.";
        isLoading = false;
      });
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      setState(() {
        confirmPasswordError = "Passwords do not match.";
        isLoading = false;
      });
      return;
    }

    try {
      final message = await authService.register(
        emailController.text,
        passwordController.text,
      );

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      if (message.toLowerCase().contains("successfully")) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => MainMenu()));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Registration failed: $e")));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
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
          TextField(
            controller: confirmPasswordController,
            decoration: InputDecoration(
              labelText: "Confirm Password",
              errorText: confirmPasswordError,
            ),
            obscureText: true,
          ),
          const SizedBox(height: 20),
          isLoading
              ? const CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: handleRegister, child: const Text("Sign Up")),
          TextButton(
              onPressed: widget.onToggle,
              child: const Text("Already have an account? Login"))
        ],
      ),
    );
  }
}
