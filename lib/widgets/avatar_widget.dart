import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AvatarWidget extends StatelessWidget {
  final String username;
  final String? profileImage;
  final File? localImage;
  final double radius;
  final BorderRadius? borderRadius;

  const AvatarWidget({
    Key? key,
    required this.username,
    this.profileImage,
    this.localImage,
    this.radius = 24.0,
    this.borderRadius,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final double size = radius * 2;
    ImageProvider? provider;

    if (localImage != null && !kIsWeb) {
      provider = FileImage(localImage!);
    } else if (profileImage != null &&
        profileImage!.isNotEmpty &&
        !profileImage!.contains('default_avatar') &&
        !profileImage!.contains('profile_pic')) {
      if (profileImage!.startsWith('http') ||
          profileImage!.startsWith('blob:') ||
          profileImage!.startsWith('data:')) {
        provider = NetworkImage(profileImage!);
      } else if (profileImage!.startsWith('assets/')) {
        provider = AssetImage(profileImage!);
      } else if (!kIsWeb) {
        provider = FileImage(File(profileImage!));
      }
    }

    final String displayLetter =
        username.isNotEmpty ? username[0].toUpperCase() : '?';

    // Hash to pick color
    final int hash = username.hashCode.abs();
    final Color bgColor =
        AppColors.avatarPalette[hash % AppColors.avatarPalette.length];

    if (borderRadius != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: borderRadius,
          image: provider != null
              ? DecorationImage(image: provider, fit: BoxFit.cover)
              : null,
        ),
        alignment: Alignment.center,
        child: provider == null
            ? Text(
                displayLetter,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: radius * 0.9,
                ),
              )
            : null,
      );
    }

    if (provider != null) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: provider,
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: Text(
        displayLetter,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.9,
        ),
      ),
    );
  }
}
