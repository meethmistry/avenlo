import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_label_value_row.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Credit card payment summary shown for liability destination wallets.
class TransferCreditCardSummary extends StatelessWidget {
  const TransferCreditCardSummary({
    super.key,
    required this.wallet,
    required this.balance,
  });

  final Wallet wallet;
  final WalletBalance? balance;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: AppInsets.allM,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: AppDim.smallIconSize,
                color: c.warning,
              ),
              AppGap.hS,
              Expanded(
                child: Text(
                  wallet.name,
                  style: context.text.bodyMedium?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
              ),
            ],
          ),
          AppGap.vS,
          AppLabelValueRow(
            compact: true,
            padding: AppInsets.vXXS,
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: FinanceStrings.outstanding,
            value: formatWalletAmount(wallet, balance?.balance ?? 0),
            valueColor: c.warning,
          ),
          AppLabelValueRow(
            compact: true,
            padding: AppInsets.vXXS,
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: FinanceStrings.availableCredit,
            value: formatWalletAmount(wallet, balance?.availableCredit ?? 0),
          ),
          AppLabelValueRow(
            compact: true,
            padding: AppInsets.vXXS,
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: FinanceStrings.creditLimit,
            value: formatWalletAmount(wallet, balance?.creditLimit ?? 0),
          ),
          if ((balance?.creditBalance ?? 0) > 0)
            AppLabelValueRow(
              compact: true,
              padding: AppInsets.vXXS,
              spacing: 0,
              labelStyle: context.text.bodySmall,
              valueStyle: AppTextStyle.bodyStrong,
              label: FinanceStrings.overpayment,
              value: formatWalletAmount(wallet, balance!.creditBalance),
              valueColor: c.success,
            ),
        ],
      ),
    );
  }
}
