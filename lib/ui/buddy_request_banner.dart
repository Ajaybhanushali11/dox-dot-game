import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';
import '../widgets/avatar_widget.dart';

/// A top-of-screen animated banner shown to the receiving player when
/// someone sends them a buddy request during a multiplayer game.
/// Shows only "Accept" and auto-dismisses after 2 seconds.
class BuddyRequestBanner extends StatefulWidget {
  final String senderUsername;
  final String senderAvatarUrl;
  final VoidCallback onAccept;
  final VoidCallback? onDismiss;
  final Duration autoDismissAfter;

  const BuddyRequestBanner({
    super.key,
    required this.senderUsername,
    required this.senderAvatarUrl,
    required this.onAccept,
    this.onDismiss,
    this.autoDismissAfter = const Duration(seconds: 2),
  });

  @override
  State<BuddyRequestBanner> createState() => _BuddyRequestBannerState();
}

class _BuddyRequestBannerState extends State<BuddyRequestBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _controller.forward();

    // Auto-dismiss after 2 seconds without rejecting/removing from DB
    Future.delayed(widget.autoDismissAfter, () {
      if (mounted && !_dismissed) _dismiss(accepted: false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss({required bool accepted}) async {
    if (_dismissed) return;
    _dismissed = true;
    await _controller.reverse();
    if (accepted) {
      widget.onAccept();
    } else {
      widget.onDismiss?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.lg, vertical: AppDimensions.sm),
          child: ClipRRect(
            borderRadius: AppDimensions.radiusXLBorder,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg, vertical: AppDimensions.md),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccentAlpha(0.92),
                  borderRadius: AppDimensions.radiusXLBorder,
                  border: Border.all(
                    color: AppColors.primaryLightAlpha(0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: AppColors.primaryAlpha(0.35),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // ── Avatar ──────────────────────────────────────────────
                    _buildAvatar(),
                    const SizedBox(width: AppDimensions.md),

                    // ── Text ────────────────────────────────────────────────
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person_add_rounded,
                                  color: AppColors.gold,
                                  size: AppDimensions.iconXS + 2),
                              const SizedBox(width: 5),
                              Text(
                                'Buddy Request',
                                style: AppTextStyles.inter(
                                  color: AppColors.gold,
                                  fontSize: AppDimensions.fontXS + 1,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: widget.senderUsername,
                                  style: AppTextStyles.inter(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppDimensions.fontMD,
                                  ),
                                ),
                                TextSpan(
                                  text: ' wants to add you as a Buddy!',
                                  style: AppTextStyles.inter(
                                    color: AppColors.white70,
                                    fontSize: AppDimensions.fontSM + 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),

                    // ── Accept Only Button (Issue 4: No Reject button) ────────
                    _acceptBtn(
                      onTap: () => _dismiss(accepted: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primaryLight, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryAlpha(0.5),
            blurRadius: 8,
          ),
        ],
      ),
      child: AvatarWidget(
        username: widget.senderUsername,
        profileImage: widget.senderAvatarUrl,
        radius: 23,
      ),
    );
  }

  Widget _acceptBtn({required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF66BB6A), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withValues(alpha: 0.5),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_rounded, color: AppColors.white, size: 16),
            const SizedBox(width: 5),
            Text(
              'Accept',
              style: AppTextStyles.inter(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
                fontSize: AppDimensions.fontSM + 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
