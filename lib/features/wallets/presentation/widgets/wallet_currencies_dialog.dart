import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_summary.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import 'wallet_currency_selector.dart';

/// Opens the wallet currencies dialog for currencies held in wallets.
///
/// Tapping a currency updates the app-wide display currency immediately and
/// closes the dialog; there are no apply/cancel buttons.
Future<void> showWalletCurrenciesDialog(
  BuildContext context, {
  required WalletSummary summary,
  required List<Wallet> wallets,
  Map<String, WalletBalance> balances = const <String, WalletBalance>{},
}) {
  return showAppDialog<void>(
    context: context,
    builder: (_) => WalletCurrenciesDialog(
      summary: summary,
      wallets: wallets,
      balances: balances,
    ),
  );
}

/// Compact dialog listing only currencies available in wallets.
///
/// Each row pairs a wallet-colored currency badge with the currency name and
/// code, a right-aligned balance and, on the selected row, a primary dot. The
/// selected tile uses the app's primary container tint. Tapping any row changes
/// the default currency directly.
class WalletCurrenciesDialog extends StatelessWidget {
  const WalletCurrenciesDialog({
    super.key,
    required this.summary,
    required this.wallets,
    this.balances = const <String, WalletBalance>{},
  });

  final WalletSummary summary;
  final List<Wallet> wallets;
  final Map<String, WalletBalance> balances;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = context.watch<CurrencyCubit>().state;
    final availableCodes = walletAvailableCurrencyCodes(
      summary: summary,
      wallets: wallets,
    );
    final visuals =
        walletCurrencyVisuals(
              summary: summary,
              wallets: wallets,
              balances: balances,
              currency: selected ?? Currency.usd,
              isDark: c.isDark,
              fallback: c.primary,
            )
            .where((visual) => availableCodes.contains(visual.code))
            .toList(growable: false);

    return AppDialog(
      key: const ValueKey('wallet-currencies-dialog'),
      title: WalletStrings.yourCurrencies,
      subtitle: WalletStrings.tapToSetDefaultCurrency,
      showCloseButton: true,
      contentPadding: EdgeInsets.fromLTRB(
        AppDim.spacing12,
        AppDim.s,
        AppDim.spacing12,
        AppDim.m,
      ),
      content: visuals.isEmpty
          ? Padding(
              padding: AppInsets.allM,
              child: Center(
                child: AppStateView(
                  type: AppStateViewType.empty,
                  description: WalletStrings.noCurrenciesWithBalance,
                  descriptionStyle: context.text.bodySmall,
                ),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final visual in visuals)
                    _WalletCurrencyTile(
                      visual: visual,
                      currencyName: Currency.fromCode(visual.code).name,
                      amount: summary.currencyBalanceFor(visual.code),
                      selected: selected?.code == visual.code,
                      onTap: () => _selectCurrency(context, visual.code),
                    ),
                ],
              ),
            ),
    );
  }

  void _selectCurrency(BuildContext context, String code) {
    HapticFeedback.selectionClick();
    context.read<CurrencyCubit>().setCurrency(Currency.fromCode(code));
    Navigator.of(context).pop();
  }
}

class _WalletCurrencyTile extends StatelessWidget {
  const _WalletCurrencyTile({
    required this.visual,
    required this.currencyName,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final WalletCurrencyVisual visual;
  final String currencyName;
  final int amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = Currency.fromCode(visual.code);
    final badgeForeground =
        visual.color.computeLuminance() > AppDim.currencyCoinLightLuminance
        ? AppColors.black
        : AppColors.white;

    return Padding(
      padding: EdgeInsets.only(bottom: AppDim.xs),
      child: Material(
        key: ValueKey('wallet-currency-option-${visual.code}'),
        color: selected ? c.primaryContainer : c.transparent,
        borderRadius: BorderRadius.circular(AppDim.rL),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDim.rL),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(AppDim.spacing12),
            child: Row(
              children: [
                Container(
                  width: AppDim.currencyOptionBadgeSize,
                  height: AppDim.currencyOptionBadgeSize,
                  padding: EdgeInsets.all(
                    AppDim.currencyOptionBadgeSize * AppDim.badgePaddingRatio,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: visual.color,
                    borderRadius: BorderRadius.circular(AppDim.rM),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      visual.symbol,
                      maxLines: 1,
                      style: AppTextStyle.headerStrong.copyWith(
                        color: badgeForeground,
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: AppDim.spacing12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currencyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.bodyStrong.copyWith(
                          color: c.textPrimary,
                          fontWeight: AppTextStyle.weightBold,
                        ),
                      ),
                      SizedBox(height: AppDim.xxs),
                      Text(
                        visual.code,
                        maxLines: 1,
                        style: AppTextStyle.bodyCompact.copyWith(
                          color: c.textSecondary,
                          fontWeight: AppTextStyle.weightMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: AppDim.s),
                Flexible(
                  fit: FlexFit.tight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatMinorUnits(amount, currency),
                      maxLines: 1,
                      style: AppTextStyle.amountMedium.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                ),
                if (selected) ...[
                  SizedBox(width: AppDim.s),
                  SizedBox(
                    width: AppDim.spacing10,
                    height: AppDim.spacing10,
                    child: Container(
                      key: const ValueKey('wallet-currency-selected-mark'),
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
