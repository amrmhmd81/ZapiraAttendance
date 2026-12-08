import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.radius = 22,
  });

  final String name;
  final int colorIndex;
  final double radius;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts[1].characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppTheme.avatarColorAt(colorIndex);
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg.withValues(alpha: 0.16),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: bg.withValues(alpha: 0.55), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          _initials,
          style: TextStyle(
            color: bg,
            fontSize: radius * 0.68,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
