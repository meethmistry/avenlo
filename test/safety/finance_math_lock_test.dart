import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_summary.dart';
import 'package:avenlo/shared/finance/credit_utilization.dart';

WalletBalance _balance({
  required String id,
  required WalletType type,
  required String currency,
  int assetBalance = 0,
  int liabilityBalance = 0,
  int creditLimit = 0,
  bool includeInTotal = true,
  bool isActive = true,
}) {
  final isLiability = type.isLiability;
  return WalletBalance(
    walletId: id,
    name: id,
    type: type,
    currencyCode: currency,
    includeInTotal: includeInTotal,
    isActive: isActive,
    isLiability: isLiability,
    creditLimit: creditLimit,
    assetBalance: isLiability ? null : assetBalance,
    liabilityBalance: isLiability ? liabilityBalance : null,
  );
}

void main() {
  group('FinanceMath balance and percentage locks', () {
    test('asset balance adds income and incoming transfers', () {
      expect(
        FinanceMath.walletAssetBalance(
          openingBalance: 100000,
          income: 50000,
          expenses: 20000,
          incomingTransfers: 15000,
          outgoingTransfers: 5000,
        ),
        140000,
      );
      expect(
        FinanceMath.walletAssetBalance(
          openingBalance: 0,
          income: 0,
          expenses: 5000,
          incomingTransfers: 0,
          outgoingTransfers: 0,
        ),
        -5000,
      );
    });

    test('liability balance mirrors transaction and transfer directions', () {
      expect(
        FinanceMath.walletLiabilityBalance(
          openingBalance: 0,
          income: 10000,
          expenses: 25000,
          incomingTransfers: 5000,
          outgoingTransfers: 2000,
        ),
        12000,
      );
      expect(
        FinanceMath.walletLiabilityNet(
          openingBalance: 7000,
          income: 12000,
          expenses: 3000,
          incomingTransfers: 0,
          outgoingTransfers: 0,
        ),
        -2000,
      );
      expect(
        FinanceMath.walletLiabilityBalance(
          openingBalance: 7000,
          income: 12000,
          expenses: 3000,
          incomingTransfers: 0,
          outgoingTransfers: 0,
        ),
        0,
      );
      expect(
        FinanceMath.walletCreditBalance(
          openingBalance: 7000,
          income: 12000,
          expenses: 3000,
          incomingTransfers: 0,
          outgoingTransfers: 0,
        ),
        2000,
      );
      expect(
        FinanceMath.walletCreditBalance(
          openingBalance: 0,
          income: 0,
          expenses: 3000,
          incomingTransfers: 0,
          outgoingTransfers: 0,
        ),
        0,
      );
    });

    test('walletBalance dispatches on liability flag', () {
      expect(
        FinanceMath.walletBalance(
          isLiability: false,
          openingBalance: 1000,
          income: 200,
          expenses: 100,
          incomingTransfers: 50,
          outgoingTransfers: 25,
        ),
        1125,
      );
      expect(
        FinanceMath.walletBalance(
          isLiability: true,
          openingBalance: 1000,
          income: 200,
          expenses: 100,
          incomingTransfers: 50,
          outgoingTransfers: 25,
        ),
        875,
      );
    });

    test('credit card math handles zero, negative and over-limit values', () {
      expect(
        FinanceMath.creditCardAvailable(
          creditLimit: 100000,
          outstandingBalance: 40000,
        ),
        60000,
      );
      expect(
        FinanceMath.creditCardAvailable(
          creditLimit: 100000,
          outstandingBalance: 125000,
        ),
        -25000,
      );
      expect(
        FinanceMath.creditCardUtilization(
          creditLimit: 0,
          outstandingBalance: 5000,
        ),
        0,
      );
      expect(
        FinanceMath.creditCardUtilization(
          creditLimit: -100,
          outstandingBalance: 5000,
        ),
        0,
      );
      expect(
        FinanceMath.creditCardUtilization(
          creditLimit: 100000,
          outstandingBalance: 40000,
        ),
        0.4,
      );
      expect(
        FinanceMath.creditCardUtilizationPercent(
          creditLimit: 100000,
          outstandingBalance: 40000,
        ),
        40,
      );
      expect(
        FinanceMath.creditCardAvailableRatio(
          creditLimit: 100000,
          outstandingBalance: 40000,
        ),
        0.6,
      );
      expect(
        FinanceMath.creditCardAvailablePercent(
          creditLimit: 100000,
          outstandingBalance: 40000,
        ),
        closeTo(60, 1e-9),
      );
      expect(
        FinanceMath.creditCardAvailableRatio(
          creditLimit: 0,
          outstandingBalance: 100,
        ),
        0,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 0,
          outstandingBalance: 0,
        ),
        isFalse,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 0,
          outstandingBalance: 1,
        ),
        isTrue,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 100,
          outstandingBalance: 101,
        ),
        isTrue,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 100,
          outstandingBalance: 100,
        ),
        isFalse,
      );
    });

    test('basis point helpers round and handle zero/invalid inputs', () {
      expect(FinanceMath.netSavings(income: 5000, expenses: 7000), -2000);
      expect(
        FinanceMath.budgetRemaining(budgetAmount: 1000, spentAmount: 1200),
        -200,
      );
      expect(
        FinanceMath.percentageBasisPoints(numerator: 1, denominator: 3),
        3333,
      );
      expect(
        FinanceMath.percentageBasisPoints(numerator: 2, denominator: 3),
        6667,
      );
      expect(
        FinanceMath.percentageBasisPoints(numerator: -1, denominator: 3),
        -3333,
      );
      expect(
        FinanceMath.percentageBasisPoints(numerator: -2, denominator: 3),
        -6667,
      );
      expect(
        FinanceMath.percentageBasisPoints(numerator: 5, denominator: 0),
        0,
      );
      expect(
        FinanceMath.budgetPercentageBasisPoints(
          spentAmount: 250,
          budgetAmount: 1000,
        ),
        2500,
      );
      expect(
        FinanceMath.budgetPercentageBasisPoints(
          spentAmount: 100,
          budgetAmount: 0,
        ),
        0,
      );
      expect(
        FinanceMath.savingsProgressBasisPoints(
          currentSavings: 750,
          targetAmount: 1000,
        ),
        7500,
      );
      expect(
        FinanceMath.savingsRateBasisPoints(income: 0, expenses: 100),
        0,
      );
      expect(
        FinanceMath.savingsRateBasisPoints(income: -100, expenses: 50),
        0,
      );
      expect(
        FinanceMath.savingsRateBasisPoints(income: 1000, expenses: 250),
        7500,
      );
      expect(FinanceMath.basisPointsToPercent(3333), 33.33);
      expect(FinanceMath.basisPointsToPercent(-125), -1.25);
    });
  });

  group('WalletBalance and WalletSummary locks', () {
    test('wallet balance exposes liability derived metrics', () {
      final card = _balance(
        id: 'card',
        type: WalletType.creditCard,
        currency: 'INR',
        liabilityBalance: 399000,
        creditLimit: 1000000,
      );
      expect(card.balance, 399000);
      expect(card.availableCredit, 601000);
      expect(card.creditUtilization, closeTo(0.399, 1e-9));
      expect(card.creditUtilizationPercent, closeTo(39.9, 1e-9));
      expect(card.creditAvailableRatio, closeTo(0.601, 1e-9));
      expect(card.creditAvailablePercent, closeTo(60.1, 1e-9));
      expect(card.isCreditOverLimit, isFalse);

      final asset = _balance(
        id: 'cash',
        type: WalletType.cash,
        currency: 'INR',
        assetBalance: 5000,
      );
      expect(asset.balance, 5000);
      expect(asset.availableCredit, 0);
      expect(asset.creditUtilization, 0);
      expect(asset.creditAvailableRatio, 0);
      expect(asset.isCreditOverLimit, isFalse);
    });

    test('summary aggregates assets per currency with includeInTotal flag', () {
      final summary = WalletSummary.fromBalances([
        _balance(
          id: 'cash',
          type: WalletType.cash,
          currency: 'INR',
          assetBalance: 100000,
        ),
        _balance(
          id: 'bank',
          type: WalletType.bank,
          currency: 'INR',
          assetBalance: 250000,
        ),
        _balance(
          id: 'excluded',
          type: WalletType.bank,
          currency: 'INR',
          assetBalance: 999999,
          includeInTotal: false,
        ),
        _balance(
          id: 'inactive-asset',
          type: WalletType.savings,
          currency: 'INR',
          assetBalance: 50000,
          isActive: false,
        ),
        _balance(
          id: 'usd-cash',
          type: WalletType.cash,
          currency: 'USD',
          assetBalance: 4200,
        ),
        _balance(
          id: 'active-card',
          type: WalletType.creditCard,
          currency: 'INR',
          liabilityBalance: 200000,
          creditLimit: 1000000,
        ),
        _balance(
          id: 'inactive-card',
          type: WalletType.creditCard,
          currency: 'INR',
          liabilityBalance: 999999,
          creditLimit: 5000000,
          isActive: false,
        ),
      ]);

      expect(summary.totalCount, 7);
      expect(summary.activeCount, 5);
      expect(summary.assetTotalFor('INR'), 400000);
      expect(summary.assetTotalFor('USD'), 4200);
      expect(summary.assetTotalFor('EUR'), 0);
      expect(summary.liabilityOutstandingFor('INR'), 200000);
      expect(summary.liabilityOutstandingFor('USD'), 0);
      expect(summary.creditLimitFor('INR'), 1000000);
      expect(summary.availableCreditFor('INR'), 800000);
      expect(summary.totalLiabilityOutstanding, 200000);
      expect(summary.totalCreditLimit, 1000000);
      expect(summary.totalAvailableCredit, 800000);
      expect(summary.creditUtilizationRatio, 0.2);
      expect(summary.creditUtilizationPercent, 20);
      expect(summary.creditAvailableRatio, 0.8);
      expect(summary.creditAvailablePercent, 80);
      expect(summary.creditOverLimit, isFalse);
      expect(summary.hasAssets, isTrue);
      expect(summary.hasLiabilities, isTrue);
      expect(summary.currenciesWithAmounts, ['INR', 'USD']);
      expect(summary.currencyBalanceFor('INR'), 400000);
      expect(summary.currencyBalanceFor('USD'), 4200);
      expect(summary.currencyBalanceFor('INR'), isNot(200000));
    });

    test('summary liability totals combine currencies when computing ratio', () {
      final summary = WalletSummary.fromBalances([
        _balance(
          id: 'inr-card',
          type: WalletType.creditCard,
          currency: 'INR',
          liabilityBalance: 300000,
          creditLimit: 1000000,
        ),
        _balance(
          id: 'usd-card',
          type: WalletType.creditCard,
          currency: 'USD',
          liabilityBalance: 100000,
          creditLimit: 400000,
        ),
        _balance(
          id: 'zero-asset',
          type: WalletType.cash,
          currency: 'EUR',
          assetBalance: 0,
        ),
      ]);

      expect(summary.totalLiabilityOutstanding, 400000);
      expect(summary.totalCreditLimit, 1400000);
      expect(summary.creditUtilizationRatio, closeTo(400000 / 1400000, 1e-12));
      expect(summary.totalAvailableCredit, 1000000);
      expect(summary.creditOverLimit, isFalse);
      expect(summary.currenciesWithAmounts, ['INR', 'USD']);
    });

    test('summary reports over-limit and empty state', () {
      final summary = WalletSummary.fromBalances([
        _balance(
          id: 'over',
          type: WalletType.creditCard,
          currency: 'INR',
          liabilityBalance: 120000,
          creditLimit: 100000,
        ),
      ]);
      expect(summary.creditOverLimit, isTrue);
      expect(summary.availableCreditFor('INR'), -20000);
      expect(summary.creditUtilizationPercent, closeTo(120, 1e-9));

      const empty = WalletSummary();
      expect(empty.isEmpty, isTrue);
      expect(empty.totalCount, 0);
      expect(empty.hasAssets, isFalse);
      expect(empty.hasLiabilities, isFalse);
      expect(empty.creditUtilizationRatio, 0);
      expect(empty.currenciesWithAmounts, isEmpty);
    });

    test('WalletFinancialSummary nets transactions and transfers', () {
      const summary = WalletFinancialSummary(
        walletId: 'wallet-1',
        openingBalance: 10000,
        totalIncome: 5000,
        totalExpenses: 8000,
        totalIncomingTransfers: 2000,
        totalOutgoingTransfers: 500,
        currentBalance: 8500,
        isLiability: false,
      );
      expect(summary.netTransactions, -3000);
      expect(summary.netTransfers, 1500);
      expect(summary.currentBalance, 8500);
    });
  });

  group('credit utilization formatting and thresholds locks', () {
    test('formats up to two decimals without clamping', () {
      expect(formatCreditUtilizationPercent(0), '0%');
      expect(formatCreditUtilizationPercent(0.004), '0%');
      expect(formatCreditUtilizationPercent(0.005), '0.01%');
      expect(formatCreditUtilizationPercent(12.5), '12.5%');
      expect(formatCreditUtilizationPercent(12.34), '12.34%');
      expect(formatCreditUtilizationPercent(39.833333), '39.83%');
      expect(formatCreditUtilizationPercent(50), '50%');
      expect(formatCreditUtilizationPercent(100), '100%');
      expect(formatCreditUtilizationPercent(125.678), '125.68%');
      expect(formatCreditUtilizationPercent(-3.2), '-3.2%');
    });

    test('locks warning, danger and over-limit boundaries', () {
      expect(creditUtilizationWarningThreshold, 50);
      expect(creditUtilizationDangerThreshold, 80);
      expect(creditUtilizationLimit, 100);
      expect(isCreditUtilizationOverLimit(100), isFalse);
      expect(isCreditUtilizationOverLimit(100.0001), isTrue);
      expect(isCreditUtilizationOverLimit(99.9999), isFalse);
      expect(isCreditUtilizationOverLimit(-1), isFalse);
    });
  });
}
