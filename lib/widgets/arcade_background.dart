import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../provider/cosmetics_provider.dart';
import '../provider/player_provider.dart';
import '../service/socket_service.dart';
import '../screens/user_profile_screen.dart';
import '../theme/app_colors.dart';
import 'avatar_widget.dart';

/// Shared bright-blue sunburst background used across the arcade UI.
class ArcadeBackground extends StatelessWidget {
  final Widget child;
  final bool showDots;

  const ArcadeBackground({
    super.key,
    required this.child,
    this.showDots = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF17225A),
        image: DecorationImage(
          image: AssetImage('assets/images/home_background.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: child,
    );
  }
}

class ArcadeBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  final double size;

  const ArcadeBackButton({
    super.key,
    required this.onPressed,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white, width: 1.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: size * 0.42,
          ),
          padding: EdgeInsets.zero,
          tooltip: 'Back',
        ),
      ),
    );
  }
}

class PlayerOnlineIndicator extends StatelessWidget {
  final double size;

  const PlayerOnlineIndicator({
    super.key,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<SocketService>(
      builder: (context, socketService, _) {
        final isOnline = socketService.isConnected &&
            socketService.socket?.connected == true;
        return Container(
          width: size,
          height: size,
          padding: isOnline ? EdgeInsets.zero : EdgeInsets.all(size * 0.22),
          decoration: BoxDecoration(
            color: isOnline ? const Color(0xFF32D477) : const Color(0xFF183D68),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: (isOnline ? const Color(0xFF32D477) : Colors.black)
                    .withValues(alpha: 0.5),
                blurRadius: 4,
              ),
            ],
          ),
          child: isOnline
              ? null
              : const CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Color(0xFFFFD54F),
                ),
        );
      },
    );
  }
}

/// Glossy Boxy mascot used on Splash, Login and Home screens.
class DotsBoxesLogo extends StatelessWidget {
  final double size;

  const DotsBoxesLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      child: CustomPaint(
        painter: _BoxyMascotPainter(),
      ),
    );
  }
}

class _BoxyMascotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final rect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.08,
      size.width * 0.84,
      size.height * 0.84,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(s * 0.22),
    );

    canvas.drawRRect(
      rrect.shift(const Offset(0, 5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF59D), Color(0xFFFFC928)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, s * 0.045),
    );

    final eyePaint = Paint()..color = const Color(0xFF16324F);
    canvas.drawCircle(
      Offset(size.width * 0.34, size.height * 0.43),
      s * 0.055,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.66, size.height * 0.43),
      s * 0.055,
      eyePaint,
    );

    final smile = Path()
      ..moveTo(size.width * 0.34, size.height * 0.57)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.75,
        size.width * 0.66,
        size.height * 0.57,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF16324F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, s * 0.04)
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hexagonal clipped avatar with colored border & optional LV pill.
class HexAvatar extends StatelessWidget {
  final String username;
  final String? profileImage;
  final double size;
  final Color borderColor;
  final double borderWidth;
  final int? level;
  final bool showGlow;

  const HexAvatar({
    super.key,
    required this.username,
    this.profileImage,
    this.size = 48,
    this.borderColor = AppColors.cyanGlow,
    this.borderWidth = 2.5,
    this.level,
    this.showGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + (level != null ? 8 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: size,
            height: size,
            decoration: showGlow
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: borderColor.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
                  )
                : null,
            child: CustomPaint(
              painter: _HexBorderPainter(
                borderColor: borderColor,
                borderWidth: borderWidth,
              ),
              child: Padding(
                padding: EdgeInsets.all(borderWidth + 1.5),
                child: ClipPath(
                  clipper: _HexagonClipper(),
                  child: AvatarWidget(
                    username: username,
                    profileImage: profileImage,
                    radius: size / 2,
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              ),
            ),
          ),
          if (level != null)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.goldStart, AppColors.goldEnd],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.navyBottom, width: 1.5),
                ),
                child: Text(
                  'LV $level',
                  style: GoogleFonts.outfit(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1A1200),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    path.moveTo(w * 0.5, 0);
    path.lineTo(w * 0.95, h * 0.25);
    path.lineTo(w * 0.95, h * 0.75);
    path.lineTo(w * 0.5, h);
    path.lineTo(w * 0.05, h * 0.75);
    path.lineTo(w * 0.05, h * 0.25);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HexBorderPainter extends CustomPainter {
  final Color borderColor;
  final double borderWidth;

  _HexBorderPainter({required this.borderColor, required this.borderWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, 1)
      ..lineTo(w * 0.95, h * 0.25)
      ..lineTo(w * 0.95, h * 0.75)
      ..lineTo(w * 0.5, h - 1)
      ..lineTo(w * 0.05, h * 0.75)
      ..lineTo(w * 0.05, h * 0.25)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  bool shouldRepaint(covariant _HexBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.borderWidth != borderWidth;
}

/// Primary arcade pill/rounded button matching the yellow/green/red/blue CTAs.
class GamePillButton extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color borderColor;
  final Color startColor;
  final Color endColor;
  final Color textColor;
  final VoidCallback? onTap;
  final double height;
  final double borderRadius;
  final double titleFontSize;
  final double subtitleFontSize;
  final double iconSize;

  const GamePillButton({
    super.key,
    required this.label,
    this.subtitle,
    this.icon,
    this.borderColor = Colors.white,
    this.startColor = AppColors.goldStart,
    this.endColor = AppColors.goldEnd,
    this.textColor = Colors.white,
    this.onTap,
    this.height = 52,
    this.borderRadius = 16,
    this.titleFontSize = 16,
    this.subtitleFontSize = 11,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AudioHelper.playLineTapSound(true);
              onTap!();
            },
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [startColor, endColor],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.92),
              width: 2.2,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: endColor.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: textColor, size: iconSize),
                const SizedBox(width: 8),
              ],
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                      letterSpacing: 0.8,
                      shadows: const [
                        Shadow(
                          color: Colors.black38,
                          blurRadius: 3,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: GoogleFonts.inter(
                        fontSize: subtitleFontSize,
                        fontWeight: FontWeight.w600,
                        color: textColor.withValues(alpha: 0.78),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top compact bar with HexAvatar, username + LV badge, Coins (+), Gems (+) used across Home, Shop, Gear, Events.
class TopCurrencyHeader extends StatelessWidget {
  final VoidCallback? onOpenShop;

  const TopCurrencyHeader({super.key, this.onOpenShop});

  @override
  Widget build(BuildContext context) {
    final player = Provider.of<PlayerProvider>(context).currentPlayer;
    final cosmetics = Provider.of<CosmeticsProvider>(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1D5EA8).withValues(alpha: 0.90),
            const Color(0xFF133C85).withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF5DA2F0).withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                AudioHelper.playLineTapSound(true);
                AnimatedNavigator.navigateWithFadeAndSlide(
                  context,
                  const UserProfileScreen(),
                  opaque: false,
                );
              },
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      HexAvatar(
                        username: player?.username ?? 'Player',
                        profileImage: player?.profileImage,
                        size: 40,
                        borderColor: cosmetics.frameColor,
                        borderWidth: 2.2,
                      ),
                      const Positioned(
                        top: -2,
                        right: -2,
                        child: PlayerOnlineIndicator(size: 13),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          player?.username ?? 'Guest',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 1.5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.goldStart, AppColors.goldEnd],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'LV ${player?.level ?? 1}',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppColors.arcadeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _currencyChip(
                  icon: Icons.monetization_on_rounded,
                  iconColor: AppColors.goldStart,
                  value: '${player?.coins ?? 0}',
                  onAdd: onOpenShop,
                ),
                const SizedBox(width: 6),
                _currencyChip(
                  icon: Icons.diamond_rounded,
                  iconColor: const Color(0xFF38BDF8),
                  value: '${player?.diamonds ?? 0}',
                  onAdd: onOpenShop,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _currencyChip({
    required IconData icon,
    required Color iconColor,
    required String value,
    VoidCallback? onAdd,
  }) {
    return _AnimatedCurrencyChip(
      icon: icon,
      iconColor: iconColor,
      value: value,
      onAdd: onAdd,
    );
  }
}

class _AnimatedCurrencyChip extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final VoidCallback? onAdd;

  const _AnimatedCurrencyChip({
    required this.icon,
    required this.iconColor,
    required this.value,
    this.onAdd,
  });

  @override
  State<_AnimatedCurrencyChip> createState() => _AnimatedCurrencyChipState();
}

class _AnimatedCurrencyChipState extends State<_AnimatedCurrencyChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onAdd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1D4B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF3E6BC9)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, __) {
                final scale = 0.92 +
                    (Curves.easeInOut.transform(_controller.value) * 0.12);
                return Transform.scale(
                  scale: scale,
                  child: widget.icon == Icons.monetization_on_rounded
                      ? const GoldCoinIcon(size: 17)
                      : Icon(
                          widget.icon,
                          color: widget.iconColor,
                          size: 16,
                        ),
                );
              },
            ),
            const SizedBox(width: 4),
            Text(
              widget.value,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              width: 17,
              height: 17,
              decoration: const BoxDecoration(
                color: AppColors.greenBtn,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class GoldCoinIcon extends StatelessWidget {
  final double size;

  const GoldCoinIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 0.9,
          colors: [
            Color(0xFFFFF59D),
            Color(0xFFFFD54F),
            Color(0xFFFFA000),
            Color(0xFFE65100),
          ],
          stops: [0.0, 0.35, 0.78, 1.0],
        ),
        border: Border.all(
          color: const Color(0xFFFFE082),
          width: size * 0.10,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 3,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * 0.56,
          height: size * 0.56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFFF8E1).withValues(alpha: 0.8),
              width: size * 0.06,
            ),
          ),
        ),
      ),
    );
  }
}
