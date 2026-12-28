import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';

class SelectableIcon extends StatelessWidget {
  const SelectableIcon({
    super.key,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeSize = AppDim.m;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: Stack(
          children: [
            Container(
              width: AppDim.xxl,
              height: AppDim.xxl,
              decoration: BoxDecoration(
                color: selected ? c.primary : c.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDim.rM),
                border: Border.all(
                  color: selected ? c.primary : c.border,
                  width: selected
                      ? AppDim.emphasisBorderWidth
                      : AppDim.borderWidth,
                ),
              ),
              child: Icon(
                icon,
                color: selected ? c.onPrimary : c.textPrimary,
                size: AppDim.smallIconSize,
              ),
            ),
            if (selected)
              Positioned(
                top: AppDim.xxs,
                right: AppDim.xxs,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: c.onPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: AppDim.miniIconSize,
                    color: c.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
