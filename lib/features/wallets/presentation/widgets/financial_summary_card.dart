import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_summary.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

class FinancialSummaryCard extends StatelessWidget {
  const FinancialSummaryCard({
    super.key,
    required this.wallet,
    required this.summary,
  });

  final Wallet wallet;
  final WalletFinancialSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final moneyIn = summary.totalIncome + summary.totalIncomingTransfers;
    final moneyOut = summary.totalExpenses + summary.totalOutgoingTransfers;
    final moneyInLabel = wallet.isCreditCard
        ? WalletStrings.creditCardMoneyIn
        : WalletStrings.moneyIn;
    final moneyOutLabel = wallet.isCreditCard
        ? WalletStrings.creditCardMoneyOut
        : WalletStrings.moneyOut;
    final hasActivity = moneyIn > 0 || moneyOut > 0;
    final incomeColor = c.success;
    final expenseColor = c.error;
    final transfersInColor = c.info;
    final transfersOutColor = c.summaryTransferOut;

    return WalletCard(
      key: const ValueKey('financial-summary-card'),
      borderless: true,
      color: c.walletCard,
      boxShadow: c.walletCardShadow,
      padding: AppInsets.allM,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SummaryTotal(
                  label: moneyInLabel,
                  amount: formatWalletDetailAmount(wallet, moneyIn),
                  color: incomeColor,
                  alignEnd: false,
                ),
              ),
              AppGap.hM,
              Expanded(
                child: SummaryTotal(
                  label: moneyOutLabel,
                  amount: formatWalletDetailAmount(wallet, moneyOut),
                  color: expenseColor,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          AppGap.vS,
          MoneySplitBar(
            moneyIn: moneyIn,
            moneyOut: moneyOut,
            incomeColor: incomeColor,
            expenseColor: expenseColor,
            trackColor: c.progressTrack,
          ),
          if (!hasActivity) ...[
            AppGap.vS,
            Text(
              WalletStrings.noActivityYet,
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyCompact.copyWith(color: c.textSecondary),
            ),
          ],
          AppGap.vM,
          if (!wallet.isCreditCard) ...[
            Row(
              children: [
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-income'),
                    icon: Icons.south_west_rounded,
                    label: WalletStrings.incomeTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncome,
                    ),
                    color: incomeColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-expenses'),
                    icon: Icons.north_east_rounded,
                    label: WalletStrings.expensesTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalExpenses,
                    ),
                    color: expenseColor,
                  ),
                ),
              ],
            ),
            AppGap.vS,
            Row(
              children: [
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-transfers-in'),
                    icon: Icons.download_rounded,
                    label: WalletStrings.transfersIn,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncomingTransfers,
                    ),
                    color: transfersInColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-transfers-out'),
                    icon: Icons.upload_rounded,
                    label: WalletStrings.transfersOut,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalOutgoingTransfers,
                    ),
                    color: transfersOutColor,
                  ),
                ),
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-expenses'),
                    icon: Icons.north_east_rounded,
                    label: WalletStrings.expensesTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalExpenses,
                    ),
                    color: expenseColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: SummaryTile(
                    key: const ValueKey('financial-tile-transfers-in'),
                    icon: Icons.download_rounded,
                    label: WalletStrings.transfersIn,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncomingTransfers,
                    ),
                    color: transfersInColor,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class SummaryTotal extends StatelessWidget {
  const SummaryTotal({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
    required this.alignEnd,
  });

  final String label;
  final String amount;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.bodyCompact.copyWith(
      color: color,
      fontWeight: AppTextStyle.weightBold,
    );
    return Row(
      mainAxisAlignment: alignEnd
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        AppGap.hXS,
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(amount, maxLines: 1, style: style),
          ),
        ),
      ],
    );
  }
}

class MoneySplitBar extends StatelessWidget {
  const MoneySplitBar({
    super.key,
    required this.moneyIn,
    required this.moneyOut,
    required this.incomeColor,
    required this.expenseColor,
    required this.trackColor,
  });

  final int moneyIn;
  final int moneyOut;
  final Color incomeColor;
  final Color expenseColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final hasActivity = moneyIn > 0 || moneyOut > 0;
    return SizedBox(
      height: AppDim.progressBarHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: hasActivity
            ? Row(
                children: [
                  if (moneyIn > 0)
                    Expanded(
                      flex: moneyIn,
                      child: Container(
                        key: const ValueKey('financial-money-in-bar'),
                        color: incomeColor,
                      ),
                    ),
                  if (moneyIn > 0 && moneyOut > 0)
                    SizedBox(
                      key: const ValueKey('financial-bar-gap'),
                      width: AppDim.summaryBarGap,
                    ),
                  if (moneyOut > 0)
                    Expanded(
                      flex: moneyOut,
                      child: Container(
                        key: const ValueKey('financial-money-out-bar'),
                        color: expenseColor,
                      ),
                    ),
                ],
              )
            : Container(
                key: const ValueKey('financial-empty-bar'),
                color: trackColor,
              ),
      ),
    );
  }
}

class SummaryTile extends StatelessWidget {
  const SummaryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.all(AppDim.summaryTilePadding),
      decoration: BoxDecoration(
        color: c.financialTileBackground(color),
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Row(
        children: [
          AppIconBadge(
            icon: icon,
            color: color,
            background: color.withValues(
              alpha: AppPalette.alphaFinancialTileIcon,
            ),
            size: AppDim.summaryTileIconSize,
            iconSize: AppDim.smallIconSize,
            circle: true,
          ),
          AppGap.hS,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.xxs.copyWith(
                    fontSize: AppTextStyle.fontSizeMicro,
                    color: c.textSecondary,
                    fontWeight: AppTextStyle.weightMedium,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
                AppGap.vXXS,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: AppTextStyle.amountSmall.copyWith(
                      fontSize: AppTextStyle.fontSizeMeta,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
