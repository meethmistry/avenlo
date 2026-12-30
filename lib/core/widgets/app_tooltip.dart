import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// Shared tooltip used across the app.
///
/// The tooltip is centered on the trigger, placed above it by default with a
/// clear [AppDim.s] gap between the trigger's edge and the bubble, and clamped
/// inside the screen with [AppDim.m] horizontal margins. If there is not enough
/// room above, it flips below the trigger while keeping the same gap.
class AppTooltip extends StatelessWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.preferBelow = false,
  });

  final String message;
  final Widget child;

  /// Whether to prefer showing the tooltip below the child.
  final bool preferBelow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: message,
      preferBelow: preferBelow,
      verticalOffset: AppDim.s,
      padding: EdgeInsets.symmetric(
        horizontal: AppDim.spacing12,
        vertical: AppDim.xs15,
      ),
      margin: EdgeInsets.zero,
      textAlign: TextAlign.center,
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(AppDim.rS),
      ),
      textStyle: AppTextStyle.bodyCompact.copyWith(
        color: c.onPrimary,
        fontWeight: AppTextStyle.weightSemiBold,
        height: AppTextStyle.lineHeightCompact,
      ),
      positionDelegate: _position,
      child: child,
    );
  }

  Offset _position(TooltipPositionContext context) {
    final gap = context.verticalOffset;
    final margin = AppDim.m;
    final targetTop = context.target.dy - context.targetSize.height / 2;
    final targetBottom = context.target.dy + context.targetSize.height / 2;
    final tooltipHeight = context.tooltipSize.height;
    final tooltipWidth = context.tooltipSize.width;
    final overlayWidth = context.overlaySize.width;

    final aboveY = targetTop - gap - tooltipHeight;
    final belowY = targetBottom + gap;
    final maxY = math.max(
      margin,
      context.overlaySize.height - margin - tooltipHeight,
    );
    final fitsAbove = aboveY >= margin;
    final fitsBelow = belowY <= maxY;
    final placeBelow = context.preferBelow
        ? (fitsBelow || !fitsAbove)
        : !fitsAbove;
    final y = placeBelow ? math.min(belowY, maxY) : math.max(aboveY, margin);

    final maxX = overlayWidth - tooltipWidth - margin;
    final x = maxX <= margin
        ? (overlayWidth - tooltipWidth) / 2
        : (context.target.dx - tooltipWidth / 2).clamp(margin, maxX);

    return Offset(x, y);
  }
}
