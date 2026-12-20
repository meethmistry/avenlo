import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';

class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.index,
  });

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inactiveColor = context.isDark
        ? c.border
        : c.textDisabled.withValues(alpha: 0.6);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      spacing: 4,
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: active ? 28 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? c.primary : inactiveColor,
            borderRadius: BorderRadius.circular(AppDim.rFull),
          ),
        );
      }),
    );
  }
}
