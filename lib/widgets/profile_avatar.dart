import 'dart:convert';

import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.photoBase64,
    required this.size,
    this.onTap,
    this.showAddBadge = false,
  });

  final String? photoBase64;
  final double size;
  final VoidCallback? onTap;
  final bool showAddBadge;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.15),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: ClipOval(
        child: _buildImage(),
      ),
    );

    if (!showAddBadge) {
      return onTap == null
          ? avatar
          : GestureDetector(onTap: onTap, child: avatar);
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: const BoxDecoration(
                color: Color(0xFFFF6B35),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_a_photo,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    if (photoBase64 != null && photoBase64!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(photoBase64!),
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      } catch (_) {
        return _placeholder();
      }
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFF1E3A5F),
      child: Icon(
        Icons.person,
        color: Colors.white.withValues(alpha: 0.9),
        size: size * 0.5,
      ),
    );
  }
}
