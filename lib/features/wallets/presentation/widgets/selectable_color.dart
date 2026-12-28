import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';

class SelectableColor extends StatelessWidget {
  const SelectableColor({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeSize = AppDim.spacing20;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: AppDim.xxl,
          height: AppDim.xxl,
          padding: EdgeInsets.all(selected ? AppDim.xs : AppDim.xxs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color ?? c.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (color == null && !selected)
                  Icon(
                    Icons.block_rounded,
                    size: AppDim.smallIconSize,
                    color: c.textSecondary,
                  ),
                if (selected)
                  Container(
                    width: badgeSize,
                    height: badgeSize,
                    decoration: BoxDecoration(
                      color: c.onPrimary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: c.primary,
                        width: AppDim.borderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: AppDim.miniIconSize,
                      color: c.primary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
