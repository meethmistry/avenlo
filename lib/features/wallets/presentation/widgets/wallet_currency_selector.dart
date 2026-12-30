import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_summary.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

/// Currency symbol and wallet color used by the summary footer coins.
@immutable
class WalletCurrencyVisual {
  const WalletCurrencyVisual({
    required this.code,
    required this.symbol,
    required this.color,
  });

  final String code;
  final String symbol;
  final Color color;
}

/// Resolves a currency's display color from the wallet holding the largest
/// balance in that currency.
///
/// Equal balances prefer an active wallet, then a wallet with an explicitly
/// saved color, then the first wallet in the list.
Color walletCurrencyColor({
  required String currencyCode,
  required Iterable<Wallet> wallets,
  Map<String, WalletBalance> balances = const <String, WalletBalance>{},
  required bool isDark,
  required Color fallback,
}) {
  Wallet? best;
  var bestAmount = 0;
  for (final wallet in wallets) {
    if (wallet.currencyCode != currencyCode) continue;
    final amount = balances[wallet.id]?.balance ?? wallet.openingBalance;
    if (best == null || _outranks(wallet, amount, best, bestAmount)) {
      best = wallet;
      bestAmount = amount;
    }
  }
  if (best == null) return fallback;
  return walletColorFor(best, isDark: isDark);
}

bool _outranks(
  Wallet candidate,
  int candidateAmount,
  Wallet current,
  int currentAmount,
) {
  if (candidateAmount != currentAmount) return candidateAmount > currentAmount;
  if (candidate.isActive != current.isActive) return candidate.isActive;
  final candidateHasColor = candidate.color != null;
  final currentHasColor = current.color != null;
  if (candidateHasColor != currentHasColor) return candidateHasColor;
  return false;
}

/// Currencies available while at least one wallet uses them or they carry a
/// non-zero summary amount.
Set<String> walletAvailableCurrencyCodes({
  required WalletSummary summary,
  required Iterable<Wallet> wallets,
}) => <String>{
  ...summary.currenciesWithAmounts,
  for (final wallet in wallets) wallet.currencyCode,
};

/// Resolves the default currency to switch to when [selected] is no longer
/// held by any wallet.
///
/// Returns `null` when [selected] is still available, when no wallet
/// currencies exist, or when there is nothing to change. Otherwise prefers the
/// remaining currency with the largest asset total, breaking ties by code so
/// the fallback is deterministic.
Currency? walletCurrencyFallback({
  required Currency selected,
  required WalletSummary summary,
  required Iterable<Wallet> wallets,
}) {
  final codes = walletAvailableCurrencyCodes(
    summary: summary,
    wallets: wallets,
  );
  if (codes.isEmpty || codes.contains(selected.code)) return null;
  final sorted = codes.toList()..sort();
  var best = sorted.first;
  var bestBalance = summary.currencyBalanceFor(best);
  for (final code in sorted.skip(1)) {
    final balance = summary.currencyBalanceFor(code);
    if (balance > bestBalance) {
      best = code;
      bestBalance = balance;
    }
  }
  return Currency.fromCode(best);
}

/// Currencies shown in the summary footer, selected currency first.
///
/// Includes every currency held by a wallet, even when that wallet currently
/// has a zero balance, plus any currency with a non-zero summary amount.
List<WalletCurrencyVisual> walletCurrencyVisuals({
  required WalletSummary summary,
  required Iterable<Wallet> wallets,
  Map<String, WalletBalance> balances = const <String, WalletBalance>{},
  required Currency currency,
  required bool isDark,
  required Color fallback,
}) {
  final walletList = wallets.toList(growable: false);
  final otherCodes = walletAvailableCurrencyCodes(
    summary: summary,
    wallets: walletList,
  )..remove(currency.code);
  final sortedOtherCodes = otherCodes.toList()..sort();
  final codes = <String>[currency.code, ...sortedOtherCodes];
  return List<WalletCurrencyVisual>.unmodifiable([
    for (final code in codes)
      WalletCurrencyVisual(
        code: code,
        symbol: Currency.fromCode(code).symbol,
        color: walletCurrencyColor(
          currencyCode: code,
          wallets: walletList,
          balances: balances,
          isDark: isDark,
          fallback: fallback,
        ),
      ),
  ]);
}

/// Tonal currency pill shown in the main wallet summary card.
///
/// Shows the overlapping wallet-colored currency coins, the selected currency
/// code with its total, and a chevron that opens the currency picker.
class WalletCurrencySelector extends StatelessWidget {
  const WalletCurrencySelector({
    super.key,
    required this.summary,
    required this.currency,
    required this.wallets,
    this.balances = const <String, WalletBalance>{},
    this.onTap,
  });

  final WalletSummary summary;
  final Currency currency;
  final List<Wallet> wallets;
  final Map<String, WalletBalance> balances;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = summary.currencyBalanceFor(currency.code);
    final formatted = formatMinorUnits(amount, currency);
    final visuals = walletCurrencyVisuals(
      summary: summary,
      wallets: wallets,
      balances: balances,
      currency: currency,
      isDark: c.isDark,
      fallback: c.primary,
    );
    final textStyle = AppTextStyle.amountSmall.copyWith(
      color: c.onPrimaryContainer,
    );

    return Semantics(
      button: true,
      label: WalletStrings.walletCurrencySemantics(currency.name, formatted),
      child: MediaQuery.withClampedTextScaling(
        minScaleFactor: AppDim.textScaleCompactMin,
        maxScaleFactor: AppDim.textScaleCompactMax,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('wallet-currencies-button'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppDim.rM),
            child: Ink(
              decoration: BoxDecoration(
                color: c.primaryContainer,
                borderRadius: BorderRadius.circular(AppDim.rM),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: AppDim.largeButtonHeight,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : AppDim.maxContentWidth;
                    final reservedWidth =
                        AppDim.spacing12 * 2 +
                        AppDim.s +
                        _measureText(context, currency.code, textStyle) +
                        AppDim.xs +
                        _measureText(context, formatted, textStyle) +
                        AppDim.xs +
                        AppDim.smallIconSize;
                    final maxCoins = _maxCoinsForWidth(width - reservedWidth);
                    final visibleCount = visuals.length > maxCoins
                        ? (maxCoins > 1 ? maxCoins - 1 : 0)
                        : visuals.length;
                    final overflow = visuals.length - visibleCount;
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppDim.spacing12,
                        vertical: AppDim.xs,
                      ),
                      child: Row(
                        children: [
                          _CurrencyCoinStack(
                            visuals: visuals
                                .take(visibleCount)
                                .toList(growable: false),
                            overflowCount: overflow,
                          ),
                          AppGap.hS,
                          Text(currency.code, maxLines: 1, style: textStyle),
                          AppGap.hXS,
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formatted,
                                maxLines: 1,
                                style: textStyle,
                              ),
                            ),
                          ),
                          AppGap.hXS,
                          Icon(
                            Icons.expand_more_rounded,
                            size: AppDim.smallIconSize,
                            color: c.iconBrand,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _measureText(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  int _maxCoinsForWidth(double availableWidth) {
    final size = AppDim.smallBadgeSize;
    final step = size * AppDim.currencyCoinOverlapRatio;
    if (availableWidth <= size) return 1;
    return 1 + ((availableWidth - size) / step).floor();
  }
}

class _CurrencyCoinStack extends StatelessWidget {
  const _CurrencyCoinStack({
    required this.visuals,
    required this.overflowCount,
  });

  final List<WalletCurrencyVisual> visuals;
  final int overflowCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = visuals.length + (overflowCount > 0 ? 1 : 0);
    final size = AppDim.smallBadgeSize;
    final step = size * AppDim.currencyCoinOverlapRatio;
    final width = count == 0 ? 0.0 : size + (count - 1) * step;
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < visuals.length; i++)
            Positioned(
              left: i * step,
              top: 0,
              child: _CurrencyCoin(
                key: ValueKey('wallet-currency-coin-${visuals[i].code}'),
                symbol: visuals[i].symbol,
                color: visuals[i].color,
                size: size,
              ),
            ),
          if (overflowCount > 0)
            Positioned(
              left: visuals.length * step,
              top: 0,
              child: _CurrencyCoin(
                key: const ValueKey('wallet-currency-coin-overflow'),
                symbol: '+$overflowCount',
                color: c.surfaceVariant,
                foreground: c.textSecondary,
                size: size,
              ),
            ),
        ],
      ),
    );
  }
}

class _CurrencyCoin extends StatelessWidget {
  const _CurrencyCoin({
    super.key,
    required this.symbol,
    required this.color,
    required this.size,
    this.foreground,
  });

  final String symbol;
  final Color color;
  final double size;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textColor =
        foreground ??
        (color.computeLuminance() > AppDim.currencyCoinLightLuminance
            ? AppColors.black
            : AppColors.white);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * AppDim.badgePaddingRatio),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: c.walletCard,
          width: AppDim.currencyCoinBorderWidth,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          symbol,
          maxLines: 1,
          style: AppTextStyle.captionStrong.copyWith(
            color: textColor,
            height: AppTextStyle.lineHeightNone,
          ),
        ),
      ),
    );
  }
}
