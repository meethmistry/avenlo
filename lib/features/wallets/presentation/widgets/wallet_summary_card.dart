import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_summary.dart';
import 'package:avenlo/shared/finance/credit_utilization.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';
import 'wallet_currency_selector.dart';

/// Summary card shared by Overview and Wallet List. Shows only the selected
/// settings currency and its credit-card details.
class WalletSummaryCard extends StatelessWidget {
  const WalletSummaryCard({
    super.key,
    required this.summary,
    this.selectedCurrency,
    this.onTap,
    this.wallets = const <Wallet>[],
    this.balances = const <String, WalletBalance>{},
    this.onCurrencyTap,
    this.onTransfer,
  });

  final WalletSummary summary;
  final Currency? selectedCurrency;
  final VoidCallback? onTap;

  /// Wallets used to resolve each currency's footer coin color.
  final List<Wallet> wallets;

  /// Current wallet balances keyed by wallet id; picks the largest holder.
  final Map<String, WalletBalance> balances;

  /// Opens the wallet currency picker. Shows the currency footer when set.
  final VoidCallback? onCurrencyTap;

  /// Opens the transfer flow from the footer button next to the currency pill.
  final VoidCallback? onTransfer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = selectedCurrency;
    final selectedTotal = selected == null
        ? null
        : summary.assetTotalFor(selected.code);
    final allLiabilityCurrencies = summary.liabilityCurrencies.toList(
      growable: false,
    );
    final liabilityCurrencies = selected == null
        ? allLiabilityCurrencies
        : allLiabilityCurrencies
              .where((code) => code == selected.code)
              .toList(growable: false);

    final header = LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.totalBalance,
                  style: AppTextStyle.captionLabel.copyWith(
                    color: c.onGradientMuted,
                  ),
                ),
                AppGap.vXS,
                if (selected != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatMinorUnits(selectedTotal ?? 0, selected),
                      maxLines: 1,
                      style: context.text.displayLarge?.copyWith(
                        color: (selectedTotal ?? 0) != 0
                            ? c.onGradient
                            : c.onGradientMuted,
                        fontWeight: AppTextStyle.weightExtraBold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  )
                else
                  Text(
                    AppStrings.noValue,
                    style: context.text.displayLarge?.copyWith(
                      color: c.onGradientMuted,
                    ),
                  ),
              ],
            ),
          ),
          AppGap.hM,
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  constraints.maxWidth * AppDim.primaryAmountMaxWidthRatio,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    WalletStrings.walletActivityCount(
                      summary.activeCount,
                      summary.totalCount,
                    ),
                    maxLines: 1,
                    textAlign: TextAlign.end,
                    style: AppTextStyle.numericAmount.copyWith(
                      color: c.onGradient,
                    ),
                  ),
                ),
                AppGap.vXS,
                Text(
                  WalletStrings.walletsActive,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyle.captionLabel.copyWith(
                    color: c.onGradientMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final bodyChildren = <Widget>[
      for (var i = 0; i < liabilityCurrencies.length; i++) ...[
        if (i > 0) AppGap.vL,
        _CreditSummaryBlock(
          currencyCode: liabilityCurrencies[i],
          outstanding: summary.liabilityOutstandingFor(liabilityCurrencies[i]),
          creditBalance: summary.creditBalanceFor(liabilityCurrencies[i]),
          creditLimit: summary.creditLimitFor(liabilityCurrencies[i]),
          availableCredit: summary.availableCreditFor(liabilityCurrencies[i]),
        ),
      ],
    ];

    final hasFooter = onCurrencyTap != null || onTransfer != null;

    return WalletCard(
      borderless: true,
      clipBehavior: Clip.antiAlias,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.gradientStart, c.gradientEnd],
              ),
            ),
            child: Padding(padding: AppInsets.allM, child: header),
          ),
          if (bodyChildren.isNotEmpty)
            Padding(
              padding: AppInsets.allM,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: bodyChildren,
              ),
            ),
          if (hasFooter)
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDim.m,
                bodyChildren.isEmpty ? AppDim.m : 0,
                AppDim.m,
                AppDim.m,
              ),
              child: Row(
                children: [
                  if (onCurrencyTap != null)
                    Expanded(
                      child: WalletCurrencySelector(
                        summary: summary,
                        currency: selectedCurrency ?? Currency.usd,
                        wallets: wallets,
                        balances: balances,
                        onTap: onCurrencyTap,
                      ),
                    ),
                  if (onCurrencyTap != null && onTransfer != null) AppGap.hS,
                  if (onTransfer != null)
                    AppButton.iconOnly(
                      key: const ValueKey('wallet-transfer-button'),
                      icon: Icons.swap_horiz_rounded,
                      tooltip: AppStrings.transfer,
                      height: AppDim.largeButtonHeight,
                      iconSize: AppDim.mediumIconSize,
                      radius: AppDim.rM,
                      onPressed: onTransfer,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Available-credit-first credit card section used inside [WalletSummaryCard].
///
/// Shows the available amount as the hero value, a used-percentage status and
/// utilization bar, then the outstanding balance and credit limit underneath.
class _CreditSummaryBlock extends StatelessWidget {
  const _CreditSummaryBlock({
    required this.currencyCode,
    required this.outstanding,
    required this.creditBalance,
    required this.creditLimit,
    required this.availableCredit,
  });

  final String currencyCode;
  final int outstanding;
  final int creditBalance;
  final int creditLimit;
  final int availableCredit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final utilizationPercent = FinanceMath.creditCardUtilizationPercent(
      creditLimit: creditLimit,
      outstandingBalance: outstanding,
    );
    final overLimit = FinanceMath.creditCardOverLimit(
      creditLimit: creditLimit,
      outstandingBalance: outstanding,
    );
    final statusColor = overLimit
        ? c.creditDanger
        : creditUtilizationColor(context, utilizationPercent);
    final barColor = overLimit
        ? c.creditDanger
        : creditUtilizationBarColor(context, utilizationPercent);
    final usedFraction = overLimit
        ? 1.0
        : (utilizationPercent / creditUtilizationLimit)
              .clamp(0.0, 1.0)
              .toDouble();
    final usedLabel = FinanceStrings.creditUsed(
      formatCreditUtilizationPercent(utilizationPercent),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                FinanceStrings.availableCredit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.captionLabel.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
            AppGap.hS,
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: statusColor),
                  duration: AppMotion.standard,
                  curve: AppMotion.standardCurve,
                  builder: (context, animatedColor, _) => Text(
                    usedLabel,
                    maxLines: 1,
                    style: AppTextStyle.xxs.copyWith(
                      color: animatedColor ?? statusColor,
                      fontWeight: AppTextStyle.weightBold,
                    ),
                  ),
                ),
                if (overLimit) ...[
                  AppGap.vXXS,
                  Text(
                    FinanceStrings.overLimit,
                    maxLines: 1,
                    style: AppTextStyle.xxs.copyWith(
                      color: c.creditDanger,
                      fontWeight: AppTextStyle.weightBold,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        AppGap.vXS,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatMinorUnitsForCode(availableCredit, currencyCode),
            maxLines: 1,
            style: AppTextStyle.numericAmount.copyWith(
              color: availableCredit < 0 ? c.creditDanger : c.textPrimary,
            ),
          ),
        ),
        AppGap.vS,
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: usedFraction),
          duration: AppMotion.standard,
          curve: AppMotion.standardCurve,
          builder: (context, animatedValue, _) => TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: barColor),
            duration: AppMotion.standard,
            curve: AppMotion.standardCurve,
            builder: (context, animatedColor, _) => LinearProgressIndicator(
              value: animatedValue,
              minHeight: AppDim.progressBarHeight,
              borderRadius: BorderRadius.circular(AppDim.rFull),
              backgroundColor: c.progressTrack,
              color: animatedColor ?? barColor,
            ),
          ),
        ),
        AppGap.vS,
        Row(
          children: [
            Expanded(
              child: Text(
                FinanceStrings.outstandingAmount(
                  formatMinorUnitsForCode(outstanding, currencyCode),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.xxs.copyWith(color: c.textSecondary),
              ),
            ),
            AppGap.hS,
            Text(
              FinanceStrings.limitAmount(
                formatMinorUnitsForCode(creditLimit, currencyCode),
              ),
              maxLines: 1,
              style: AppTextStyle.xxs.copyWith(color: c.textSecondary),
            ),
          ],
        ),
        if (creditBalance > 0) ...[
          AppGap.vXS,
          Text(
            FinanceStrings.overpaymentAmount(
              formatMinorUnitsForCode(creditBalance, currencyCode),
            ),
            key: const ValueKey('wallet-summary-overpayment'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.xxs.copyWith(
              color: c.success,
              fontWeight: AppTextStyle.weightSemiBold,
            ),
          ),
        ],
      ],
    );
  }
}
