import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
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
  static double get badgeSize => AppDim.extraLargeBadgeSize;
  static double get contentGap => AppDim.listRowContentGap;
  static double get horizontalPadding => AppDim.m;
  static double get verticalPadding => AppDim.listRowVerticalPadding;

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxTrailingWidth =
                  constraints.maxWidth * AppDim.trailingMaxWidthRatio;
              return Row(
                children: [
                  AppIconBadge(
                    icon: icon,
                    size: AppDim.extraLargeBadgeSize,
                    iconSize: AppDim.smallIconSize,
                    color: c.iconBrand,
                    background: c.primaryContainer,
                  ),
                  SizedBox(width: contentGap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          softWrap: true,
                          style: AppTextStyle.bodyStrong.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        if (subtitle != null) ...[
                          AppGap.vXXS,
                          Text(
                            subtitle!,
                            softWrap: true,
                            style: AppTextStyle.xs.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    AppGap.hS,
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxTrailingWidth),
                      child: trailing!,
                    ),
                  ],
                  if (onTap != null) ...[
                    AppGap.hXS,
                    Icon(
                      Icons.chevron_right_rounded,
                      color: c.iconSecondary,
                      size: AppDim.compactIconSize,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
