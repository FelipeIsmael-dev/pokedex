import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.level, this.light = false, this.large = false});

  final int level;
  final bool light;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: 'Lv. $level',
      background: light ? AppColors.blueSoft : AppColors.navy,
      foreground: light ? AppColors.blue : Colors.white,
      fontSize: large ? 12 : 10,
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.fontSize = 10.5,
    this.uppercase = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final double fontSize;
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.8, vertical: fontSize * 0.36),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            uppercase ? label.toUpperCase() : label,
            style: TextStyle(
              color: foreground,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: uppercase ? 0.5 : 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
