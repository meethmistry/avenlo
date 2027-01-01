import 'package:flutter/foundation.dart';

import 'package:avenlo/core/finance/finance_math.dart';

import 'wallet_model.dart';

/// Aggregated wallet balances, kept per currency so currencies are never mixed.
@immutable
class WalletSummary {
  const WalletSummary({
    this.activeCount = 0,
    this.totalCount = 0,
    this.assetTotalsByCurrency = const <String, int>{},
    this.liabilityOutstandingByCurrency = const <String, int>{},
    this.creditBalanceByCurrency = const <String, int>{},
    this.creditLimitByCurrency = const <String, int>{},
  });

  factory WalletSummary.fromBalances(Iterable<WalletBalance> balances) {
    var activeCount = 0;
    var totalCount = 0;
    final assets = <String, BigInt>{};
    final liabilities = <String, BigInt>{};
    final creditBalances = <String, BigInt>{};
    final creditLimits = <String, BigInt>{};

    for (final balance in balances) {
      totalCount++;
      if (balance.isActive) activeCount++;

      if (balance.isLiability) {
        // Credit card totals only include active cards, counted once each.
        if (!balance.isActive) continue;
        liabilities[balance.currencyCode] =
            (liabilities[balance.currencyCode] ?? BigInt.zero) +
            BigInt.from(balance.balance);
        creditBalances[balance.currencyCode] =
            (creditBalances[balance.currencyCode] ?? BigInt.zero) +
            BigInt.from(balance.creditBalance);
        creditLimits[balance.currencyCode] =
            (creditLimits[balance.currencyCode] ?? BigInt.zero) +
            BigInt.from(balance.creditLimit);
      } else if (balance.includeInTotal) {
        assets[balance.currencyCode] =
            (assets[balance.currencyCode] ?? BigInt.zero) +
            BigInt.from(balance.balance);
      }
    }

    int convert(BigInt value, String label) =>
        FinanceMath.safeInt(value, label: label);
    final assetTotals = <String, int>{
      for (final entry in assets.entries)
        entry.key: convert(entry.value, 'Asset total'),
    };
    final outstanding = <String, int>{
      for (final entry in liabilities.entries)
        entry.key: convert(entry.value, 'Liability total'),
    };
    final credits = <String, int>{
      for (final entry in creditBalances.entries)
        entry.key: convert(entry.value, 'Credit balance total'),
    };
    final limits = <String, int>{
      for (final entry in creditLimits.entries)
        entry.key: convert(entry.value, 'Credit limit total'),
    };
    for (final currency in limits.keys) {
      final limit = limits[currency]!;
      final liability = outstanding[currency] ?? 0;
      FinanceMath.safeSubtract(limit, liability, label: 'Available credit');
    }

    return WalletSummary(
      activeCount: activeCount,
      totalCount: totalCount,
      assetTotalsByCurrency: Map<String, int>.unmodifiable(assetTotals),
      liabilityOutstandingByCurrency: Map<String, int>.unmodifiable(
        outstanding,
      ),
      creditBalanceByCurrency: Map<String, int>.unmodifiable(credits),
      creditLimitByCurrency: Map<String, int>.unmodifiable(limits),
    );
  }

  final int activeCount;
  final int totalCount;

  /// Sum of included asset wallets per currency. Credit cards are excluded.
  final Map<String, int> assetTotalsByCurrency;

  /// Credit card outstanding liabilities per currency.
  final Map<String, int> liabilityOutstandingByCurrency;

  /// Credit card overpayments / credit balances per currency. Kept separate
  /// from outstanding debt and never counted as income or assets.
  final Map<String, int> creditBalanceByCurrency;

  /// Total credit card limits per currency.
  final Map<String, int> creditLimitByCurrency;

  bool get isEmpty => totalCount == 0;

  int assetTotalFor(String currencyCode) =>
      assetTotalsByCurrency[currencyCode] ?? 0;

  int liabilityOutstandingFor(String currencyCode) =>
      liabilityOutstandingByCurrency[currencyCode] ?? 0;

  int creditBalanceFor(String currencyCode) =>
      creditBalanceByCurrency[currencyCode] ?? 0;

  int creditLimitFor(String currencyCode) =>
      creditLimitByCurrency[currencyCode] ?? 0;

  int availableCreditFor(String currencyCode) =>
      FinanceMath.creditCardAvailable(
        creditLimit: creditLimitFor(currencyCode),
        outstandingBalance: liabilityOutstandingFor(currencyCode),
      );

  int get totalLiabilityOutstanding =>
      liabilityOutstandingByCurrency.values.fold(
        0,
        (sum, value) =>
            FinanceMath.safeAdd(sum, value, label: 'Liability total'),
      );

  int get totalCreditBalance => creditBalanceByCurrency.values.fold(
    0,
    (sum, value) =>
        FinanceMath.safeAdd(sum, value, label: 'Credit balance total'),
  );

  int get totalCreditLimit => creditLimitByCurrency.values.fold(
    0,
    (sum, value) =>
        FinanceMath.safeAdd(sum, value, label: 'Credit limit total'),
  );

  /// Aggregate outstanding / limit ratio for active credit cards.
  double get creditUtilizationRatio => FinanceMath.creditCardUtilization(
    creditLimit: totalCreditLimit,
    outstandingBalance: totalLiabilityOutstanding,
  );

  double get creditUtilizationPercent => creditUtilizationRatio * 100;

  /// Aggregate available / limit ratio for active credit cards.
  double get creditAvailableRatio => FinanceMath.creditCardAvailableRatio(
    creditLimit: totalCreditLimit,
    outstandingBalance: totalLiabilityOutstanding,
  );

  double get creditAvailablePercent => creditAvailableRatio * 100;

  int get totalAvailableCredit => FinanceMath.creditCardAvailable(
    creditLimit: totalCreditLimit,
    outstandingBalance: totalLiabilityOutstanding,
  );

  bool get creditOverLimit => FinanceMath.creditCardOverLimit(
    creditLimit: totalCreditLimit,
    outstandingBalance: totalLiabilityOutstanding,
  );

  bool get hasAssets => assetTotalsByCurrency.isNotEmpty;

  bool get hasLiabilities => liabilityOutstandingByCurrency.isNotEmpty;

  bool get hasCreditBalances => creditBalanceByCurrency.isNotEmpty;

  /// Currencies in which the user holds, owes, or has overpaid a non-zero
  /// amount, sorted.
  List<String> get currenciesWithAmounts {
    final codes = <String>{
      ...assetTotalsByCurrency.keys,
      ...liabilityOutstandingByCurrency.keys,
      ...creditBalanceByCurrency.keys,
    };
    final result =
        codes
            .where(
              (code) =>
                  assetTotalFor(code) != 0 ||
                  liabilityOutstandingFor(code) != 0 ||
                  creditBalanceFor(code) != 0,
            )
            .toList()
          ..sort();
    return List<String>.unmodifiable(result);
  }

  /// Balance shown for a currency in the wallet tab trigger and currency
  /// picker. Matches the Total balance card, which counts included asset
  /// wallets only; credit card liabilities are shown separately.
  int currencyBalanceFor(String currencyCode) => assetTotalFor(currencyCode);

  Iterable<String> get assetCurrencies => assetTotalsByCurrency.keys;

  Iterable<String> get liabilityCurrencies =>
      liabilityOutstandingByCurrency.keys;

  Iterable<String> get creditBalanceCurrencies =>
      creditBalanceByCurrency.keys;
}

/// Per-wallet income/expense/transfer breakdown for the details screen.
@immutable
class WalletFinancialSummary {
  const WalletFinancialSummary({
    required this.walletId,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalIncomingTransfers,
    required this.totalOutgoingTransfers,
    required this.currentBalance,
    required this.isLiability,
    this.creditLimit = 0,
    this.availableCredit = 0,
    this.creditBalance = 0,
  });

  final String walletId;
  final int openingBalance;
  final int totalIncome;
  final int totalExpenses;
  final int totalIncomingTransfers;
  final int totalOutgoingTransfers;

  /// Balance taken from the existing `v_wallet_balances` view.
  final int currentBalance;
  final bool isLiability;
  final int creditLimit;
  final int availableCredit;

  /// Credit card overpayment / credit balance for this wallet; zero for
  /// assets or cards with no overpayment.
  final int creditBalance;

  int get netTransactions =>
      FinanceMath.safeSubtract(totalIncome, totalExpenses, label: 'Net income');
  int get netTransfers => FinanceMath.safeSubtract(
    totalIncomingTransfers,
    totalOutgoingTransfers,
    label: 'Net transfers',
  );
}
