import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import '../../data/models/wallet_model.dart';
import 'wallet_balance_details.dart';
import 'wallet_description.dart';
import 'wallet_header.dart';
import 'wallet_quick_actions.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

class WalletInfoCard extends StatefulWidget {
  const WalletInfoCard({
    super.key,
    required this.wallet,
    required this.balance,
    required this.canPayBill,
    required this.canTransferIn,
    required this.canTransferOut,
    required this.transferHint,
    required this.onActivate,
    required this.onAction,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool canPayBill;
  final bool canTransferIn;
  final bool canTransferOut;
  final String? transferHint;
  final VoidCallback onActivate;
  final ValueChanged<WalletQuickAction> onAction;

  @override
  State<WalletInfoCard> createState() => WalletInfoCardState();
}

class WalletInfoCardState extends State<WalletInfoCard> {
  bool _descriptionExpanded = false;

  @override
  void didUpdateWidget(covariant WalletInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wallet.id != widget.wallet.id ||
        oldWidget.wallet.description != widget.wallet.description) {
      _descriptionExpanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wallet = widget.wallet;
    final balance = widget.balance;
    final isLiability = wallet.type.isLiability;
    final description = wallet.description?.trim() ?? '';
    final hasDescription = description.isNotEmpty;
    final gradient = walletGradientFor(
      wallet,
      isDark: c.isDark,
      inactive: !wallet.isActive,
    );

    return WalletCard(
      key: const ValueKey('wallet-details-card'),
      borderless: true,
      color: c.walletCard,
      boxShadow: c.walletCardShadow,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('wallet-details-header'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [gradient.start, gradient.end],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  top: -AppDim.walletHeaderCircleSize / 2,
                  right: -AppDim.walletHeaderCircleSize / 2,
                  child: IgnorePointer(
                    child: Container(
                      key: const ValueKey('wallet-header-decor-circle'),
                      width: AppDim.walletHeaderCircleSize,
                      height: AppDim.walletHeaderCircleSize,
                      decoration: BoxDecoration(
                        color: c.gradientActionForeground.withValues(
                          alpha: AppPalette.alphaWalletHeaderCircle,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: AppInsets.allM,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WalletHeader(
                        wallet: wallet,
                        balance: balance,
                        isLiability: isLiability,
                      ),
                      SizedBox(height: AppDim.walletActionsTopGap),
                      WalletQuickActions(
                        wallet: wallet,
                        walletColor: gradient.start,
                        balance: balance.balance,
                        canPayBill: widget.canPayBill,
                        canTransferIn: widget.canTransferIn,
                        canTransferOut: widget.canTransferOut,
                        transferHint: widget.transferHint,
                        onActivate: widget.onActivate,
                        onAction: widget.onAction,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppInsets.allM,
            child: isLiability
                ? CreditDetails(
                    wallet: wallet,
                    balance: balance,
                    inactive: !wallet.isActive,
                  )
                : CashDetails(wallet: wallet),
          ),
          if (hasDescription)
            Padding(
              padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),
              child: Container(
                key: const ValueKey('wallet-description-box'),
                width: double.infinity,
                padding: EdgeInsets.all(AppDim.walletDescriptionPadding),
                decoration: BoxDecoration(
                  color: c.walletDescriptionBackground,
                  borderRadius: BorderRadius.circular(AppDim.rM),
                ),
                child: WalletDescription(
                  description: description,
                  expanded: _descriptionExpanded,
                  onToggle: () => setState(
                    () => _descriptionExpanded = !_descriptionExpanded,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
