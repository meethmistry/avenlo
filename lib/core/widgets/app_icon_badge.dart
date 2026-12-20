import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../utils/app_size.dart';

/// Icon inside a tinted rounded square (or circle).
///
/// AppIconBadge(icon: Icons.payments_outlined)
/// AppIconBadge(icon: Icons.add, color: c.success, background: c.successBg, circle: true)
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.background,
    this.size = 40,
    this.iconSize,
    this.circle = false,
  });

  final IconData icon;
  final Color? color;
  final Color? background;

  /// Design size in logical pixels (scaled for the device).
  final double size;
  final double? iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = AppSize.w(size);

    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(
        color: background ?? c.surfaceVariant,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(AppDim.rM),
      ),
      child: Icon(
        icon,
        color: color ?? c.textPrimary,
        size: iconSize ?? box * 0.5,
      ),
    );
  }
}