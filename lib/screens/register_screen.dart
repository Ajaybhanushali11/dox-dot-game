// lib/screens/register_screen.dart

import 'package:flutter/material.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../service/auth/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import 'main_menu.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onToggle;
  const RegisterScreen({super.key, required this.onToggle});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final AuthService authService = AuthService();

  bool isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? emailError;
  String? passwordError;
  String? confirmPasswordError;
  bool _isFormValid = false;

  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _confirmTouched = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();

    emailController.addListener(_validateFields);
    passwordController.addListener(_validateFields);
    confirmPasswordController.addListener(_validateFields);
  }

  @override
  void dispose() {
    emailController.removeListener(_validateFields);
    passwordController.removeListener(_validateFields);
    confirmPasswordController.removeListener(_validateFields);
    _animController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  bool isValidPassword(String password) {
    return password.length >= 6 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password);
  }

  void _validateFields() {
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmPasswordController.text;

    if (email.isNotEmpty) _emailTouched = true;
    if (password.isNotEmpty) _passwordTouched = true;
    if (confirm.isNotEmpty) _confirmTouched = true;

    String? eErr;
    String? pErr;
    String? cErr;

    if (_emailTouched) {
      if (email.isEmpty) {
        eErr = "Email is required.";
      } else if (!isValidEmail(email)) {
        eErr = "Enter a valid email address.";
      }
    }

    if (_passwordTouched) {
      if (password.isEmpty) {
        pErr = "Password is required.";
      } else if (!isValidPassword(password)) {
        pErr = "Min 6 chars, include uppercase & number.";
      }
    }

    if (_confirmTouched) {
      if (confirm.isEmpty) {
        cErr = "Confirm password is required.";
      } else if (confirm != password) {
        cErr = "Passwords do not match.";
      }
    }

    setState(() {
      emailError = eErr;
      passwordError = pErr;
      confirmPasswordError = cErr;
      _isFormValid = (isValidEmail(email) &&
          isValidPassword(password) &&
          confirm == password);
    });
  }

  void handleRegister() async {
    _validateFields();
    if (!_isFormValid || isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await authService.register(
        emailController.text.trim(),
        passwordController.text,
      );

      if (response['success'] == true) {
        if (mounted) {
          AnimatedNavigator.navigateWithFadeAndSlide(context, const MainMenu());
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Registration failed.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: _buildCard(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    const cardColor = Color(0xFFF5F5F5);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 30,
            spreadRadius: 2,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Logo
          _buildLogo(),
          const SizedBox(height: 24),

          // Email field
          _buildFilledField(
            controller: emailController,
            hintText: "Enter your email",
            keyboardType: TextInputType.emailAddress,
            errorText: emailError,
          ),
          const SizedBox(height: 14),

          // Password field
          _buildFilledField(
            controller: passwordController,
            hintText: "Enter your password",
            obscureText: _obscurePassword,
            errorText: passwordError,
            trailing: GestureDetector(
              onTap: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              child: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.white54,
                size: AppDimensions.iconSM,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Confirm Password field
          _buildFilledField(
            controller: confirmPasswordController,
            hintText: "Confirm your password",
            obscureText: _obscureConfirm,
            errorText: confirmPasswordError,
            trailing: GestureDetector(
              onTap: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              child: Icon(
                _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                color: AppColors.white54,
                size: AppDimensions.iconSM,
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Register button
          isLoading
              ? const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.orange),
                  strokeWidth: 2.5,
                )
              : _buildSignUpButton(),
          const SizedBox(height: 20),

          // Toggle link
          GestureDetector(
            onTap: () {
              AudioHelper.playLineTapSound(true);
              widget.onToggle();
            },
            child: Text(
              "Already have an account? Login",
              style: AppTextStyles.bodyMedium(
                color: Colors.orange,
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXL),
        child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildFilledField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    String? errorText,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF3C3C3C),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  obscureText: obscureText,
                  style: AppTextStyles.bodyMedium(color: AppColors.white),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle:
                        AppTextStyles.bodyMedium(color: AppColors.white54),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12, horizontal: 0),
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText,
            style: AppTextStyles.bodySmall(color: AppColors.error),
          ),
        ],
      ],
    );
  }

  Widget _buildSignUpButton() {
    final bool canPress = _isFormValid && !isLoading;
    return ElevatedButton(
      onPressed: canPress
          ? () {
              AudioHelper.playLineTapSound(true);
              handleRegister();
            }
          : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: canPress ? Colors.orange : Colors.grey.shade400,
        disabledBackgroundColor: Colors.grey.shade400,
        foregroundColor: AppColors.white,
        disabledForegroundColor: Colors.white70,
        elevation: canPress ? 6 : 0,
        shadowColor: canPress ? Colors.orange.withValues(alpha: 0.6) : Colors.transparent,
        padding:
            const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        "Sign Up",
        style: AppTextStyles.buttonText(color: AppColors.white),
      ),
    );
  }
}
