import 'package:flutter/material.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_motion.dart';
import '../../../core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';

/// Circular currency symbol badge used in the picker preview and list rows.
class CurrencySymbolChip extends StatelessWidget {
  const CurrencySymbolChip({
    super.key,
    required this.symbol,
    required this.selected,
    this.size,
  });

  final String symbol;
  final bool selected;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = size ?? AppDim.largeBadgeSize;
    return AnimatedContainer(
      duration: AppMotion.fast,
      width: box,
      height: box,
      padding: EdgeInsets.all(box * AppDim.badgePaddingRatio),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? c.primary : c.surface,
        shape: BoxShape.circle,
        border: selected ? null : Border.all(color: c.border),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          symbol,
          style: context.text.bodyMedium?.copyWith(
            color: selected ? c.onPrimary : c.textPrimary,
            fontWeight: AppTextStyle.weightBold,
          ),
        ),
      ),
    );
  }
}
