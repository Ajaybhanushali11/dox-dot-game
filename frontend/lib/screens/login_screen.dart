/*import 'package:flutter/material.dart';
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
  /*Future<void> handleGoogleSignIn() async {
    var result = await authService.signInWithGoogle();
    if (result['success']) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainMenu()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'])),
      );
    }
  }
*/

  Future<void> handleGoogleSignIn() async {
    var result = await authService.signInWithGoogle();
    if (result['success']) {
      final String? token = result['token'];
      if (token != null && token.isNotEmpty) {
        await saveToken(token);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainMenu()),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'])),
      );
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
                    onPressed: handleGoogleSignIn, child: const Text("Login")),
            TextButton(
                onPressed: widget.onToggle, // Toggle between Login and Register
                child: const Text("Don't have an account? Register"))
          ],
        ),
      ),
    );
  }
}
*/
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../component/gradient_background.dart';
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
      /* Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainMenu()),
      );*/
      AnimatedNavigator.navigateWithFadeAndSlide(context, MainMenu());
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
          AnimatedNavigator.navigateWithFadeAndSlide(context, MainMenu());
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

  /*// Handle Google Sign-In
  Future<void> handleGoogleSignIn() async {
    print("🟡 Google Sign-In Button Clicked!");

    var result = await authService.signInWithGoogle();
    print("🔵 Google Sign-In Result: $result");

    if (result['success']) {
      final String? token = result['token'];
      print("✅ Google JWT Token Received: $token");

      if (token != null && token.isNotEmpty) {
        await saveToken(token);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainMenu()),
        );
      }
    } else {
      print("❌ Google Sign-In Failed: ${result['message']}");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'])),
      );
    }
  }
*/

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        //resizeToAvoidBottomInset: false, // ✅ Yeh line add karo

        body: GradientBackground(
      centerColors: [
        Colors.white,
        //const Color.fromRGBO(100, 181, 246, 1)
      ], // Center Color
      cornerColors: [
        //  Colors.blue.shade800,
        // Colors.blue.shade800,
        Colors.blue.shade800,
        Colors.blue.shade800,
      ],
      child: Center(
        child: Container(
          width: 350,
          // height: 500,
          padding: const EdgeInsets.all(20),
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

                    // colorBlendMode: BlendMode.darken,
                    // color: Colors.black,
                  ),

                  const SizedBox(height: 20),

                  // Email TextField
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF333333),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: emailController,
                      style: TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Enter your email",
                        hintStyle:
                            TextStyle(color: Colors.white.withOpacity(0.7)),
                        errorText: emailError,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Password TextField
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Color(0xFF333333),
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
                  const SizedBox(height: 20),

                  // Login Button
                  isLoading
                      ? const CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.orange),
                        )
                      : ElevatedButton(
                          onPressed: () {
                            AudioHelper.playLineTapSound(true);
                            handleLogin();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            "Login",
                            style: TextStyle(fontSize: 18, color: Colors.white),
                          ),
                        ),
                  const SizedBox(height: 20),

                  // Register Button
                  TextButton(
                    onPressed: () {
                      AudioHelper.playLineTapSound(true);
                      widget.onToggle();
                    },
                    child: const Text(
                      "Don't have an account? Register",
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ]),
          ),
        ),
      ),
    ));
  }
}
