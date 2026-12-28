import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Transaction form wallet selector with locked-state helper text.
class TransactionWalletSelectorField extends StatelessWidget {
  const TransactionWalletSelectorField({
    super.key,
    required this.wallet,
    required this.balance,
    required this.error,
    required this.locked,
    required this.onTap,
  });

  final Wallet? wallet;
  final WalletBalance? balance;
  final String? error;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wallet = this.wallet;
    return AppSelectField(
      key: const ValueKey('transaction-wallet-selector'),
      label: FinanceStrings.myWallet,
      errorText: error,
      helperText: locked ? FinanceStrings.walletLockedFromDetails : null,
      helperStyle: locked
          ? AppTextStyle.xxs.copyWith(color: c.textSecondary)
          : null,
      fillColor: locked ? c.mutedFieldBackground : null,
      enabled: !locked,
      onTap: locked ? null : onTap,
      trailing: Icon(
        locked ? Icons.lock_outline_rounded : Icons.expand_more_rounded,
        color: c.textSecondary,
        size: AppDim.smallIconSize,
      ),
      child: wallet == null
          ? Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: c.textDisabled,
                  size: AppDim.smallIconSize,
                ),
                AppGap.hS,
                Expanded(
                  child: Text(
                    FinanceStrings.selectWallet,
                    style: context.text.bodyMedium?.copyWith(
                      color: c.textDisabled,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                WalletIconBadge(wallet: wallet, size: AppDim.largeIconSize),
                AppGap.hS,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wallet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.bodyStrong.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        FinanceStrings.walletSelectorSubtitle(
                          type: wallet.type.label,
                          amount: formatWalletAmount(
                            wallet,
                            balance?.balance ?? 0,
                          ),
                          outstanding: wallet.type.isLiability,
                        ),
                        style: context.text.bodySmall?.copyWith(
                          color: c.textSecondary,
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
