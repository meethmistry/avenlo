import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import '../../data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

/// Quick actions shown on the wallet details gradient card.
enum WalletQuickAction { income, expense, transferIn, transferOut, payBill }

class WalletQuickActions extends StatelessWidget {
  const WalletQuickActions({
    super.key,
    required this.wallet,
    required this.walletColor,
    required this.canPayBill,
    required this.onActivate,
    required this.onAction,
  });

  final Wallet wallet;
  final Color walletColor;
  final bool canPayBill;
  final VoidCallback onActivate;
  final ValueChanged<WalletQuickAction> onAction;

  Key _actionKey(WalletQuickAction action) => switch (action) {
    WalletQuickAction.payBill => const ValueKey('pay-credit-card-button'),
    _ => ValueKey('wallet-quick-action-${action.name}'),
  };

  @override
  Widget build(BuildContext context) {
    if (!wallet.isActive) {
      return WalletActivateButton(onPressed: onActivate);
    }
    return wallet.isCreditCard
        ? _buildCreditCardActions(context)
        : _buildStandardActions(context);
  }

  Widget _buildStandardActions(BuildContext context) {
    final c = context.colors;
    final items = <({WalletQuickAction action, String label, IconData icon})>[
      (
        action: WalletQuickAction.income,
        label: AppStrings.income,
        icon: Icons.south_west_rounded,
      ),
      (
        action: WalletQuickAction.expense,
        label: AppStrings.expense,
        icon: Icons.north_east_rounded,
      ),
      (
        action: WalletQuickAction.transferIn,
        label: WalletStrings.transferIn,
        icon: Icons.download_rounded,
      ),
      (
        action: WalletQuickAction.transferOut,
        label: WalletStrings.transferOut,
        icon: Icons.upload_rounded,
      ),
    ];

    return Row(
      key: const ValueKey('wallet-quick-actions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton.iconOnly(
                  key: _actionKey(item.action),
                  icon: item.icon,
                  tooltip: item.label,
                  height: AppDim.walletActionCircleSize,
                  iconSize: AppDim.compactIconSize,
                  radius: AppDim.rFull,
                  backgroundColor: c.gradientActionBackground,
                  foregroundColor: walletColor,
                  disabledBackgroundColor: c.gradientActionMutedBackground,
                  disabledForegroundColor: c.gradientActionDisabledForeground,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onPressed: () => onAction(item.action),
                ),
                AppGap.vXS15,
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.xxs.copyWith(
                    fontSize: AppTextStyle.fontSizeMicro,
                    color: c.gradientActionForeground,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCreditCardActions(BuildContext context) {
    final c = context.colors;
    return Row(
      key: const ValueKey('wallet-quick-actions'),
      children: [
        Expanded(
          child: AppButton.filled(
            key: _actionKey(WalletQuickAction.expense),
            label: AppStrings.expense,
            icon: Icons.north_east_rounded,
            height: AppDim.walletActionButtonHeight,
            radius: AppDim.rM,
            backgroundColor: c.gradientActionMutedBackground,
            foregroundColor: c.gradientActionForeground,
            disabledBackgroundColor: c.gradientActionMutedBackground,
            disabledForegroundColor: c.gradientActionDisabledForeground,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: () => onAction(WalletQuickAction.expense),
          ),
        ),
        AppGap.hS,
        Expanded(
          child: AppButton.filled(
            key: _actionKey(WalletQuickAction.payBill),
            label: WalletStrings.payBill,
            icon: Icons.payments_outlined,
            height: AppDim.walletActionButtonHeight,
            radius: AppDim.rM,
            backgroundColor: c.gradientActionBackground,
            foregroundColor: walletColor,
            disabledBackgroundColor: c.gradientActionMutedBackground,
            disabledForegroundColor: c.gradientActionDisabledForeground,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: canPayBill
                ? () => onAction(WalletQuickAction.payBill)
                : null,
          ),
        ),
      ],
    );
  }
}

class WalletActivateButton extends StatelessWidget {
  const WalletActivateButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppButton.filled(
      key: const ValueKey('wallet-activate-button'),
      label: WalletStrings.activateWallet,
      icon: Icons.power_settings_new_rounded,
      height: AppDim.walletActionButtonHeight,
      radius: AppDim.rM,
      backgroundColor: c.gradientActionBackground,
      foregroundColor: c.walletActivateForeground,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: onPressed,
    );
  }
}
