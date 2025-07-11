import 'package:flutter/material.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../component/gradient_background.dart';
import '../models/player.dart';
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
        passwordError =
            "Password must be at least 6 chars, include a number & uppercase letter.";
        isLoading = false;
      });
      return;
    }

    final response = await authService.register(
      emailController.text,
      passwordController.text,
    );

    if (response['success']) {
          final player = response['player'] as Player;

      /* Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainMenu()),
      );*/
      AnimatedNavigator.navigateWithFadeAndSlide(context, MainMenu());
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(response['message'])));
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //  resizeToAvoidBottomInset: false, // ✅ Yeh line add karo

      body: GradientBackground(
        centerColors: [
          Colors.white,
          // const Color.fromRGBO(100, 181, 246, 1)
        ], // Center Color
        cornerColors: [
          // Colors.blue.shade800,
          // Colors.blue.shade800,
          Colors.blue.shade800,
          Colors.blue.shade800,
        ],
        child: Center(
          child: Container(
            width: 350,
            // height: 500,            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  spreadRadius: 3,
                  blurRadius: 7,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Text("Register", style: TextStyle(fontSize: 24)),
                  // Game Logo at the top
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        image: DecorationImage(
                          image: AssetImage('assets/images/logo.png'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Email TextField wrapped in a container with styling
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF333333), // Dark input background
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: emailController,
                      style: TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Enter your email",
                        hintStyle:
                            TextStyle(color: Colors.white.withOpacity(0.7)),
                        errorText: null,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Password TextField wrapped in a container with styling
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF333333), // Dark input background
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: passwordController,
                      obscureText: true,
                      style: TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Enter your password",
                        hintStyle:
                            TextStyle(color: Colors.white.withOpacity(0.7)),
                        errorText: passwordError,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Confirm Password TextField wrapped in a container with styling
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF333333), // Dark input background
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: confirmPasswordController,
                      obscureText: true,
                      style: TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Confirm your password",
                        hintStyle:
                            TextStyle(color: Colors.white.withOpacity(0.7)),
                        errorText: null,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Register Button with accent color
                  isLoading
                      ? const CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.orange),
                        )
                      : ElevatedButton(
                          onPressed: () {
                            AudioHelper.playLineTapSound(true);
                            handleRegister();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            "Sign Up",
                            style: TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                  const SizedBox(height: 20),

                  // Login Button with accent color
                  TextButton(
                    onPressed: () {
                      AudioHelper.playLineTapSound(true);
                      widget.onToggle();
                    }, // Toggle between Login and Register
                    child: const Text(
                      "Already have an account? Login",
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
