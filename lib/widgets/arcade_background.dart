import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../component/animated_navigator.dart';
import '../component/audio_helper.dart';
import '../provider/cosmetics_provider.dart';
import '../provider/player_provider.dart';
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
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.arcadeBlueTop,
            AppColors.arcadeBlueMid,
            AppColors.arcadeBlueBottom,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showDots)
            IgnorePointer(
              child: CustomPaint(
                painter: _ArcadeSunburstPainter(),
              ),
            ),
          if (showDots)
            IgnorePointer(
              child: CustomPaint(
                painter: _SubtleDotGridPainter(),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _ArcadeSunburstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.50, size.height * 0.22);
    final radius = math.max(size.width, size.height) * 0.82;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 18; i++) {
      final start = (i * math.pi * 2 / 18) - math.pi / 36;
      final end = start + math.pi / 36;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(start) * radius,
          center.dy + math.sin(start) * radius,
        )
        ..lineTo(
          center.dx + math.cos(end) * radius,
          center.dy + math.sin(end) * radius,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SubtleDotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double topPadding = 24;
    final paint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    const double step = 34;
    canvas.save();
    canvas.clipRect(
        Rect.fromLTWH(0, topPadding, size.width, size.height - topPadding));
    canvas.translate(0, -20);
    for (double x = 16; x < size.width; x += step) {
      for (double y = 16; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
  final Color startColor;
  final Color endColor;
  final Color textColor;
  final VoidCallback? onTap;
  final double height;
  final double borderRadius;

  const GamePillButton({
    super.key,
    required this.label,
    this.subtitle,
    this.icon,
    this.startColor = AppColors.goldStart,
    this.endColor = AppColors.goldEnd,
    this.textColor = Colors.white,
    this.onTap,
    this.height = 52,
    this.borderRadius = 16,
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
              color: Colors.white.withValues(alpha: 0.92),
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
                Icon(icon, color: textColor, size: 22),
                const SizedBox(width: 8),
              ],
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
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
                        fontSize: 11,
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
        color: AppColors.arcadeCard.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.arcadeCardBorder,
          width: 1.2,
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
          GestureDetector(
            onTap: () {
              AudioHelper.playLineTapSound(true);
              AnimatedNavigator.navigateWithFade(
                context,
                const UserProfileScreen(),
              );
            },
            child: Row(
              children: [
                HexAvatar(
                  username: player?.username ?? 'Player',
                  profileImage: player?.profileImage,
                  size: 40,
                  borderColor: cosmetics.frameColor,
                  borderWidth: 2.2,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 118),
                      child: Text(
                        player?.username ?? 'Guest',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: AppColors.arcadeText,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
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
              ],
            ),
          ),
          const Spacer(),
          _currencyChip(
            icon: Icons.monetization_on_rounded,
            iconColor: AppColors.goldStart,
            value: '${player?.coins ?? 0}',
            onAdd: onOpenShop,
          ),
          const SizedBox(width: 8),
          _currencyChip(
            icon: Icons.diamond_rounded,
            iconColor: const Color(0xFF38BDF8),
            value: '${player?.diamonds ?? 0}',
            onAdd: onOpenShop,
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
          color: AppColors.arcadeCardSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.arcadeCardBorder),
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
                  child: Icon(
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
                color: AppColors.arcadeText,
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
