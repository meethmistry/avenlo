import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import '../../data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/credit_utilization.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class CreditDetails extends StatelessWidget {
  const CreditDetails({
    super.key,
    required this.wallet,
    required this.balance,
    required this.inactive,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool inactive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final percent = balance.creditUtilizationPercent;
    final isOverLimit = balance.isCreditOverLimit;
    final statusColor = inactive
        ? c.walletInactiveIcon
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationColor(context, percent);
    final barColor = inactive
        ? c.walletInactiveBar
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationBarColor(context, percent);
    final barValue = isOverLimit
        ? 1.0
        : (percent / creditUtilizationLimit).clamp(0.0, 1.0).toDouble();
    final usedLabel = FinanceStrings.creditUsed(
      formatCreditUtilizationPercent(percent),
    );
    final available = formatWalletDetailAmount(wallet, balance.availableCredit);
    final opening = formatWalletDetailAmount(wallet, wallet.openingBalance);
    final limit = formatWalletDetailAmount(wallet, balance.creditLimit);

    final labelStyle = AppTextStyle.xxs.copyWith(
      color: c.textSecondary,
      fontWeight: AppTextStyle.weightMedium,
      height: AppTextStyle.lineHeightCompact,
    );
    final valueStyle = AppTextStyle.amountSmall.copyWith(color: c.textPrimary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      WalletStrings.available,
                      maxLines: 1,
                      style: labelStyle,
                    ),
                    AppGap.hXS,
                    Text(available, maxLines: 1, style: valueStyle),
                  ],
                ),
              ),
            ),
            AppGap.hS,
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      usedLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppTextStyle.xs.copyWith(
                        color: statusColor,
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ),
                  if (isOverLimit) ...[
                    AppGap.hXS,
                    Text(
                      FinanceStrings.overLimit,
                      maxLines: 1,
                      style: AppTextStyle.xs.copyWith(
                        color: statusColor,
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        AppGap.vS,
        SizedBox(
          height: AppDim.walletDetailBarHeight,
          child: LinearProgressIndicator(
            value: barValue,
            minHeight: AppDim.walletDetailBarHeight,
            borderRadius: BorderRadius.circular(AppDim.rFull),
            backgroundColor: inactive ? c.walletInactiveTile : c.progressTrack,
            color: barColor,
          ),
        ),
        AppGap.vM,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: WalletInlineStat(
                key: const ValueKey('wallet-opening-balance-stat'),
                label: WalletStrings.openingBalance,
                value: opening,
                labelStyle: labelStyle,
                valueStyle: valueStyle,
              ),
            ),
            AppGap.hS,
            Flexible(
              child: WalletInlineStat(
                key: const ValueKey('wallet-limit-stat'),
                label: FinanceStrings.limit,
                value: limit,
                labelStyle: labelStyle,
                valueStyle: valueStyle,
                alignEnd: true,
              ),
            ),
          ],
        ),
        if (balance.creditBalance > 0) ...[
          AppGap.vS,
          WalletInlineStat(
            key: const ValueKey('wallet-overpayment-stat'),
            label: FinanceStrings.overpayment,
            value: formatWalletDetailAmount(wallet, balance.creditBalance),
            labelStyle: labelStyle,
            valueStyle: valueStyle.copyWith(color: c.success),
            alignEnd: false,
          ),
        ],
      ],
    );
  }
}

class WalletInlineStat extends StatelessWidget {
  const WalletInlineStat({
    super.key,
    required this.label,
    required this.value,
    required this.labelStyle,
    required this.valueStyle,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(label, maxLines: 1, style: labelStyle),
          AppGap.hXS,
          Text(value, maxLines: 1, style: valueStyle),
        ],
      ),
    );
  }
}

class CashDetails extends StatelessWidget {
  const CashDetails({super.key, required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final opening = formatWalletDetailAmount(wallet, wallet.openingBalance);
    return WalletInlineStat(
      key: const ValueKey('wallet-opening-balance-stat'),
      label: WalletStrings.openingBalance,
      value: opening,
      labelStyle: AppTextStyle.xxs.copyWith(
        color: c.textSecondary,
        fontWeight: AppTextStyle.weightMedium,
        height: AppTextStyle.lineHeightCompact,
      ),
      valueStyle: AppTextStyle.amountSmall.copyWith(color: c.textPrimary),
    );
  }
}
