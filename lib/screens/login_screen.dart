// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../component/audio_helper.dart';
import '../models/player.dart';
import '../provider/player_provider.dart';
import '../service/auth/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import '../widgets/arcade_background.dart';
import 'main_menu.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onToggle;
  const LoginScreen({super.key, required this.onToggle});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final AuthService authService = AuthService();

  String? emailError;
  String? passwordError;
  bool isLoading = false;
  bool _obscurePassword = true;

  bool _emailTouched = false;
  bool _passwordTouched = false;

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

    checkTokenAndLogin();
  }

  @override
  void dispose() {
    emailController.removeListener(_validateFields);
    passwordController.removeListener(_validateFields);
    _animController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  bool _isFormValid = false;

  void _validateFields() {
    final input = emailController.text.trim();
    final password = passwordController.text;

    if (input.isNotEmpty) _emailTouched = true;
    if (password.isNotEmpty) _passwordTouched = true;

    String? newEmailErr;
    String? newPassErr;

    if (_emailTouched) {
      if (input.isEmpty) {
        newEmailErr = "Email is required.";
      } else if (!isValidEmail(input)) {
        newEmailErr = "Enter a valid email address.";
      }
    }

    if (_passwordTouched) {
      if (password.isEmpty) {
        newPassErr = "Password is required.";
      } else if (password.length < 6) {
        newPassErr = "Password must be at least 6 characters.";
      }
    }

    setState(() {
      emailError = newEmailErr;
      passwordError = newPassErr;
      _isFormValid = (isValidEmail(input) &&
          password.length >= 6);
    });
  }

  Future<void> checkTokenAndLogin() async {
    final token = await authService.getToken();
    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      final isValid = await authService.verifyToken(token);
      if (!mounted) return;

      if (isValid) {
        final player = await authService.getPlayer() ??
            await authService.getUserProfile(token);
        if (!mounted) return;

        if (player != null) {
          await authService.savePlayer(player);
          if (!mounted) return;

          Provider.of<PlayerProvider>(context, listen: false).setPlayer(player);
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MainMenu()),
            (route) => false,
          );
        }
      } else {
        await authService.logout();
        if (!mounted) return;
      }
    }
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email);
  }

  void handleLogin() async {
    if (isLoading || !_isFormValid) return;
    _validateFields();
    if (!_isFormValid) return;

    setState(() {
      isLoading = true;
    });

    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    try {
      final response = await authService.login(email, password, context);
      if (!mounted) return;

      if (response['success'] == true) {
        final player = response['player'] as Player;
        Provider.of<PlayerProvider>(context, listen: false).setPlayer(player);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainMenu()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['message'] ?? 'Login failed.'),
            backgroundColor: AppColors.error,
          ),
        );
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
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ArcadeBackground(
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: _buildCard(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    const cardColor = AppColors.arcadeCard;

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
      padding: const EdgeInsets.fromLTRB(28, 34, 28, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Logo
          _buildLogo(),
          const SizedBox(height: 16),
          Text(
            'WELCOME!',
            style: AppTextStyles.outfit(
              color: AppColors.arcadeText,
              fontWeight: FontWeight.w900,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 24),

          // Email field
          _buildFilledField(
            controller: emailController,
            hintText: "Enter your email",
            keyboardType: TextInputType.emailAddress,
            errorText: emailError,
            leading: const Icon(
              Icons.email_rounded,
              color: AppColors.arcadeTextMuted,
              size: AppDimensions.iconSM,
            ),
          ),
          const SizedBox(height: 20),

          // Password field
          _buildFilledField(
            controller: passwordController,
            hintText: "Enter your password",
            obscureText: _obscurePassword,
            errorText: passwordError,
            leading: const Icon(
              Icons.lock_rounded,
              color: AppColors.arcadeTextMuted,
              size: AppDimensions.iconSM,
            ),
            trailing: GestureDetector(
              onTap: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              child: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.arcadeTextMuted,
                size: AppDimensions.iconSM,
              ),
            ),
          ),
          const SizedBox(height: 36),

          // Login button
          isLoading
              ? const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.orange),
                  strokeWidth: 2.5,
                )
              : _buildLoginButton(),
          const SizedBox(height: 24),

          // Toggle link
          GestureDetector(
            onTap: () {
              AudioHelper.playLineTapSound(true);
              widget.onToggle();
            },
            child: Text(
              "Don't have an account? Register",
              style: AppTextStyles.bodyMedium(
                color: Colors.orange,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              AudioHelper.playLineTapSound(true);
              final offlinePlayer = Player(
                id: 'local_player',
                username: 'Guest',
                profileImage: 'assets/images/default_avatar.png',
                coins: 0,
                diamonds: 0,
                wins: 0,
                losses: 0,
                averageScore: 0,
                level: 1,
                xp: 0,
                totalScore: 0,
                gamesPlayed: 0,
                usernameSet: true,
              );
              Provider.of<PlayerProvider>(context, listen: false)
                  .setPlayer(offlinePlayer);
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const MainMenu()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.wifi_off_rounded,
                size: 16, color: AppColors.arcadeBlueMid),
            label: Text(
              "Play Offline (CPU / Pass & Play)",
              style: AppTextStyles.bodySmall(
                color: AppColors.arcadeBlueMid,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return const DotsBoxesLogo(size: 96);
  }

  Widget _buildFilledField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    String? errorText,
    Widget? leading,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.arcadeCardSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              if (leading != null) ...[
                leading,
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  obscureText: obscureText,
                  style:
                      AppTextStyles.bodyMedium(color: AppColors.arcadeText),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle:
                        AppTextStyles.bodyMedium(
                            color: AppColors.arcadeTextMuted),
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
          const SizedBox(height: 5),
          Text(
            errorText,
            style: AppTextStyles.bodySmall(color: AppColors.error),
          ),
        ],
      ],
    );
  }

  Widget _buildLoginButton() {
    final bool canPress = _isFormValid && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
      onPressed: canPress
          ? () {
              AudioHelper.playLineTapSound(true);
              handleLogin();
            }
          : null,
      style: ElevatedButton.styleFrom(
        backgroundColor:
            canPress ? AppColors.arcadeGreen : Colors.grey.shade400,
        disabledBackgroundColor: Colors.grey.shade400,
        foregroundColor: AppColors.white,
        disabledForegroundColor: Colors.white70,
        elevation: canPress ? 6 : 0,
        shadowColor: canPress
            ? AppColors.arcadeGreen.withValues(alpha: 0.6)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.play_arrow_rounded, size: 23),
            const SizedBox(width: 8),
            Text(
              "LOGIN",
              style: AppTextStyles.buttonText(color: AppColors.white),
            ),
          ],
        ),
      ),
    );
  }
}

