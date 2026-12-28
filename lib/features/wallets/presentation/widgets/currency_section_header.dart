import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';

class CurrencySectionHeader extends StatelessWidget {
  const CurrencySectionHeader({
    super.key,
    required this.currencyCode,
    this.hint,
    this.isWarning = false,
  });

  final String currencyCode;
  final String? hint;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: AppInsets.sectionHeader,
      child: Row(
        children: [
          AppSectionLabel(currencyCode),
          if (hint != null) ...[
            AppGap.hS,
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isWarning) ...[
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: AppDim.miniIconSize,
                      color: c.warning,
                    ),
                    AppGap.hXXS,
                  ],
                  Flexible(
                    child: Text(
                      hint!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: context.text.labelSmall?.copyWith(
                        color: isWarning ? c.warning : c.textSecondary,
                        fontWeight: AppTextStyle.weightSemiBold,
                        height: AppTextStyle.lineHeightCompact,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
