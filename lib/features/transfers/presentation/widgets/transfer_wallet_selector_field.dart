import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';

/// Transfer form wallet selector with locked and read-only display states.
class TransferWalletSelectorField extends StatelessWidget {
  const TransferWalletSelectorField({
    super.key,
    required this.label,
    required this.hint,
    required this.wallet,
    required this.balance,
    required this.error,
    required this.onTap,
    this.selectorKey,
    this.locked = false,
    this.lockedHelperText,
  });

  final String label;
  final String hint;
  final Wallet? wallet;
  final WalletBalance? balance;
  final String? error;
  final VoidCallback onTap;
  final Key? selectorKey;
  final bool locked;
  final String? lockedHelperText;

  @override
  Widget build(BuildContext context) {
    final wallet = this.wallet;
    final c = context.colors;
    final titleStyle = AppTextStyle.bodyStrong.copyWith(color: c.textPrimary);
    final subtitleStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
    );
    final iconSize = wallet == null
        ? null
        : walletBadgeSizeForSummary(titleStyle, subtitleStyle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSelectField(
          key: selectorKey,
          label: label,
          helperText: locked ? lockedHelperText : null,
          helperStyle: locked
              ? AppTextStyle.xxs.copyWith(color: c.textSecondary)
              : null,
          fillColor: locked ? c.mutedFieldBackground : null,
          errorText: error,
          enabled: !locked,
          onTap: locked ? null : onTap,
          contentPadding: wallet == null ? null : AppInsets.allM,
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
                        hint,
                        style: context.text.bodyMedium?.copyWith(
                          color: c.textDisabled,
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    WalletIconBadge(wallet: wallet, size: iconSize),
                    AppGap.hS,
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wallet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                          ),
                          Text(
                            AppStrings.walletSelectorSubtitle(
                              type: wallet.type.label,
                              amount: formatWalletAmount(
                                wallet,
                                balance?.balance ?? 0,
                              ),
                              outstanding: wallet.type.isLiability,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtitleStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
