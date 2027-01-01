import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_list_tile_content.dart';

import '../../data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/credit_utilization.dart';
import 'wallet_actions_menu.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

export 'wallet_actions_menu.dart' show WalletTileAction;

/// Wallet card used on the wallet list screen.
///
/// Credit cards show their available credit and utilization block below the
/// header; cash and bank wallets keep the balance on the right of the header.
class WalletListTile extends StatelessWidget {
  const WalletListTile({
    super.key,
    required this.wallet,
    required this.balance,
    required this.onTap,
    this.onAction,
    this.showMenu = true,
  });

  final Wallet wallet;
  final WalletBalance? balance;
  final VoidCallback onTap;
  final ValueChanged<WalletTileAction>? onAction;
  final bool showMenu;

  bool get _isCredit => wallet.type.isLiability;
  bool get _isInactive => !wallet.isActive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final amount = balance?.balance ?? 0;
    final showActions = showMenu && onAction != null;

    return AppCard(
      onTap: onTap,
      padding: AppInsets.allM,
      color: c.walletCard,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      boxShadow: c.walletCardShadow,
      child: AppListTileContent(
        leading: _buildIcon(context),
        title: wallet.name,
        titleStyle: AppTextStyle.s.copyWith(
          fontWeight: AppTextStyle.weightMedium,
          height: AppTextStyle.lineHeightSnug,
          color: c.textPrimary,
        ),
        subtitle: _buildMetaLine(context),
        trailing: !_isCredit || showActions
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isCredit) _buildBalance(context, amount),
                  if (!_isCredit && showActions) AppGap.hXS,
                  if (showActions) _buildMenu(onAction!),
                ],
              )
            : null,
        trailingGap: AppDim.s,
        footer: _isCredit ? _buildCredit(context) : null,
        footerGap: AppDim.m,
      ),
    );
  }

  Widget _buildIcon(BuildContext context) {
    final c = context.colors;
    final color = _isInactive
        ? c.walletInactiveIcon
        : walletColorFor(wallet, isDark: c.isDark);
    final background = _isInactive
        ? c.walletInactiveTile
        : c.walletIconTint(color);

    return AppIconBadge(
      icon: walletIconFor(wallet),
      color: color,
      background: background,
      size: AppDim.cardIconSize,
      borderRadius: AppDim.rM,
    );
  }

  Widget _buildMetaLine(BuildContext context) {
    final c = context.colors;
    final metaStyle = AppTextStyle.xxs.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightCompact,
    );
    final activeColor = c.success;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            FinanceStrings.walletMeta(wallet.type.label, wallet.currencyCode),
            maxLines: 1,
            style: metaStyle,
          ),
          AppGap.hS,
          if (_isInactive)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppDim.xs15,
                vertical: AppDim.xxs,
              ),
              decoration: BoxDecoration(
                color: c.walletInactivePillBackground,
                borderRadius: BorderRadius.circular(AppDim.rFull),
              ),
              child: Text(
                FinanceStrings.inactive,
                maxLines: 1,
                style: AppTextStyle.xxs.copyWith(
                  color: c.walletInactivePillText,
                  fontWeight: AppTextStyle.weightSemiBold,
                  height: AppTextStyle.lineHeightTight,
                ),
              ),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppDim.xs15,
                  height: AppDim.xs15,
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                AppGap.hXS,
                Text(
                  FinanceStrings.active,
                  maxLines: 1,
                  style: AppTextStyle.xxs.copyWith(
                    color: activeColor,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildBalance(BuildContext context, int amount) {
    final c = context.colors;
    final amountColor = !_isInactive && amount < 0 ? c.error : c.textPrimary;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: AppDim.compactAmountMaxWidth),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          formatWalletAmount(wallet, amount),
          maxLines: 1,
          style: AppTextStyle.amountMedium.copyWith(color: amountColor),
        ),
      ),
    );
  }

  /// Credit card: available credit and used utilization bar, then outstanding
  /// and limit rows.
  Widget _buildCredit(BuildContext context) {
    final c = context.colors;
    final inactive = _isInactive;
    final outstanding = balance?.balance ?? 0;
    final available = balance?.availableCredit ?? 0;
    final limit = balance?.creditLimit ?? 0;
    final utilizationPercent = balance?.creditUtilizationPercent ?? 0;
    final overLimit = balance?.isCreditOverLimit ?? false;

    final labelColor = c.textSecondary;
    final amountColor = c.textPrimary;
    final statusColor = inactive
        ? c.walletInactiveIcon
        : overLimit
        ? c.creditDanger
        : creditUtilizationColor(context, utilizationPercent);
    final usedLabel = FinanceStrings.creditUsed(
      formatCreditUtilizationPercent(utilizationPercent),
    );
    final creditBalance = balance?.creditBalance ?? 0;
    final outstandingColor = inactive ? c.textPrimary : c.warning;
    final labelStyle = AppTextStyle.xxs.copyWith(
      color: labelColor,
      height: AppTextStyle.lineHeightCompact,
    );
    final footerAmountStyle = AppTextStyle.xxs.copyWith(
      fontWeight: AppTextStyle.weightBold,
      height: AppTextStyle.lineHeightCompact,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                FinanceStrings.availableCredit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
            ),
            AppGap.hS,
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    usedLabel,
                    maxLines: 1,
                    style: AppTextStyle.xxs.copyWith(
                      color: statusColor,
                      fontWeight: AppTextStyle.weightBold,
                      height: AppTextStyle.lineHeightCompact,
                    ),
                  ),
                  if (overLimit) ...[
                    AppGap.hXS,
                    Text(
                      FinanceStrings.overLimit,
                      maxLines: 1,
                      style: AppTextStyle.xxs.copyWith(
                        color: statusColor,
                        fontWeight: AppTextStyle.weightBold,
                        height: AppTextStyle.lineHeightCompact,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        AppGap.vXS,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatWalletAmount(wallet, available),
            maxLines: 1,
            style: AppTextStyle.numericAmount.copyWith(color: amountColor),
          ),
        ),
        AppGap.vS,
        CreditUtilizationIndicator(
          utilizationPercent: utilizationPercent,
          overLimit: overLimit,
          inactive: inactive,
          showLabel: false,
        ),
        AppGap.vS,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${FinanceStrings.outstanding} ',
                      style: labelStyle,
                    ),
                    TextSpan(
                      text: formatWalletAmount(wallet, outstanding),
                      style: footerAmountStyle.copyWith(
                        color: outstandingColor,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            AppGap.hS,
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${FinanceStrings.limit} ',
                      style: labelStyle,
                    ),
                    TextSpan(
                      text: formatWalletAmount(wallet, limit),
                      style: footerAmountStyle.copyWith(color: amountColor),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        if (creditBalance > 0) ...[
          AppGap.vXS,
          Text(
            FinanceStrings.overpaymentAmount(
              formatWalletAmount(wallet, creditBalance),
            ),
            key: const ValueKey('wallet-tile-overpayment'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.xxs.copyWith(
              color: inactive ? c.textSecondary : c.success,
              fontWeight: AppTextStyle.weightBold,
              height: AppTextStyle.lineHeightCompact,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMenu(ValueChanged<WalletTileAction> onAction) {
    return WalletActionsMenu(
      wallet: wallet,
      actions: WalletActionsMenu.listTileActions,
      onSelected: onAction,
      dense: true,
    );
  }
}
