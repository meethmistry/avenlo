import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/extensions/context_ext.dart';

class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inactiveColor = context.isDark ? c.border : c.textDisabled;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      spacing: AppDim.xs,
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: AppMotion.standard,
          curve: AppMotion.standardCurve,
          width: active ? AppDim.activeIndicatorWidth : AppDim.s,
          height: AppDim.s,
          decoration: BoxDecoration(
            color: active ? c.primary : inactiveColor,
            borderRadius: BorderRadius.circular(AppDim.rFull),
          ),
        );
      }),
    );
  }
}
