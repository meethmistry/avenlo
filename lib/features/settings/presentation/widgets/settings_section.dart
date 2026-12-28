import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';

/// Tinted section badge + uppercase label + content.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.child,
    this.icon,
  });

  final String title;
  final Widget child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: AppDim.xs),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: AppDim.smallBadgeSize,
                  height: AppDim.smallBadgeSize,
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(AppDim.rS),
                  ),
                  child: Icon(
                    icon,
                    size: AppDim.smallIconSize,
                    color: c.iconBrand,
                  ),
                ),
                AppGap.hS,
              ],
              Expanded(child: AppSectionLabel(title)),
            ],
          ),
        ),
        AppGap.vS,
        child,
      ],
    );
  }
}
