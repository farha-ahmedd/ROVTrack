import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Circular profile picture. Shows the decoded [avatar] (base64) if present,
/// otherwise a themed placeholder.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.avatar, this.radius = 24});

  final String? avatar;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = _decode(avatar);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.sonarCyan.withValues(alpha: 0.6)),
        color: AppColors.oceanMid,
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes != null
          ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
          : Icon(Icons.person,
              size: radius, color: AppColors.sonarCyan.withValues(alpha: 0.8)),
    );
  }

  static Uint8List? _decode(String? avatar) {
    if (avatar == null || avatar.isEmpty) return null;
    try {
      return base64Decode(avatar);
    } catch (_) {
      return null;
    }
  }
}
