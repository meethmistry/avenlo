import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';

/// Info card shown when selecting a wallet cleared the other transfer wallet.
class TransferCurrencyNotice extends StatelessWidget {
  const TransferCurrencyNotice({
    super.key,
    required this.message,
    required this.chooseLabel,
    required this.canUndo,
    required this.onChoose,
    required this.onUndo,
  });

  final String message;
  final String chooseLabel;
  final bool canUndo;
  final VoidCallback onChoose;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      key: const ValueKey('transfer-currency-notice'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppDim.spacing10,
        vertical: AppDim.s,
      ),
      decoration: BoxDecoration(
        color: c.infoBg,
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: AppDim.smallIconSize,
            color: c.info,
          ),
          AppGap.hS,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: context.text.bodySmall?.copyWith(
                    color: c.textPrimary,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightFormError,
                  ),
                ),
                AppGap.vXS,
                Wrap(
                  spacing: AppDim.xs,
                  runSpacing: 0,
                  children: [
                    AppButton.text(
                      key: const ValueKey('transfer-currency-choose-button'),
                      label: chooseLabel,
                      icon: Icons.swap_horiz_rounded,
                      size: AppButtonSize.small,
                      height: AppDim.smallButtonHeight,
                      foregroundColor: c.info,
                      onPressed: onChoose,
                    ),
                    if (canUndo)
                      AppButton.text(
                        key: const ValueKey('transfer-currency-undo-button'),
                        label: AppStrings.undo,
                        icon: Icons.undo_rounded,
                        size: AppButtonSize.small,
                        height: AppDim.smallButtonHeight,
                        foregroundColor: c.textSecondary,
                        onPressed: onUndo,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
