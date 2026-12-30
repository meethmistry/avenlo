import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';

import '../../data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

enum WalletTileAction { edit, toggleIncluded, toggleActive, delete }

/// Overflow menu with the actions available for a [Wallet].
///
/// Reused by the wallet list cards and the wallet details app bar. Callers
/// choose which [actions] to expose so each screen only shows what it supports.
class WalletActionsMenu extends StatelessWidget {
  const WalletActionsMenu({
    super.key,
    required this.wallet,
    required this.actions,
    required this.onSelected,
    this.dense = false,
  });

  /// Actions shown on a wallet list card.
  static const listTileActions = <WalletTileAction>[
    WalletTileAction.edit,
    WalletTileAction.toggleActive,
    WalletTileAction.delete,
  ];

  /// Actions shown on the wallet details app bar (edit sits beside the menu).
  static const detailsActions = <WalletTileAction>[
    WalletTileAction.toggleIncluded,
    WalletTileAction.toggleActive,
    WalletTileAction.delete,
  ];

  final Wallet wallet;
  final List<WalletTileAction> actions;
  final ValueChanged<WalletTileAction> onSelected;

  /// Compact trigger used inside wallet list cards.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppTooltip(
      message: WalletStrings.walletActions,
      child: PopupMenuButton<WalletTileAction>(
        // PopupMenuButton's own Material tooltip is disabled so the shared
        // AppTooltip controls the styling and placement.
        tooltip: '',
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_vert_rounded,
          size: dense ? AppDim.smallIconSize : AppDim.mediumIconSize,
          color: c.iconPrimary,
        ),
        style: dense
            ? IconButton.styleFrom(
                minimumSize: Size.square(AppDim.mediumIconButtonSize),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              )
            : null,
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem<WalletTileAction>(
              key: ValueKey('wallet-action-${action.name}'),
              value: action,
              child: Text(_labelFor(action)),
            ),
        ],
      ),
    );
  }

  String _labelFor(WalletTileAction action) => switch (action) {
    WalletTileAction.edit => AppStrings.edit,
    WalletTileAction.toggleIncluded =>
      wallet.includeInTotal ? WalletStrings.exclude : WalletStrings.include,
    WalletTileAction.toggleActive =>
      wallet.isActive ? WalletStrings.deactivate : WalletStrings.activate,
    WalletTileAction.delete => AppStrings.delete,
  };
}
