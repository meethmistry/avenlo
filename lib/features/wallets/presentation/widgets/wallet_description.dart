import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

class WalletDescription extends StatelessWidget {
  const WalletDescription({
    super.key,
    required this.description,
    required this.expanded,
    required this.onToggle,
  });

  final String description;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppTextStyle.bodyCompact.copyWith(color: c.textSecondary);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: description, style: style),
          maxLines: 2,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final exceedsTwoLines = painter.didExceedMaxLines;
        painter.dispose();

        if (!exceedsTwoLines && !expanded) {
          return Text(description, style: style);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              description,
              maxLines: expanded ? null : 2,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: style,
            ),
            InkWell(
              key: const ValueKey('wallet-description-toggle'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(AppDim.rS),
              child: Text(
                expanded ? WalletStrings.showLess : WalletStrings.readMore,
                style: AppTextStyle.xs.copyWith(
                  color: c.primaryText,
                  fontWeight: AppTextStyle.weightSemiBold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
