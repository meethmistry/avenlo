import 'package:flutter/material.dart';

import '../constants/app_insets.dart';
import 'app_field_action_button.dart';
import 'app_text_field.dart';

/// Search field paired with the shared filter action button, used by the
/// filterable list screens.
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
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterPressed;
  final String filterTooltip;
  final Key? filterButtonKey;
  final int filterBadgeCount;
  final IconData filterIcon;

  @override
  Widget build(BuildContext context) {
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
            suffixIcon: controller.text.isEmpty ? null : Icons.close_rounded,
            onSuffixTap: () {
              controller.clear();
              onChanged('');
            },
            onChanged: onChanged,
          ),
        ),
        AppGap.hS,
        AppFieldActionButton(
          key: filterButtonKey,
          icon: filterIcon,
          tooltip: filterTooltip,
          badgeCount: filterBadgeCount,
          onPressed: onFilterPressed,
        ),
      ],
    );
  }
}
