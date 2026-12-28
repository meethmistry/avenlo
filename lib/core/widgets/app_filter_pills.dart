import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_motion.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// One selectable option inside an [AppFilterChipGroup].
class AppFilterOption<T> {
  const AppFilterOption({
    required this.value,
    required this.label,
    this.icon,
    this.pillKey,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Key? pillKey;
}

/// Titled, wrapping group of pill chips that follow the app's brand palette:
/// unselected chips sit on a soft surface variant, while the active chip is
/// solid primary with inverted content.
class AppFilterChipGroup<T> extends StatelessWidget {
  const AppFilterChipGroup({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<AppFilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyle.filterGroupLabel.copyWith(color: c.textSecondary),
        ),
        AppGap.vS,
        Wrap(
          spacing: AppDim.s,
          runSpacing: AppDim.s,
          children: [
            for (final option in options)
              _AppFilterChip(
                key: option.pillKey,
                label: option.label,
                icon: option.icon,
                selected: option.value == selected,
                onTap: () => onSelected(option.value),
              ),
          ],
        ),
      ],
    );
  }
}

class _AppFilterChip extends StatelessWidget {
  const _AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPrimary : c.textPrimary;
    final iconColor = selected ? c.iconOnPrimary : c.iconSecondary;

    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standardCurve,
      height: AppDim.chipHeight,
      decoration: BoxDecoration(
        color: selected ? c.primary : c.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDim.rM),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDim.chipHorizontalPadding,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppDim.smallIconSize, color: iconColor),
                  AppGap.hXS,
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: fg,
                      fontWeight: selected
                          ? AppTextStyle.weightBold
                          : AppTextStyle.weightMedium,
                    ),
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
