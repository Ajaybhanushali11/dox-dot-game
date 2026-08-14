import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_text_styles.dart';

class MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final VoidCallback onTap;

  const MenuCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [backgroundColor.withValues(alpha: 0.9), backgroundColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppDimensions.radiusLGBorder,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(2, 4),
            ),
          ],
          border:
              Border.all(color: AppColors.white.withValues(alpha: 0.5), width: 2),
        ),
        child: Padding(
          padding: AppDimensions.paddingAllMD,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Title + Icon in a Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.inter(
                      fontSize: AppDimensions.fontLG - 1,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Gap(AppDimensions.sm),
                  Icon(
                    icon,
                    size: AppDimensions.fontXXL,
                    color: AppColors.white,
                  ),
                ],
              ),
              const Gap(6),
              // Subtitle
              Text(subtitle,
                  style: AppTextStyles.bodyExtraSmall(
                    color: AppColors.white70,
                  ),
                  textAlign: TextAlign.start),
            ],
          ),
        ),
      ),
    );
  }
}
