import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_style.dart';
import '../constants/app_insets.dart';
import 'app_tooltip.dart';

/// Square action button that matches the text field height and radius.
/// Uses a flat surface-variant fill without a border. Used beside inputs
/// (e.g. the wallet filter trigger).
class AppFieldActionButton extends StatelessWidget {
  const AppFieldActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.badgeCount = 0,
    this.height,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// Shows a small count badge on the corner when greater than zero.
  final int badgeCount;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = height ?? AppDim.inputHeight;
    final enabled = onPressed != null;
    final badgeColor = enabled
        ? c.primary
        : c.primary.withValues(alpha: AppPalette.alphaDisabledSubtle);

    final button = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: enabled
            ? c.surfaceVariant
            : c.surfaceVariant.withValues(alpha: AppPalette.alphaDisabled),
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: InkWell(
          onTap: onPressed,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: AppDim.mediumIconSize,
                color: enabled ? c.iconPrimary : c.iconDisabled,
              ),
              if (badgeCount > 0)
                Positioned(
                  top: AppDim.xs15,
                  right: AppDim.xs15,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: AppDim.m,
                      minHeight: AppDim.m,
                    ),
                    padding: AppInsets.hXXS,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$badgeCount',
                      style: AppTextStyle.countBadge.copyWith(
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tooltip == null) return button;
    return AppTooltip(message: tooltip!, child: button);
  }
}
