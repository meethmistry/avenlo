import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// Shared customizable row layout for list-card tiles.
///
/// Category, subcategory, wallet and transaction tiles all follow the same
/// pattern: a leading icon/avatar, title, optional subtitle, optional trailing
/// widget (such as an overflow menu or amount) and an optional footer below the
/// row (such as credit-card utilization). Callers own the card surface and pass
/// only the content that differs per tile.
class AppListTileContent extends StatelessWidget {
  const AppListTileContent({
    super.key,
    required this.leading,
    required this.title,
    this.titleStyle,
    this.titleMaxLines = 1,
    this.subtitle,
    this.trailing,
    this.footer,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.leadingGap,
    this.trailingGap,
    this.footerGap,
  });

  final Widget leading;
  final String title;
  final TextStyle? titleStyle;
  final int titleMaxLines;
  final Widget? subtitle;
  final Widget? trailing;
  final Widget? footer;
  final CrossAxisAlignment crossAxisAlignment;
  final double? leadingGap;
  final double? trailingGap;
  final double? footerGap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final resolvedTitleStyle =
        titleStyle ??
        AppTextStyle.s.copyWith(
          fontWeight: AppTextStyle.weightMedium,
          height: AppTextStyle.lineHeightSnug,
          color: c.textPrimary,
        );
    final header = Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        leading,
        SizedBox(width: leadingGap ?? AppDim.s),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: titleMaxLines,
                overflow: TextOverflow.ellipsis,
                style: resolvedTitleStyle,
              ),
              if (subtitle != null) ...[AppGap.vXXS, subtitle!],
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: trailingGap ?? AppDim.xs),
          trailing!,
        ],
      ],
    );

    if (footer == null) return header;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        SizedBox(height: footerGap ?? AppDim.m),
        footer!,
      ],
    );
  }
}
