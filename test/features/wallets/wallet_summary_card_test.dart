import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_summary.dart';
import 'package:avenlo/shared/finance/credit_utilization.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_list_tile.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

void main() {
  group('WalletSummary credit utilization', () {
    test(
      'computes utilization and available credit from outstanding/limit',
      () {
        const summary = WalletSummary(
          liabilityOutstandingByCurrency: {'INR': 1500000},
          creditLimitByCurrency: {'INR': 5000000},
        );

        expect(summary.totalLiabilityOutstanding, 1500000);
        expect(summary.totalCreditLimit, 5000000);
        expect(summary.creditUtilizationRatio, closeTo(0.3, 0.0001));
        expect(summary.creditUtilizationPercent, closeTo(30, 0.0001));
        expect(summary.availableCreditFor('INR'), 3500000);
        expect(summary.creditAvailableRatio, closeTo(0.7, 0.0001));
        expect(summary.creditAvailablePercent, closeTo(70, 0.0001));
        expect(summary.totalAvailableCredit, 3500000);
        expect(summary.creditOverLimit, isFalse);
      },
    );

    test(
      'keeps percentages above 100 and allows negative available credit',
      () {
        const summary = WalletSummary(
          liabilityOutstandingByCurrency: {'INR': 6000000},
          creditLimitByCurrency: {'INR': 5000000},
        );

        expect(summary.creditUtilizationPercent, closeTo(120, 0.0001));
        expect(summary.availableCreditFor('INR'), -1000000);
        expect(summary.creditAvailablePercent, closeTo(-20, 0.0001));
        expect(summary.totalAvailableCredit, -1000000);
        expect(summary.creditOverLimit, isTrue);
      },
    );

    test('handles zero and missing credit limits safely', () {
      const noLimit = WalletSummary(
        liabilityOutstandingByCurrency: {'INR': 500000},
      );
      expect(noLimit.totalCreditLimit, 0);
      expect(noLimit.creditUtilizationRatio, 0);
      expect(noLimit.creditUtilizationPercent, 0);
      expect(noLimit.creditAvailableRatio, 0);
      expect(noLimit.creditAvailablePercent, 0);
      expect(noLimit.availableCreditFor('INR'), -500000);
      expect(noLimit.creditOverLimit, isTrue);

      const empty = WalletSummary();
      expect(empty.creditUtilizationRatio, 0);
      expect(empty.creditUtilizationPercent, 0);
      expect(empty.creditAvailableRatio, 0);
      expect(empty.creditAvailablePercent, 0);
      expect(empty.creditOverLimit, isFalse);

      const zeroLimitBalance = WalletBalance(
        walletId: 'zero',
        name: 'Zero Limit',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: true,
        creditLimit: 0,
        liabilityBalance: 500000,
      );
      expect(zeroLimitBalance.availableCredit, -500000);
      expect(zeroLimitBalance.creditUtilizationPercent, 0);
      expect(zeroLimitBalance.creditAvailablePercent, 0);
      expect(zeroLimitBalance.isCreditOverLimit, isTrue);
    });

    test(
      'aggregates active credit cards once and keeps available negative',
      () {
        const creditNew = WalletBalance(
          walletId: 'credit-new',
          name: 'Credit New',
          type: WalletType.creditCard,
          currencyCode: 'INR',
          includeInTotal: true,
          isActive: true,
          isLiability: true,
          creditLimit: 700000,
          liabilityBalance: 900000,
        );
        const t3 = WalletBalance(
          walletId: 't3',
          name: 'T3',
          type: WalletType.creditCard,
          currencyCode: 'INR',
          includeInTotal: true,
          isActive: true,
          isLiability: true,
          creditLimit: 600000,
          liabilityBalance: 239000,
        );
        const inactive = WalletBalance(
          walletId: 'inactive',
          name: 'Inactive',
          type: WalletType.creditCard,
          currencyCode: 'INR',
          includeInTotal: true,
          isActive: false,
          isLiability: true,
          creditLimit: 1000000,
          liabilityBalance: 500000,
        );

        expect(creditNew.availableCredit, -200000);
        expect(creditNew.creditUtilizationPercent, closeTo(128.5714, 0.001));
        expect(creditNew.creditAvailablePercent, closeTo(-28.5714, 0.001));
        expect(creditNew.isCreditOverLimit, isTrue);
        expect(t3.availableCredit, 361000);
        expect(t3.creditUtilizationPercent, closeTo(39.8333, 0.001));
        expect(t3.creditAvailablePercent, closeTo(60.1667, 0.001));
        expect(t3.isCreditOverLimit, isFalse);

        final summary = WalletSummary.fromBalances([creditNew, t3, inactive]);
        expect(summary.totalCount, 3);
        expect(summary.activeCount, 2);
        expect(summary.totalLiabilityOutstanding, 1139000);
        expect(summary.totalCreditLimit, 1300000);
        expect(summary.creditUtilizationPercent, closeTo(87.6154, 0.001));
        expect(summary.creditAvailablePercent, closeTo(12.3846, 0.001));
        expect(summary.totalAvailableCredit, 161000);
        expect(summary.creditOverLimit, isFalse);
        expect(summary.availableCreditFor('INR'), 161000);
        expect(summary.liabilityOutstandingFor('INR'), 1139000);
        expect(summary.creditLimitFor('INR'), 1300000);
      },
    );

    test('uses the shared FinanceMath credit card formulas', () {
      expect(
        FinanceMath.creditCardUtilization(
          creditLimit: 700000,
          outstandingBalance: 900000,
        ),
        closeTo(1.285714, 0.0001),
      );
      expect(
        FinanceMath.creditCardUtilizationPercent(
          creditLimit: 600000,
          outstandingBalance: 239000,
        ),
        closeTo(39.8333, 0.001),
      );
      expect(
        FinanceMath.creditCardAvailable(
          creditLimit: 700000,
          outstandingBalance: 900000,
        ),
        -200000,
      );
      expect(
        FinanceMath.creditCardUtilizationPercent(
          creditLimit: 0,
          outstandingBalance: 900000,
        ),
        0,
      );
      expect(
        FinanceMath.creditCardAvailablePercent(
          creditLimit: 5000000,
          outstandingBalance: 1500000,
        ),
        closeTo(70, 0.0001),
      );
      expect(
        FinanceMath.creditCardAvailablePercent(
          creditLimit: 5000000,
          outstandingBalance: 6000000,
        ),
        closeTo(-20, 0.0001),
      );
      expect(
        FinanceMath.creditCardAvailablePercent(
          creditLimit: 0,
          outstandingBalance: 900000,
        ),
        0,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 5000000,
          outstandingBalance: 5000000,
        ),
        isFalse,
      );
      expect(
        FinanceMath.creditCardOverLimit(
          creditLimit: 5000000,
          outstandingBalance: 5000001,
        ),
        isTrue,
      );
      expect(
        FinanceMath.creditCardOverLimit(creditLimit: 0, outstandingBalance: 1),
        isTrue,
      );
    });
  });

  group('WalletSummaryCard credit utilization', () {
    WalletSummary summaryFor(int outstanding, int limit) => WalletSummary(
      liabilityOutstandingByCurrency: {'INR': outstanding},
      creditLimitByCurrency: {'INR': limit},
    );

    Widget buildCard(
      WalletSummary summary, {
      ThemeData? theme,
      Currency? selectedCurrency,
    }) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: WalletSummaryCard(
            summary: summary,
            selectedCurrency: selectedCurrency,
          ),
        ),
      ),
    );

    LinearProgressIndicator progressOf(WidgetTester tester) =>
        tester.widget<LinearProgressIndicator>(
          find.descendant(
            of: find.byType(WalletSummaryCard),
            matching: find.byType(LinearProgressIndicator),
          ),
        );

    testWidgets('shows available credit first with used progress and colors', (
      tester,
    ) async {
      // 30% utilized -> 30% used, green.
      await tester.pumpWidget(buildCard(summaryFor(1500000, 5000000)));
      await tester.pumpAndSettle();
      expect(find.byType(AppCard), findsOneWidget);

      final availableLabel = find.text(FinanceStrings.availableCredit);
      final usedLabel = find.text('30% used');
      final heroAmount = find.text('₹35k');
      final outstandingRow = find.text('Outstanding ₹15k');
      final limitRow = find.text('Limit ₹50k');
      expect(availableLabel, findsOneWidget);
      expect(usedLabel, findsOneWidget);
      expect(heroAmount, findsOneWidget);
      expect(outstandingRow, findsOneWidget);
      expect(limitRow, findsOneWidget);
      expect(find.text('70%'), findsNothing);
      expect(find.text(FinanceStrings.overLimit), findsNothing);
      expect(find.text(FinanceStrings.outstanding.toUpperCase()), findsNothing);
      expect(find.text(FinanceStrings.creditLimit.toUpperCase()), findsNothing);
      expect(
        find.text(FinanceStrings.creditCardOutstanding.toUpperCase()),
        findsNothing,
      );

      final used = tester.widget<Text>(usedLabel);
      final hero = tester.widget<Text>(heroAmount);
      final outstandingText = tester.widget<Text>(outstandingRow);
      final limitText = tester.widget<Text>(limitRow);
      expect(used.style?.color, AppPalette.light.success);
      expect(hero.style?.color, AppPalette.light.textPrimary);
      expect(outstandingText.style?.color, AppPalette.light.textSecondary);
      expect(limitText.style?.color, AppPalette.light.textSecondary);

      expect(progressOf(tester).value, closeTo(0.3, 0.001));
      expect(progressOf(tester).color, AppPalette.light.successBar);

      final progressTop = tester
          .getTopLeft(find.byType(LinearProgressIndicator))
          .dy;
      final progressBottom = tester
          .getBottomLeft(find.byType(LinearProgressIndicator))
          .dy;
      expect(
        tester.getTopLeft(usedLabel).dy,
        closeTo(tester.getTopLeft(availableLabel).dy, 0.01),
      );
      expect(
        tester.getTopLeft(usedLabel).dx,
        greaterThan(tester.getTopRight(availableLabel).dx),
      );
      expect(
        tester.getTopLeft(availableLabel).dy,
        lessThan(tester.getTopLeft(heroAmount).dy),
      );
      expect(tester.getBottomLeft(heroAmount).dy, lessThan(progressTop));
      expect(tester.getTopLeft(outstandingRow).dy, greaterThan(progressBottom));
      expect(tester.getTopLeft(limitRow).dy, greaterThan(progressBottom));
      expect(
        tester.getTopLeft(limitRow).dy,
        closeTo(tester.getTopLeft(outstandingRow).dy, 0.01),
      );
      expect(
        tester.getTopLeft(limitRow).dx,
        greaterThan(tester.getTopRight(outstandingRow).dx),
      );
      expect(
        tester.getTopRight(limitRow).dx,
        closeTo(
          tester.getTopRight(find.byType(LinearProgressIndicator)).dx,
          0.01,
        ),
      );

      // 65% utilized -> 65% used, yellow.
      await tester.pumpWidget(buildCard(summaryFor(3250000, 5000000)));
      await tester.pumpAndSettle();
      expect(find.text('65% used'), findsOneWidget);
      expect(find.text(FinanceStrings.overLimit), findsNothing);
      expect(progressOf(tester).value, closeTo(0.65, 0.001));
      expect(progressOf(tester).color, AppPalette.light.warningBar);

      // 90% utilized -> 90% used, red.
      await tester.pumpWidget(buildCard(summaryFor(4500000, 5000000)));
      await tester.pumpAndSettle();
      expect(find.text('90% used'), findsOneWidget);
      expect(find.text(FinanceStrings.overLimit), findsNothing);
      expect(progressOf(tester).value, closeTo(0.9, 0.001));
      expect(progressOf(tester).color, AppPalette.light.creditDanger);

      // 120% utilized -> full progress, over limit, negative amount.
      await tester.pumpWidget(buildCard(summaryFor(6000000, 5000000)));
      await tester.pumpAndSettle();
      expect(find.text('120% used'), findsOneWidget);
      expect(find.text(FinanceStrings.overLimit), findsOneWidget);
      expect(find.text('-₹10k'), findsOneWidget);
      expect(progressOf(tester).value, 1.0);
      expect(progressOf(tester).color, AppPalette.light.creditDanger);
      final negativeAvailable = tester.widget<Text>(find.text('-₹10k'));
      expect(negativeAvailable.style?.color, AppPalette.light.creditDanger);
    });

    testWidgets('shows used percentages for aggregate card totals', (
      tester,
    ) async {
      await tester.pumpWidget(buildCard(summaryFor(1139000, 1300000)));
      await tester.pumpAndSettle();

      expect(find.text('87.62% used'), findsOneWidget);
      expect(find.text(FinanceStrings.overLimit), findsNothing);
      expect(progressOf(tester).value, closeTo(0.8762, 0.0001));
      expect(progressOf(tester).color, AppPalette.light.creditDanger);

      await tester.pumpWidget(buildCard(summaryFor(900000, 700000)));
      await tester.pumpAndSettle();

      expect(find.text('128.57% used'), findsOneWidget);
      expect(find.text(FinanceStrings.overLimit), findsOneWidget);
      expect(find.text('-₹2k'), findsOneWidget);
      expect(progressOf(tester).value, 1.0);
      expect(progressOf(tester).color, AppPalette.light.creditDanger);
    });

    testWidgets(
      'shows overpayment separately while zero outstanding keeps an empty bar',
      (tester) async {
        const summary = WalletSummary(
          liabilityOutstandingByCurrency: {'INR': 0},
          creditBalanceByCurrency: {'INR': 50000},
          creditLimitByCurrency: {'INR': 500000},
        );

        await tester.pumpWidget(buildCard(summary));
        await tester.pumpAndSettle();

        expect(find.text('0% used'), findsOneWidget);
        expect(progressOf(tester).value, 0.0);
        expect(find.text(FinanceStrings.overLimit), findsNothing);
        expect(find.text('₹5k'), findsOneWidget);
        final overpayment = find.byKey(
          const ValueKey('wallet-summary-overpayment'),
        );
        expect(overpayment, findsOneWidget);
        expect(
          tester.widget<Text>(overpayment).data,
          FinanceStrings.overpaymentAmount(
            formatMinorUnitsForCode(50000, 'INR'),
          ),
        );
        expect(progressOf(tester).color, AppPalette.light.successBar);
      },
    );

    testWidgets('uses utilization thresholds for used progress colors', (
      tester,
    ) async {
      final cases = <(int, Color, String, double)>[
        (500000, AppPalette.light.successBar, '50% used', 0.5),
        (501000, AppPalette.light.warningBar, '50.1% used', 0.501),
        (800000, AppPalette.light.warningBar, '80% used', 0.8),
        (801000, AppPalette.light.creditDanger, '80.1% used', 0.801),
        (1000000, AppPalette.light.creditDanger, '100% used', 1.0),
      ];
      for (final (outstanding, color, label, value) in cases) {
        await tester.pumpWidget(buildCard(summaryFor(outstanding, 1000000)));
        await tester.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(find.text(FinanceStrings.overLimit), findsNothing);
        expect(progressOf(tester).value, closeTo(value, 0.001));
        expect(progressOf(tester).color, color);
      }
    });

    testWidgets('animates used progress and color when values change', (
      tester,
    ) async {
      await tester.pumpWidget(buildCard(summaryFor(1500000, 5000000)));
      await tester.pumpAndSettle();
      expect(progressOf(tester).value, closeTo(0.3, 0.001));
      expect(progressOf(tester).color, AppPalette.light.successBar);

      await tester.pumpWidget(buildCard(summaryFor(3250000, 5000000)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final mid = progressOf(tester);
      expect(mid.color, isNot(AppPalette.light.successBar));
      expect(mid.color, isNot(AppPalette.light.warningBar));
      expect(mid.value, greaterThan(0.3));
      expect(mid.value, lessThan(0.65));

      await tester.pumpAndSettle();
      final settled = progressOf(tester);
      expect(settled.value, closeTo(0.65, 0.001));
      expect(settled.color, AppPalette.light.warningBar);
    });

    testWidgets('uses dark theme status colors', (tester) async {
      await tester.pumpWidget(
        buildCard(summaryFor(4500000, 5000000), theme: AppTheme.dark),
      );
      await tester.pumpAndSettle();

      expect(progressOf(tester).value, closeTo(0.9, 0.001));
      expect(progressOf(tester).color, AppPalette.dark.creditDanger);
    });
    testWidgets('uses plain danger red without glow effects', (tester) async {
      await tester.pumpWidget(buildCard(summaryFor(4500000, 5000000)));
      await tester.pumpAndSettle();

      expect(progressOf(tester).color, AppPalette.light.creditDanger);
      expect(
        find.byKey(const ValueKey('credit-utilization-glow')),
        findsNothing,
      );
      final percent = tester.widget<Text>(find.text('90% used'));
      expect(percent.style?.color, AppPalette.light.creditDanger);
      expect(percent.style?.shadows, isNull);

      await tester.pumpWidget(buildCard(summaryFor(6000000, 5000000)));
      await tester.pumpAndSettle();

      final overLimit = tester.widget<Text>(
        find.text(FinanceStrings.overLimit),
      );
      expect(overLimit.style?.color, AppPalette.light.creditDanger);
      expect(overLimit.style?.shadows, isNull);
      final negativeAvailable = tester.widget<Text>(find.text('-₹10k'));
      expect(negativeAvailable.style?.color, AppPalette.light.creditDanger);
      expect(negativeAvailable.style?.shadows, isNull);
    });

    test('uses theme-tuned warning and danger colors', () {
      expect(AppPalette.light.warning, isNot(AppPalette.dark.warning));
      expect(
        AppPalette.light.warning.computeLuminance(),
        lessThan(AppPalette.dark.warning.computeLuminance()),
      );
      expect(
        AppPalette.light.creditDanger,
        isNot(AppPalette.dark.creditDanger),
      );
    });
  });

  group('WalletSummaryCard selected currency only', () {
    final inr = Currency.fromCode('INR');

    WalletSummary summaryWithCurrencies(
      Map<String, int> currencies, {
      int? activeCount,
      int? totalCount,
      Map<String, int> liabilities = const <String, int>{},
      Map<String, int> limits = const <String, int>{},
    }) => WalletSummary(
      activeCount: activeCount ?? currencies.length,
      totalCount: totalCount ?? currencies.length,
      assetTotalsByCurrency: currencies,
      liabilityOutstandingByCurrency: liabilities,
      creditLimitByCurrency: limits,
    );

    Widget buildCard(WalletSummary summary, {Currency? selected}) =>
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WalletSummaryCard(
                summary: summary,
                selectedCurrency: selected,
              ),
            ),
          ),
        );

    testWidgets(
      'shows active wallet count beside total balance with smaller text',
      (tester) async {
        final summary = summaryWithCurrencies(
          const {'INR': 1000000},
          activeCount: 8,
          totalCount: 9,
        );

        await tester.pumpWidget(buildCard(summary, selected: inr));
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.totalBalance), findsOneWidget);
        expect(find.text('₹10k'), findsOneWidget);
        expect(find.text(WalletStrings.walletsActive), findsOneWidget);
        expect(find.text('8/9'), findsOneWidget);
        expect(find.textContaining('of 9'), findsNothing);

        final totalBalanceTitle = tester.widget<Text>(
          find.text(AppStrings.totalBalance),
        );
        final walletsActiveTitle = tester.widget<Text>(
          find.text(WalletStrings.walletsActive),
        );
        final balanceText = tester.widget<Text>(find.text('₹10k'));
        final activeCountText = tester.widget<Text>(find.text('8/9'));
        expect(
          walletsActiveTitle.style?.fontSize,
          totalBalanceTitle.style?.fontSize,
        );
        expect(
          activeCountText.style?.fontSize,
          lessThan(balanceText.style!.fontSize!),
        );

        final balanceRect = tester.getRect(find.text('₹10k'));
        final activeCountRect = tester.getRect(find.text('8/9'));
        final walletsActiveRect = tester.getRect(
          find.text(WalletStrings.walletsActive),
        );
        expect(activeCountRect.left, greaterThan(balanceRect.right));
        expect(activeCountRect.top, lessThan(balanceRect.bottom));
        expect(activeCountRect.bottom, greaterThan(balanceRect.top));
        expect(walletsActiveRect.top, greaterThan(activeCountRect.bottom));
        expect(walletsActiveRect.right, closeTo(activeCountRect.right, 0.01));
      },
    );

    testWidgets(
      'shows only the selected currency and drops the old currency list',
      (tester) async {
        final summary = summaryWithCurrencies(
          const {'INR': 1000000, 'USD': 100000, 'EUR': 200000, 'GBP': 300000},
          liabilities: const {'INR': 500000},
          limits: const {'INR': 2000000},
        );

        await tester.pumpWidget(buildCard(summary, selected: inr));
        await tester.pumpAndSettle();

        expect(find.text('₹10k'), findsOneWidget);
        expect(find.text('USD'), findsNothing);
        expect(find.text(r'$1k'), findsNothing);
        expect(find.text('EUR'), findsNothing);
        expect(find.text('€2k'), findsNothing);
        expect(find.text('GBP'), findsNothing);
        expect(find.text('£3k'), findsNothing);
        expect(find.text('View All'), findsNothing);
        expect(find.text('View Less'), findsNothing);
        expect(
          find.byKey(const ValueKey('wallet-summary-currency-list')),
          findsNothing,
        );
      },
    );

    testWidgets('shows credit card details for the selected currency only', (
      tester,
    ) async {
      final summary = summaryWithCurrencies(
        const {'INR': 1000000, 'USD': 100000},
        liabilities: const {'INR': 1500000, 'USD': 500000},
        limits: const {'INR': 5000000, 'USD': 1000000},
      );

      await tester.pumpWidget(buildCard(summary, selected: inr));
      await tester.pumpAndSettle();

      expect(find.text(FinanceStrings.availableCredit), findsOneWidget);
      expect(find.text('₹35k'), findsOneWidget);
      expect(find.text('30% used'), findsOneWidget);
      expect(find.text('Outstanding ₹15k'), findsOneWidget);
      expect(find.text('Limit ₹50k'), findsOneWidget);
      expect(find.text(r'$5k'), findsNothing);
      expect(find.text(r'$10k'), findsNothing);
      expect(find.text('50% used'), findsNothing);
      expect(find.text(r'Outstanding $5k'), findsNothing);
    });

    testWidgets('shows a neutral total when no settings currency is selected', (
      tester,
    ) async {
      final summary = summaryWithCurrencies(const {
        'INR': 1000000,
        'USD': 100000,
      });

      await tester.pumpWidget(buildCard(summary));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.noValue), findsOneWidget);
      expect(find.text('INR'), findsNothing);
      expect(find.text('USD'), findsNothing);
      expect(find.text(r'$1k'), findsNothing);
      expect(find.text('View All'), findsNothing);
    });
  });

  group('WalletSummaryCard gradient header', () {
    final inr = Currency.fromCode('INR');
    const summary = WalletSummary(
      activeCount: 2,
      totalCount: 3,
      assetTotalsByCurrency: {'INR': 1000000, 'USD': 100000},
      liabilityOutstandingByCurrency: {'INR': 1500000},
      creditLimitByCurrency: {'INR': 5000000},
    );

    double contrastRatio(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    final themes = <String, (ThemeData, AppPalette)>{
      'light': (AppTheme.light, AppPalette.light),
      'dark': (AppTheme.dark, AppPalette.dark),
    };

    for (final entry in themes.entries) {
      testWidgets(
        'keeps the gradient on the header with readable tokens in ${entry.key} theme',
        (tester) async {
          final (theme, palette) = entry.value;
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: WalletSummaryCard(
                    summary: summary,
                    selectedCurrency: inr,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final gradientBoxes = find.descendant(
            of: find.byType(WalletSummaryCard),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).gradient != null,
            ),
          );
          expect(gradientBoxes, findsOneWidget);
          final gradient =
              (tester.widget<DecoratedBox>(gradientBoxes).decoration
                          as BoxDecoration)
                      .gradient!
                  as LinearGradient;
          expect(gradient.begin, Alignment.topLeft);
          expect(gradient.end, Alignment.bottomRight);
          expect(gradient.colors, [palette.gradientStart, palette.gradientEnd]);

          final cardRect = tester.getRect(find.byType(WalletSummaryCard));
          final headerRect = tester.getRect(gradientBoxes);
          final summaryCard = tester.widget<AppCard>(
            find.descendant(
              of: find.byType(WalletSummaryCard),
              matching: find.byType(AppCard),
            ),
          );
          expect(summaryCard.border, isNull);
          expect(
            summaryCard.borderRadiusGeometry,
            BorderRadius.circular(AppDim.rM),
          );
          expect(headerRect.top, closeTo(cardRect.top, 0.01));
          expect(headerRect.left, closeTo(cardRect.left, 0.01));
          expect(headerRect.right, closeTo(cardRect.right, 0.01));
          expect(headerRect.bottom, lessThan(cardRect.bottom));

          final totalLabel = tester.widget<Text>(
            find.text(AppStrings.totalBalance),
          );
          final balance = tester.widget<Text>(find.text('₹10k'));
          final activeCount = tester.widget<Text>(
            find.text(WalletStrings.walletActivityCount(2, 3)),
          );
          final activeLabel = tester.widget<Text>(
            find.text(WalletStrings.walletsActive),
          );
          expect(totalLabel.style?.color, palette.onGradientMuted);
          expect(balance.style?.color, palette.onGradient);
          expect(activeCount.style?.color, palette.onGradient);
          expect(activeLabel.style?.color, palette.onGradientMuted);

          for (final text in [totalLabel, balance, activeCount, activeLabel]) {
            final color = text.style!.color!;
            expect(
              contrastRatio(color, palette.gradientStart),
              greaterThanOrEqualTo(4.5),
            );
            expect(
              contrastRatio(color, palette.gradientEnd),
              greaterThanOrEqualTo(4.5),
            );
          }

          final availableLabel = tester.widget<Text>(
            find.text(FinanceStrings.availableCredit),
          );
          final availableValue = tester.widget<Text>(find.text('₹35k'));
          final usedLabel = tester.widget<Text>(find.text('30% used'));
          final outstandingRow = tester.widget<Text>(
            find.text('Outstanding ₹15k'),
          );
          final limitRow = tester.widget<Text>(find.text('Limit ₹50k'));
          expect(availableLabel.style?.color, palette.textSecondary);
          expect(availableValue.style?.color, palette.textPrimary);
          expect(usedLabel.style?.color, palette.success);
          expect(outstandingRow.style?.color, palette.textSecondary);
          expect(limitRow.style?.color, palette.textSecondary);
        },
      );
    }
  });

  group('WalletListTile credit utilization', () {
    Widget buildTile(
      Wallet wallet,
      WalletBalance balance, {
      ThemeData? theme,
    }) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: WalletListTile(wallet: wallet, balance: balance, onTap: () {}),
        ),
      ),
    );

    LinearProgressIndicator progressOf(WidgetTester tester) =>
        tester.widget<LinearProgressIndicator>(
          find.descendant(
            of: find.byType(WalletListTile),
            matching: find.byType(LinearProgressIndicator),
          ),
        );

    testWidgets('matches the summary calculation, colors and percentage', (
      tester,
    ) async {
      final creditNew = Wallet(
        id: 'credit-new',
        name: 'Credit New',
        type: WalletType.creditCard,
        creditLimit: 700000,
        currencyCode: 'INR',
      );
      const creditNewBalance = WalletBalance(
        walletId: 'credit-new',
        name: 'Credit New',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: true,
        creditLimit: 700000,
        liabilityBalance: 900000,
      );

      await tester.pumpWidget(buildTile(creditNew, creditNewBalance));
      await tester.pumpAndSettle();

      final tile = find.byType(WalletListTile);
      expect(
        find.descendant(
          of: tile,
          matching: find.text(FinanceStrings.availableCredit),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text(FinanceStrings.overLimit),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('-₹2k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('Outstanding ₹9k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('Limit ₹7k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.text('128.57% used')),
        findsOneWidget,
      );
      expect(progressOf(tester).value, 1.0);
      expect(progressOf(tester).color, AppPalette.light.creditDanger);

      final t3 = Wallet(
        id: 't3',
        name: 'T3',
        type: WalletType.creditCard,
        creditLimit: 600000,
        currencyCode: 'INR',
      );
      const t3Balance = WalletBalance(
        walletId: 't3',
        name: 'T3',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: true,
        creditLimit: 600000,
        liabilityBalance: 239000,
      );

      await tester.pumpWidget(buildTile(t3, t3Balance));
      await tester.pumpAndSettle();

      final t3Tile = find.byType(WalletListTile);
      final usedLabel = find.descendant(
        of: t3Tile,
        matching: find.text('39.83% used'),
      );
      expect(usedLabel, findsOneWidget);
      expect(
        tester.widget<Text>(usedLabel).style?.color,
        AppPalette.light.success,
      );
      expect(
        find.descendant(
          of: t3Tile,
          matching: find.text(FinanceStrings.overLimit),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: t3Tile, matching: find.text('₹3.61k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: t3Tile, matching: find.text('Outstanding ₹2.39k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: t3Tile, matching: find.text('Limit ₹6k')),
        findsOneWidget,
      );
      expect(progressOf(tester).value, closeTo(0.3983, 0.0001));
      expect(progressOf(tester).color, AppPalette.light.successBar);
    });

    testWidgets('formats shared utilization labels without clamping', (
      tester,
    ) async {
      expect(formatCreditUtilizationPercent(0), '0%');
      expect(formatCreditUtilizationPercent(70), '70%');
      expect(formatCreditUtilizationPercent(-20), '-20%');
      expect(formatCreditUtilizationPercent(12.3846), '12.38%');
      expect(formatCreditUtilizationPercent(100.4), '100.4%');
      expect(isCreditUtilizationOverLimit(100), isFalse);
      expect(isCreditUtilizationOverLimit(100.4), isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      expect(creditUtilizationColor(context, 50), AppPalette.light.success);
      expect(creditUtilizationColor(context, 80), AppPalette.light.warning);
      expect(
        creditUtilizationColor(context, 100),
        AppPalette.light.creditDanger,
      );
      expect(
        creditUtilizationColor(context, 128.57),
        AppPalette.light.creditDanger,
      );
    });

    testWidgets(
      'renders active cash and credit cards with the new layout and symbols',
      (tester) async {
        final cash = Wallet(
          id: 'cash',
          name: 'Cash',
          type: WalletType.cash,
          currencyCode: 'INR',
        );
        const cashBalance = WalletBalance(
          walletId: 'cash',
          name: 'Cash',
          type: WalletType.cash,
          currencyCode: 'INR',
          includeInTotal: true,
          isActive: true,
          isLiability: false,
          assetBalance: 100000,
        );
        final credit = Wallet(
          id: 'credit',
          name: 'Card',
          type: WalletType.creditCard,
          creditLimit: 1000000,
          currencyCode: 'INR',
        );
        const creditBalance = WalletBalance(
          walletId: 'credit',
          name: 'Card',
          type: WalletType.creditCard,
          currencyCode: 'INR',
          includeInTotal: true,
          isActive: true,
          isLiability: true,
          creditLimit: 1000000,
          liabilityBalance: 100000,
        );

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    WalletListTile(
                      wallet: cash,
                      balance: cashBalance,
                      onTap: () {},
                      onAction: (_) {},
                    ),
                    WalletListTile(
                      wallet: credit,
                      balance: creditBalance,
                      onTap: () {},
                      onAction: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tiles = find.byType(WalletListTile);
        expect(tiles, findsNWidgets(2));
        final cashTile = tiles.at(0);
        final creditTile = tiles.at(1);
        const light = AppPalette.light;

        for (final tile in [cashTile, creditTile]) {
          final card = tester.widget<AppCard>(
            find.descendant(of: tile, matching: find.byType(AppCard)),
          );
          expect(card.color, light.walletCard);
          expect(card.border, isNull);
          expect(card.boxShadow, light.walletCardShadow);
          expect(card.boxShadow, isNotEmpty);
          expect(card.borderRadiusGeometry, BorderRadius.circular(AppDim.rM));
          expect(card.padding, AppInsets.allM);

          expect(
            find.descendant(
              of: tile,
              matching: find.byIcon(Icons.more_vert_rounded),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(of: tile, matching: find.byType(Opacity)),
            findsNothing,
          );

          final active = find.descendant(
            of: tile,
            matching: find.text(FinanceStrings.active),
          );
          expect(active, findsOneWidget);
          expect(tester.widget<Text>(active).style?.color, light.success);
          expect(
            find.descendant(
              of: tile,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.constraints?.maxWidth == AppDim.xs15 &&
                    widget.constraints?.maxHeight == AppDim.xs15 &&
                    (widget.decoration as BoxDecoration?)?.color ==
                        light.success &&
                    (widget.decoration as BoxDecoration?)?.shape ==
                        BoxShape.circle,
              ),
            ),
            findsOneWidget,
          );
        }

        // Cash / bank card: header carries the balance without a label.
        final cashIcon = tester.widget<AppIconBadge>(
          find.descendant(of: cashTile, matching: find.byType(AppIconBadge)),
        );
        expect(cashIcon.size, AppDim.cardIconSize);
        expect(cashIcon.color, walletColorFor(cash));
        expect(cashIcon.background, light.walletIconTint(walletColorFor(cash)));

        final cashName = tester.widget<Text>(
          find.descendant(of: cashTile, matching: find.text('Cash')),
        );
        expect(cashName.style?.color, light.textPrimary);
        expect(cashName.style?.fontWeight, FontWeight.w500);
        expect(cashName.style?.fontSize, AppTextStyle.s.fontSize);
        expect(cashName.maxLines, 1);
        expect(cashName.overflow, TextOverflow.ellipsis);

        final cashMeta = tester.widget<Text>(
          find.descendant(of: cashTile, matching: find.text('Cash · INR')),
        );
        expect(cashMeta.style?.color, light.textSecondary);
        expect(cashMeta.style?.fontSize, AppTextStyle.xxs.fontSize);

        final cashAmountFinder = find.descendant(
          of: cashTile,
          matching: find.text('₹1k'),
        );
        final cashAmount = tester.widget<Text>(cashAmountFinder);
        expect(cashAmount.style?.color, light.textPrimary);
        expect(cashAmount.style?.fontSize, AppTextStyle.amountMedium.fontSize);
        expect(cashAmount.style?.fontWeight, FontWeight.w700);
        expect(
          find.descendant(of: cashTile, matching: find.text('balance')),
          findsNothing,
        );
        // Balance is vertically centered with the icon, right of the name.
        final cashIconFinder = find.descendant(
          of: cashTile,
          matching: find.byType(AppIconBadge),
        );
        expect(
          tester.getCenter(cashAmountFinder).dy,
          closeTo(tester.getCenter(cashIconFinder).dy, 0.5),
        );
        expect(
          find.descendant(
            of: cashTile,
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNothing,
        );

        // Credit card: available amount, used bar, outstanding and limit rows.
        final creditMeta = find.descendant(
          of: creditTile,
          matching: find.text('Credit card · INR'),
        );
        expect(creditMeta, findsOneWidget);
        expect(
          tester.widget<Text>(creditMeta).style?.fontSize,
          AppTextStyle.xxs.fontSize,
        );

        final used = tester.widget<Text>(
          find.descendant(of: creditTile, matching: find.text('10% used')),
        );
        expect(used.style?.color, light.success);
        expect(
          find.descendant(
            of: creditTile,
            matching: find.text(FinanceStrings.availableCredit),
          ),
          findsOneWidget,
        );
        final available = tester.widget<Text>(
          find.descendant(of: creditTile, matching: find.text('₹9k')),
        );
        expect(available.style?.fontSize, AppTextStyle.numericAmount.fontSize);
        expect(available.style?.fontWeight, FontWeight.w700);
        expect(available.style?.color, light.textPrimary);

        final progress = progressOf(tester);
        expect(progress.value, closeTo(0.1, 0.001));
        expect(progress.color, light.successBar);
        expect(progress.backgroundColor, light.progressTrack);
        expect(progress.minHeight, AppDim.progressBarHeight);
        expect(progress.borderRadius, BorderRadius.circular(AppDim.rFull));

        final outstandingText = tester.widget<Text>(
          find.descendant(
            of: creditTile,
            matching: find.text('Outstanding ₹1k'),
          ),
        );
        final outstandingSpans = (outstandingText.textSpan! as TextSpan)
            .children!
            .cast<TextSpan>();
        expect(outstandingSpans.last.style?.color, light.warning);
        expect(outstandingSpans.first.style?.color, light.textSecondary);
        final limitText = tester.widget<Text>(
          find.descendant(of: creditTile, matching: find.text('Limit ₹10k')),
        );
        final limitSpans = (limitText.textSpan! as TextSpan).children!
            .cast<TextSpan>();
        expect(limitSpans.last.style?.color, light.textPrimary);
        expect(limitSpans.first.style?.color, light.textSecondary);

        // Outstanding hugs the left edge and Limit hugs the right edge.
        final creditCardRect = tester.getRect(
          find.descendant(of: creditTile, matching: find.byType(AppCard)),
        );
        final outstandingFinder = find.descendant(
          of: creditTile,
          matching: find.text('Outstanding ₹1k'),
        );
        final limitFinder = find.descendant(
          of: creditTile,
          matching: find.text('Limit ₹10k'),
        );
        expect(
          tester.getBottomLeft(outstandingFinder).dx,
          closeTo(creditCardRect.left + AppDim.m, 0.5),
        );
        expect(
          tester.getBottomRight(limitFinder).dx,
          closeTo(creditCardRect.right - AppDim.m, 0.5),
        );
      },
    );

    testWidgets('uses used-credit thresholds and over-limit full red bar', (
      tester,
    ) async {
      final wallet = Wallet(
        id: 'card',
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 100000,
        currencyCode: 'INR',
      );
      final cases = <({int outstanding, String label, Color color, Color bar})>[
        (
          outstanding: 50000,
          label: '50% used',
          color: AppPalette.light.success,
          bar: AppPalette.light.successBar,
        ),
        (
          outstanding: 50100,
          label: '50.1% used',
          color: AppPalette.light.warning,
          bar: AppPalette.light.warningBar,
        ),
        (
          outstanding: 80000,
          label: '80% used',
          color: AppPalette.light.warning,
          bar: AppPalette.light.warningBar,
        ),
        (
          outstanding: 80100,
          label: '80.1% used',
          color: AppPalette.light.creditDanger,
          bar: AppPalette.light.creditDanger,
        ),
        (
          outstanding: 100000,
          label: '100% used',
          color: AppPalette.light.creditDanger,
          bar: AppPalette.light.creditDanger,
        ),
      ];

      for (final entry in cases) {
        final balance = WalletBalance(
          walletId: wallet.id,
          name: wallet.name,
          type: wallet.type,
          currencyCode: wallet.currencyCode,
          includeInTotal: true,
          isActive: true,
          isLiability: true,
          creditLimit: wallet.creditLimit,
          liabilityBalance: entry.outstanding,
        );
        await tester.pumpWidget(buildTile(wallet, balance));
        await tester.pumpAndSettle();

        final label = find.text(entry.label);
        expect(label, findsOneWidget);
        expect(tester.widget<Text>(label).style?.color, entry.color);
        expect(
          progressOf(tester).value,
          closeTo(entry.outstanding / 100000, 0.001),
        );
        expect(progressOf(tester).color, entry.bar);
      }

      const overBalance = WalletBalance(
        walletId: 'card',
        name: 'Card',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: true,
        creditLimit: 100000,
        liabilityBalance: 120000,
      );
      await tester.pumpWidget(buildTile(wallet, overBalance));
      await tester.pumpAndSettle();

      final overLimit = find.text(FinanceStrings.overLimit);
      expect(overLimit, findsOneWidget);
      expect(
        tester.widget<Text>(overLimit).style?.color,
        AppPalette.light.creditDanger,
      );
      expect(progressOf(tester).value, 1.0);
      expect(progressOf(tester).color, AppPalette.light.creditDanger);
    });

    testWidgets('inactive cards keep active surface and grey only status', (
      tester,
    ) async {
      final cash = Wallet(
        id: 'cash',
        name: 'Old Cash',
        type: WalletType.cash,
        currencyCode: 'INR',
        isActive: false,
      );
      const cashBalance = WalletBalance(
        walletId: 'cash',
        name: 'Old Cash',
        type: WalletType.cash,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: false,
        isLiability: false,
        assetBalance: -100000,
      );
      final credit = Wallet(
        id: 'credit',
        name: 'Old Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        currencyCode: 'INR',
        isActive: false,
      );
      const creditBalance = WalletBalance(
        walletId: 'credit',
        name: 'Old Card',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: false,
        isLiability: true,
        creditLimit: 1000000,
        liabilityBalance: 600000,
      );

      for (final (theme, palette) in [
        (AppTheme.light, AppPalette.light),
        (AppTheme.dark, AppPalette.dark),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    WalletListTile(
                      wallet: cash,
                      balance: cashBalance,
                      onTap: () {},
                      onAction: (_) {},
                    ),
                    WalletListTile(
                      wallet: credit,
                      balance: creditBalance,
                      onTap: () {},
                      onAction: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tiles = find.byType(WalletListTile);
        final cashTile = tiles.at(0);
        final creditTile = tiles.at(1);

        for (final tile in [cashTile, creditTile]) {
          final card = tester.widget<AppCard>(
            find.descendant(of: tile, matching: find.byType(AppCard)),
          );
          expect(card.color, palette.walletCard);
          expect(card.border, isNull);
          expect(card.boxShadow, palette.walletCardShadow);
          expect(
            find.descendant(of: tile, matching: find.byType(Opacity)),
            findsNothing,
          );
          expect(
            find.descendant(
              of: tile,
              matching: find.text(FinanceStrings.active),
            ),
            findsNothing,
          );
          final inactive = find.descendant(
            of: tile,
            matching: find.text(FinanceStrings.inactive),
          );
          expect(inactive, findsOneWidget);
          expect(
            tester.widget<Text>(inactive).style?.color,
            palette.walletInactivePillText,
          );
          final pill = tester.widget<Container>(
            find.ancestor(of: inactive, matching: find.byType(Container)).first,
          );
          expect(
            (pill.decoration! as BoxDecoration).color,
            palette.walletInactivePillBackground,
          );
        }

        for (final name in ['Old Cash', 'Old Card']) {
          final nameFinder = find.descendant(
            of: tiles,
            matching: find.text(name),
          );
          expect(
            tester.widget<Text>(nameFinder).style?.color,
            palette.textPrimary,
          );
        }
        for (final meta in ['Cash · INR', 'Credit card · INR']) {
          final metaFinder = find.descendant(
            of: tiles,
            matching: find.text(meta),
          );
          expect(
            tester.widget<Text>(metaFinder).style?.color,
            palette.textSecondary,
          );
        }

        final cashIcon = tester.widget<AppIconBadge>(
          find.descendant(of: cashTile, matching: find.byType(AppIconBadge)),
        );
        expect(cashIcon.color, palette.walletInactiveIcon);
        expect(cashIcon.background, palette.walletInactiveTile);

        // Negative cash uses normal text color instead of red.
        final cashAmount = tester.widget<Text>(
          find.descendant(of: cashTile, matching: find.text('-₹1k')),
        );
        expect(cashAmount.style?.color, palette.textPrimary);
        expect(
          find.descendant(of: cashTile, matching: find.text('balance')),
          findsNothing,
        );

        // 60% used is normally amber but stays grey on inactive cards.
        final used = tester.widget<Text>(
          find.descendant(of: creditTile, matching: find.text('60% used')),
        );
        expect(used.style?.color, palette.walletInactiveIcon);
        final progress = progressOf(tester);
        expect(progress.value, closeTo(0.6, 0.001));
        expect(progress.color, palette.walletInactiveBar);
        expect(progress.backgroundColor, palette.walletInactiveTile);

        for (final amountText in ['₹4k']) {
          expect(
            tester
                .widget<Text>(
                  find.descendant(
                    of: creditTile,
                    matching: find.text(amountText),
                  ),
                )
                .style
                ?.color,
            palette.textPrimary,
          );
        }
        final outstanding = tester.widget<Text>(
          find.descendant(
            of: creditTile,
            matching: find.text('Outstanding ₹6k'),
          ),
        );
        final outstandingSpans = (outstanding.textSpan! as TextSpan).children!
            .cast<TextSpan>();
        expect(outstandingSpans.last.style?.color, palette.textPrimary);
        expect(outstandingSpans.first.style?.color, palette.textSecondary);
        final limit = tester.widget<Text>(
          find.descendant(of: creditTile, matching: find.text('Limit ₹10k')),
        );
        final limitSpans = (limit.textSpan! as TextSpan).children!
            .cast<TextSpan>();
        expect(limitSpans.last.style?.color, palette.textPrimary);
        expect(limitSpans.first.style?.color, palette.textSecondary);
      }
    });

    testWidgets('dark active card has dark surface with no shadow', (
      tester,
    ) async {
      final cash = Wallet(
        id: 'cash',
        name: 'Cash',
        type: WalletType.cash,
        currencyCode: 'INR',
      );
      const cashBalance = WalletBalance(
        walletId: 'cash',
        name: 'Cash',
        type: WalletType.cash,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: false,
        assetBalance: 100000,
      );
      final credit = Wallet(
        id: 'credit',
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        currencyCode: 'INR',
      );
      const creditBalance = WalletBalance(
        walletId: 'credit',
        name: 'Card',
        type: WalletType.creditCard,
        currencyCode: 'INR',
        includeInTotal: true,
        isActive: true,
        isLiability: true,
        creditLimit: 1000000,
        liabilityBalance: 600000,
      );

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  WalletListTile(
                    wallet: cash,
                    balance: cashBalance,
                    onTap: () {},
                  ),
                  WalletListTile(
                    wallet: credit,
                    balance: creditBalance,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const dark = AppPalette.dark;
      final tiles = find.byType(WalletListTile);
      for (final tile in [tiles.at(0), tiles.at(1)]) {
        final card = tester.widget<AppCard>(
          find.descendant(of: tile, matching: find.byType(AppCard)),
        );
        expect(card.color, const Color(0xFF17171B));
        expect(card.color, dark.walletCard);
        expect(card.boxShadow, isEmpty);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: tile,
                  matching: find.text(FinanceStrings.active),
                ),
              )
              .style
              ?.color,
          dark.success,
        );
      }

      final creditTile = tiles.at(1);
      final used = tester.widget<Text>(
        find.descendant(of: creditTile, matching: find.text('60% used')),
      );
      expect(used.style?.color, dark.warning);
      expect(progressOf(tester).color, dark.warningBar);
      final outstanding = tester.widget<Text>(
        find.descendant(of: creditTile, matching: find.text('Outstanding ₹6k')),
      );
      final spans = (outstanding.textSpan! as TextSpan).children!
          .cast<TextSpan>();
      expect(spans.last.style?.color, dark.warning);
    });
  });

  group('Wallet details redesign tokens', () {
    test('updates warning tokens without changing the amber wallet color', () {
      expect(AppPalette.light.warning, const Color(0xFFC2410C));
      expect(AppPalette.light.warningBar, const Color(0xFFEA580C));
      expect(AppPalette.dark.warning, const Color(0xFFFBBF24));
      expect(AppPalette.dark.warningBar, const Color(0xFFFBBF24));
      expect(AppColors.amberWallet, const Color(0xFFD97706));
      expect(
        AppColors.walletDisplayColors['#F59E0B']!.light,
        const Color(0xFFD97706),
      );
      const extraWalletColors = <String, (Color, Color)>{
        '#3B82F6': (Color(0xFF2563EB), Color(0xFF60A5FA)),
        '#A855F7': (Color(0xFF9333EA), Color(0xFFC084FC)),
        '#84CC16': (Color(0xFF4D7C0F), Color(0xFFA3E635)),
        '#A1714F': (Color(0xFF8D5A3B), Color(0xFFD6A37E)),
      };
      for (final entry in extraWalletColors.entries) {
        expect(AppColors.walletDisplayColors[entry.key]!.light, entry.value.$1);
        expect(AppColors.walletDisplayColors[entry.key]!.dark, entry.value.$2);
      }
      expect(AppPalette.light.success, const Color(0xFF047857));
      expect(AppPalette.light.successBar, const Color(0xFF059669));
      expect(AppPalette.dark.success, const Color(0xFF34D399));
      expect(AppPalette.light.error, const Color(0xFFE11D48));
      expect(AppPalette.dark.error, const Color(0xFFFB7185));
      expect(AppPalette.light.info, const Color(0xFF0369A1));
      expect(AppPalette.dark.info, const Color(0xFF38BDF8));
      expect(AppPalette.light.walletCard, const Color(0xFFFFFFFF));
      expect(AppPalette.dark.walletCard, const Color(0xFF17171B));
      expect(AppPalette.light.walletCardShadow, isNotEmpty);
      expect(AppPalette.dark.walletCardShadow, isEmpty);
      expect(AppPalette.light.summaryTransferOut, const Color(0xFFEA580C));
      expect(AppPalette.dark.summaryTransferOut, const Color(0xFFFB923C));
      expect(AppPalette.alphaFinancialTile, 0.07);
      expect(AppPalette.alphaFinancialTileIcon, 0.15);
      expect(AppColors.darkFinancialTile, const Color(0xFF222228));
      expect(
        AppPalette.light.financialTileBackground(AppPalette.light.success),
        AppPalette.light.success.withValues(alpha: 0.07),
      );
      expect(
        AppPalette.light.financialTileBackground(AppPalette.light.error),
        AppPalette.light.error.withValues(alpha: 0.07),
      );
      expect(
        AppPalette.dark.financialTileBackground(AppPalette.dark.success),
        AppColors.darkFinancialTile,
      );
      expect(
        AppPalette.dark.financialTileBackground(
          AppPalette.dark.summaryTransferOut,
        ),
        AppColors.darkFinancialTile,
      );
      expect(AppPalette.light.gradientActionBackground, AppColors.white);
      expect(AppPalette.dark.gradientActionBackground, AppColors.white);
      expect(AppPalette.light.gradientActionForeground, AppColors.white);
      expect(AppPalette.dark.gradientActionForeground, AppColors.white);
      expect(
        AppPalette.light.gradientActionMutedBackground,
        AppColors.white.withValues(alpha: 0.2),
      );
      expect(
        AppPalette.dark.gradientActionMutedBackground,
        AppColors.white.withValues(alpha: 0.2),
      );
      expect(
        AppPalette.light.gradientActionDisabledForeground,
        AppColors.white.withValues(alpha: 0.5),
      );
      expect(
        AppPalette.dark.gradientActionDisabledForeground,
        AppColors.white.withValues(alpha: 0.5),
      );
      expect(
        AppPalette.light.walletActivateForeground,
        const Color(0xFF374151),
      );
      expect(AppPalette.dark.walletActivateForeground, const Color(0xFF374151));
      expect(
        AppPalette.light.walletDescriptionBackground,
        const Color(0xFFF6F6FB),
      );
      expect(
        AppPalette.dark.walletDescriptionBackground,
        const Color(0xFF222228),
      );
      expect(
        AppPalette.light.mutedFieldBackground,
        isNot(AppPalette.light.surfaceVariant),
      );
      expect(
        AppPalette.dark.mutedFieldBackground,
        isNot(AppPalette.dark.surfaceVariant),
      );
    });

    test('maps each saved wallet color to its header gradient', () {
      const expected = <String, (Color, Color)>{
        '#6254E8': (Color(0xFF6254E8), Color(0xFF4A3DC0)),
        '#16A34A': (Color(0xFF15803D), Color(0xFF166534)),
        '#F59E0B': (Color(0xFFC2410C), Color(0xFF9A3412)),
        '#EF4444': (Color(0xFFDC2626), Color(0xFFB91C1C)),
        '#0EA5E9': (Color(0xFF0369A1), Color(0xFF075985)),
        '#14B8A6': (Color(0xFF0F766E), Color(0xFF115E59)),
        '#EC4899': (Color(0xFFDB2777), Color(0xFFBE185D)),
        '#64748B': (Color(0xFF475569), Color(0xFF334155)),
        '#3B82F6': (Color(0xFF2563EB), Color(0xFF1D4ED8)),
        '#A855F7': (Color(0xFF9333EA), Color(0xFF7E22CE)),
        '#84CC16': (Color(0xFF4D7C0F), Color(0xFF3F6212)),
        '#A1714F': (Color(0xFF8D5A3B), Color(0xFF6B4226)),
      };

      for (final entry in expected.entries) {
        final wallet = Wallet(
          id: 'w',
          name: 'Wallet',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: entry.key,
        );
        final gradient = walletGradientFor(wallet);
        expect(gradient.start, entry.value.$1, reason: entry.key);
        expect(gradient.end, entry.value.$2, reason: entry.key);

        final inactive = walletGradientFor(wallet, inactive: true);
        expect(inactive.start, const Color(0xFF6E6E7E));
        expect(inactive.end, const Color(0xFF55555F));
      }
    });

    test(
      'formats detail amounts as whole units while preserving real cents',
      () {
        final inr = Wallet(
          id: 'inr',
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
        );
        final usd = Wallet(
          id: 'usd',
          name: 'Dollar',
          type: WalletType.cash,
          currencyCode: 'USD',
        );
        final gbp = Wallet(
          id: 'gbp',
          name: 'Pound',
          type: WalletType.cash,
          currencyCode: 'GBP',
        );

        expect(formatWalletDetailAmount(inr, 0), '₹0');
        expect(formatWalletDetailAmount(usd, 0), r'$0');
        expect(formatWalletDetailAmount(inr, 50000), '₹500');
        expect(formatWalletDetailAmount(usd, 50000), r'$500');
        expect(formatWalletDetailAmount(gbp, 50000), '£500');
        expect(formatWalletDetailAmount(gbp, 50050), '£500.50');
        expect(formatWalletDetailAmount(inr, 50050), '₹500.50');
        expect(formatWalletDetailAmount(inr, 500000), '₹5k');
      },
    );
  });
}
