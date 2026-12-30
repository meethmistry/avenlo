import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';
import 'app_text_field.dart';
import 'app_tooltip.dart';

/// Search field with an inline filter suffix, optionally paired with a
/// trailing action button (e.g. add wallet / add category).
class AppSearchFilterBar extends StatelessWidget {
  const AppSearchFilterBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onFilterPressed,
    required this.filterTooltip,
    this.filterButtonKey,
    this.filterBadgeCount = 0,
    this.filterIcon = Icons.filter_list_rounded,
    this.action,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterPressed;
  final String filterTooltip;
  final Key? filterButtonKey;
  final int filterBadgeCount;
  final IconData filterIcon;

  /// Optional trailing widget rendered beside the search field.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final hasQuery = controller.text.isNotEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: AppTextField(
            controller: controller,
            hintText: hintText,
            prefixIcon: Icons.search_rounded,
            border: AppTextField.borderless,
            focusedBorder: AppTextField.focusBorder(context),
            suffix: Padding(
              padding: EdgeInsets.only(right: AppDim.s),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasQuery) ...[
                    _SearchSuffixAction(
                      key: const ValueKey('search-clear-button'),
                      icon: Icons.close_rounded,
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    ),
                    AppGap.hXXS,
                  ],
                  _SearchSuffixAction(
                    key: filterButtonKey,
                    icon: filterIcon,
                    tooltip: filterTooltip,
                    badgeCount: filterBadgeCount,
                    onPressed: onFilterPressed,
                  ),
                ],
              ),
            ),
            suffixIconConstraints: BoxConstraints(
              minHeight: AppDim.inputHeight,
            ),
            onChanged: onChanged,
          ),
        ),
        if (action != null) ...[
          AppGap.hS,
          MediaQuery.withClampedTextScaling(
            minScaleFactor: AppDim.textScaleMin,
            maxScaleFactor: AppDim.textScaleCompactMax,
            child: action!,
          ),
        ],
      ],
    );
  }
}

class _SearchSuffixAction extends StatelessWidget {
  const _SearchSuffixAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final button = SizedBox(
      width: AppDim.smallIconButtonSize,
      height: AppDim.smallIconButtonSize,
      child: Material(
        color: c.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: AppDim.compactIconSize, color: c.iconPrimary),
              if (badgeCount > 0)
                Positioned(
                  top: AppDim.xxs,
                  right: AppDim.xxs,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: AppDim.m,
                      minHeight: AppDim.m,
                    ),
                    padding: AppInsets.hXXS,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primary,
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
