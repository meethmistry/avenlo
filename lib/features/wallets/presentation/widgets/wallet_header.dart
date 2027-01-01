import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import '../../data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class WalletHeader extends StatelessWidget {
  const WalletHeader({
    super.key,
    required this.wallet,
    required this.balance,
    required this.isLiability,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool isLiability;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    final muted = white.withValues(alpha: AppPalette.alphaOnGradientMuted);
    final amountLabel = isLiability
        ? FinanceStrings.outstanding
        : WalletStrings.balanceLabel;
    final amount = formatWalletDetailAmount(wallet, balance.balance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final maxAmountWidth =
                constraints.maxWidth * AppDim.primaryAmountMaxWidthRatio;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge(
                  icon: walletIconFor(wallet),
                  color: white,
                  background: white.withValues(
                    alpha: AppPalette.alphaWalletHeaderTile,
                  ),
                  size: AppDim.extraLargeBadgeSize,
                  iconSize: AppDim.compactIconSize,
                  borderRadius: AppDim.rM,
                ),
                AppGap.hS,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wallet.name,
                        key: const ValueKey('wallet-header-name'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.s.copyWith(
                          color: white,
                          fontWeight: AppTextStyle.weightBold,
                          height: AppTextStyle.lineHeightSnug,
                        ),
                      ),
                      AppGap.vXXS,
                      Text(
                        FinanceStrings.walletMeta(
                          wallet.type.label,
                          wallet.currencyCode,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.xxs.copyWith(
                          color: muted,
                          height: AppTextStyle.lineHeightCompact,
                        ),
                      ),
                    ],
                  ),
                ),
                AppGap.hS,
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxAmountWidth),
                  child: Column(
                    key: const ValueKey('wallet-header-amount'),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        amountLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTextStyle.xxs.copyWith(
                          color: muted,
                          fontWeight: AppTextStyle.weightSemiBold,
                          height: AppTextStyle.lineHeightCompact,
                        ),
                      ),
                      AppGap.vXXS,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          amount,
                          maxLines: 1,
                          style: AppTextStyle.numericAmount.copyWith(
                            color: white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        AppGap.vS,
        Wrap(
          spacing: AppDim.s,
          runSpacing: AppDim.xs,
          children: [
            WalletHeaderPill(
              icon: Icons.circle,
              iconSize: AppDim.xs15,
              label: wallet.isActive
                  ? FinanceStrings.active
                  : FinanceStrings.inactive,
            ),
            WalletHeaderPill(
              icon: wallet.includeInTotal
                  ? Icons.check_rounded
                  : Icons.block_rounded,
              iconSize: AppDim.miniIconSize,
              label: wallet.includeInTotal
                  ? WalletStrings.includedInTotalPill
                  : WalletStrings.excludedFromTotalPill,
            ),
            if (isLiability && balance.creditBalance > 0)
              WalletHeaderPill(
                key: const ValueKey('wallet-header-overpayment'),
                icon: Icons.savings_outlined,
                iconSize: AppDim.miniIconSize,
                label: FinanceStrings.overpaymentAmount(
                  formatWalletDetailAmount(wallet, balance.creditBalance),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class WalletHeaderPill extends StatelessWidget {
  const WalletHeaderPill({
    super.key,
    required this.icon,
    required this.iconSize,
    required this.label,
  });

  final IconData icon;
  final double iconSize;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),
      decoration: BoxDecoration(
        color: white.withValues(alpha: AppPalette.alphaWalletHeaderPill),
        borderRadius: BorderRadius.circular(AppDim.rFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: white),
          AppGap.hXS,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.captionLabel.copyWith(
                color: white,
                height: AppTextStyle.lineHeightTight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
