import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';

/// Compact settings row: icon badge + title/subtitle + optional trailing value
/// and chevron. Shared by every settings section so rows stay consistent.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  /// Shared metrics so groups can align dividers with the tile content.
  static double get badgeSize => AppSize.w(34);
  static double get contentGap => AppSize.w(12);
  static double get horizontalPadding => AppDim.m;
  static double get verticalPadding => AppSize.h(10);

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        child: Row(
          children: [
            AppIconBadge(
              icon: icon,
              size: badgeSize,
              iconSize: AppDim.iconS,
            ),
            SizedBox(width: contentGap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: AppDim.s),
              trailing!,
            ],
            if (onTap != null) ...[
              SizedBox(width: AppDim.xs),
              Icon(
                Icons.chevron_right_rounded,
                color: c.textDisabled,
                size: AppDim.iconS,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
