import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';

/// Two-line clamped text with a Read more / Show less control when it truncates.
class ExpandableDetailText extends StatelessWidget {
  const ExpandableDetailText({
    super.key,
    required this.text,
    required this.expanded,
    required this.onToggle,
    this.toggleKey,
    this.style,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;
  final Key? toggleKey;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final resolvedStyle =
        style ??
        AppTextStyle.xs.copyWith(
          color: c.textPrimary,
          height: AppTextStyle.lineHeightBase,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: resolvedStyle),
          maxLines: 2,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final exceedsTwoLines = painter.didExceedMaxLines;
        painter.dispose();

        if (!exceedsTwoLines && !expanded) {
          return Text(text, style: resolvedStyle);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              maxLines: expanded ? null : 2,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: resolvedStyle,
            ),
            Semantics(
              button: true,
              child: InkWell(
                key: toggleKey,
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppDim.rS),
                child: Padding(
                  padding: EdgeInsets.only(top: AppDim.xs, bottom: AppDim.xxs),
                  child: Text(
                    expanded ? AppStrings.showLess : AppStrings.readMore,
                    style: AppTextStyle.xs.copyWith(
                      color: c.primaryText,
                      fontWeight: AppTextStyle.weightSemiBold,
                      height: AppTextStyle.lineHeightCompact,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
