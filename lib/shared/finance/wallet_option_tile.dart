import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class WalletOptionTile extends StatelessWidget {
  const WalletOptionTile({
    super.key,
    required this.wallet,
    required this.balance,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final Wallet wallet;
  final WalletBalance? balance;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleStyle = context.text.bodyLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
      height: AppTextStyle.lineHeightLabel,
    );
    final subtitleStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightLabel,
    );
    final contentHeight = walletBadgeSizeForSummary(titleStyle, subtitleStyle);

    return Opacity(
      opacity: enabled ? 1 : AppPalette.alphaDisabled,
      child: WalletCard(
        color: selected ? c.surface : c.surfaceVariant,
        border: Border.all(
          color: selected ? c.primaryText : c.border,
          width: selected ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
        ),
        boxShadow: selected && !c.isDark
            ? [
                BoxShadow(
                  color: c.primary.withValues(alpha: AppPalette.alphaTintDark),
                  blurRadius: AppDim.m,
                  offset: Offset(0, AppDim.xs),
                ),
              ]
            : const [],
        onTap: enabled ? onTap : null,
        child: Padding(
          // Vertical padding is 75% of the horizontal padding.
          padding: EdgeInsets.symmetric(
            horizontal: AppDim.m,
            vertical: AppDim.spacing12,
          ),
          child: Row(
            children: [
              WalletIconBadge(wallet: wallet, size: contentHeight),
              AppGap.hS,
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            wallet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                          ),
                        ),
                        if (!wallet.isActive) ...[
                          AppGap.hXS,
                          walletStatusChip(context, isActive: false),
                        ],
                      ],
                    ),
                    Text(
                      FinanceStrings.walletMeta(
                        wallet.type.label,
                        wallet.currencyCode,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
              AppGap.hS,
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (wallet.type.isLiability)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          FinanceStrings.outstanding,
                          style: AppTextStyle.captionLabel.copyWith(
                            color: c.warning,
                          ),
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatWalletAmount(wallet, balance?.balance ?? 0),
                        style: AppTextStyle.amountSmall,
                      ),
                    ),
                    if (wallet.type.isLiability)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          FinanceStrings.availableCreditAmount(
                            formatWalletAmount(
                              wallet,
                              balance?.availableCredit ?? 0,
                            ),
                          ),
                          style: AppTextStyle.xxs.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    if (wallet.type.isLiability &&
                        (balance?.creditBalance ?? 0) > 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          FinanceStrings.overpaymentAmount(
                            formatWalletAmount(
                              wallet,
                              balance!.creditBalance,
                            ),
                          ),
                          style: AppTextStyle.xxs.copyWith(
                            color: c.success,
                            fontWeight: AppTextStyle.weightSemiBold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (selected) ...[
                AppGap.hS,
                Icon(
                  Icons.check_circle_rounded,
                  color: c.primaryText,
                  size: AppDim.smallIconSize,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
