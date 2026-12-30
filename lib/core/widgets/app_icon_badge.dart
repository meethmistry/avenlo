import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import 'app_tooltip.dart';

/// Icon inside a tinted rounded square (or circle).
///
/// AppIconBadge(icon: Icons.payments_outlined)
/// AppIconBadge(icon: Icons.add, color: c.success, background: c.successBg, circle: true)
/// AppIconBadge(icon: Icons.close, circle: true, onTap: onClose)
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.background,
    this.size,
    this.iconSize,
    this.circle = false,
    this.borderRadius,
    this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final Color? color;
  final Color? background;

  /// Logical size from shared [AppDim] size tokens. Defaults to
  /// [AppDim.extraLargeBadgeSize].
  final double? size;
  final double? iconSize;
  final bool circle;
  final double? borderRadius;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = size ?? AppDim.extraLargeBadgeSize;
    final bg = background ?? c.surfaceVariant;
    final fg = color ?? c.iconPrimary;
    final iconWidget = Icon(
      icon,
      color: fg,
      size: iconSize ?? box * AppDim.badgeGlyphRatio,
    );

    final resolvedRadius = borderRadius ?? AppDim.rM;
    Widget result;
    if (onTap == null) {
      result = Container(
        width: box,
        height: box,
        decoration: BoxDecoration(
          color: bg,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(resolvedRadius),
        ),
        child: iconWidget,
      );
    } else {
      result = Material(
        color: bg,
        shape: circle
            ? const CircleBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(resolvedRadius),
              ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: circle ? const CircleBorder() : null,
          child: SizedBox(
            width: box,
            height: box,
            child: Center(child: iconWidget),
          ),
        ),
      );
    }

    if (tooltip == null) return result;
    return AppTooltip(message: tooltip!, child: result);
  }
}
