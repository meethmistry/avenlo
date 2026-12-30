import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_summary.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_currency_selector.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

void main() {
  const inr = Currency('INR', 'Indian Rupee', '₹', locale: 'en_IN');
  const usd = Currency.usd;

  Wallet wallet({
    required String name,
    required WalletType type,
    required String currencyCode,
    String? color,
    bool isActive = true,
    int openingBalance = 0,
  }) => Wallet(
    name: name,
    type: type,
    currencyCode: currencyCode,
    color: color,
    isActive: isActive,
    openingBalance: openingBalance,
  );

  WalletBalance balanceFor(Wallet wallet, int balance) => WalletBalance(
    walletId: wallet.id,
    name: wallet.name,
    type: wallet.type,
    currencyCode: wallet.currencyCode,
    includeInTotal: wallet.includeInTotal,
    isActive: wallet.isActive,
    isLiability: wallet.isCreditCard,
    assetBalance: wallet.isCreditCard ? null : balance,
    liabilityBalance: wallet.isCreditCard ? balance : null,
  );

  WalletCurrencyVisual visualFor(
    List<Wallet> wallets,
    String code, {
    bool isDark = false,
    Map<String, WalletBalance> balances = const <String, WalletBalance>{},
  }) => walletCurrencyVisuals(
    summary: WalletSummary(
      assetTotalsByCurrency: {
        for (final wallet in wallets) wallet.currencyCode: 100000,
      },
    ),
    wallets: wallets,
    balances: balances,
    currency: Currency.fromCode(code),
    isDark: isDark,
    fallback: AppColors.white,
  ).firstWhere((visual) => visual.code == code);

  Widget buildSelector({
    required WalletSummary summary,
    required Currency selected,
    List<Wallet> wallets = const <Wallet>[],
    Map<String, WalletBalance> balances = const <String, WalletBalance>{},
    ThemeData? theme,
    VoidCallback? onTap,
    double? width,
  }) {
    final selector = WalletSummaryCard(
      summary: summary,
      selectedCurrency: selected,
      wallets: wallets,
      balances: balances,
      onCurrencyTap: onTap ?? () {},
      onTransfer: () {},
    );
    final child = width == null
        ? selector
        : SizedBox(width: width, child: selector);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  Container coinContainer(WidgetTester tester, String code) =>
      tester.widget<Container>(
        find.descendant(
          of: find.byKey(ValueKey('wallet-currency-coin-$code')),
          matching: find.byType(Container),
        ),
      );

  group('Wallet currency visuals', () {
    test('uses the saved wallet color for its currency coin', () {
      final wallets = [
        wallet(
          name: 'Old Green',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
          isActive: false,
        ),
        wallet(
          name: 'Active Red',
          type: WalletType.bank,
          currencyCode: 'INR',
          color: '#EF4444',
        ),
        wallet(
          name: 'Euro',
          type: WalletType.bank,
          currencyCode: 'EUR',
          color: '#0EA5E9',
        ),
      ];

      expect(visualFor(wallets, 'INR').color, const Color(0xFFEF4444));
      expect(
        visualFor(wallets, 'INR', isDark: true).color,
        AppColors.walletDisplayColors['#EF4444']!.dark,
      );
      expect(
        visualFor(wallets, 'EUR', isDark: true).color,
        AppColors.walletDisplayColors['#0EA5E9']!.dark,
      );
    });

    test('uses the wallet with the largest balance for its currency coin', () {
      final small = wallet(
        name: 'Small Green',
        type: WalletType.cash,
        currencyCode: 'INR',
        color: '#16A34A',
        openingBalance: 900000,
      );
      final large = wallet(
        name: 'Large Red',
        type: WalletType.bank,
        currencyCode: 'INR',
        color: '#EF4444',
        openingBalance: 100000,
      );
      final dollar = wallet(
        name: 'Dollar Blue',
        type: WalletType.bank,
        currencyCode: 'USD',
        color: '#0EA5E9',
        openingBalance: 100000,
      );
      final balances = {
        small.id: balanceFor(small, 100000),
        large.id: balanceFor(large, 500000),
        dollar.id: balanceFor(dollar, 100000),
      };

      // Current balances override opening balances: Large Red holds the most.
      expect(
        visualFor([small, large, dollar], 'INR', balances: balances).color,
        AppColors.walletDisplayColors['#EF4444']!.light,
      );
      // Without a balance map, opening balances are used.
      expect(
        visualFor([small, large], 'INR').color,
        AppColors.walletDisplayColors['#16A34A']!.light,
      );
      expect(
        visualFor([dollar], 'USD', isDark: true).color,
        AppColors.walletDisplayColors['#0EA5E9']!.dark,
      );
    });

    test('falls back to the wallet type color when no color was saved', () {
      final cash = wallet(
        name: 'Cash',
        type: WalletType.cash,
        currencyCode: 'INR',
      );

      expect(
        visualFor([cash], 'INR').color,
        walletColorFor(cash, isDark: false),
      );
    });

    test('includes zero balance wallet currencies in footer visuals', () {
      final wallets = [
        wallet(
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
        ),
        wallet(
          name: 'Yen',
          type: WalletType.cash,
          currencyCode: 'JPY',
          color: '#F59E0B',
        ),
      ];
      final visuals = walletCurrencyVisuals(
        summary: const WalletSummary(assetTotalsByCurrency: {'INR': 100000}),
        wallets: wallets,
        currency: inr,
        isDark: false,
        fallback: AppColors.white,
      );

      expect(visuals.map((visual) => visual.code), ['INR', 'JPY']);
      expect(visuals[1].color, AppColors.walletDisplayColors['#F59E0B']!.light);
    });

    test('lists the selected currency first with each currency symbol', () {
      final wallets = [
        wallet(
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
        ),
        wallet(
          name: 'Dollar',
          type: WalletType.bank,
          currencyCode: 'USD',
          color: '#F59E0B',
        ),
        wallet(
          name: 'Euro',
          type: WalletType.bank,
          currencyCode: 'EUR',
          color: '#0EA5E9',
        ),
      ];
      final visuals = walletCurrencyVisuals(
        summary: const WalletSummary(
          assetTotalsByCurrency: {'INR': 100000, 'USD': 200000, 'EUR': 300000},
        ),
        wallets: wallets,
        currency: usd,
        isDark: false,
        fallback: AppColors.white,
      );

      expect(visuals.map((visual) => visual.code), ['USD', 'EUR', 'INR']);
      expect(visuals.map((visual) => visual.symbol), [r'$', '€', '₹']);
      expect(visuals[0].color, AppColors.walletDisplayColors['#F59E0B']!.light);
      expect(visuals[1].color, AppColors.walletDisplayColors['#0EA5E9']!.light);
      expect(visuals[2].color, AppColors.walletDisplayColors['#16A34A']!.light);
    });

    test('falls back to the largest remaining wallet currency', () {
      final wallets = [
        wallet(
          name: 'Dollar',
          type: WalletType.bank,
          currencyCode: 'USD',
          openingBalance: 100000,
        ),
        wallet(
          name: 'Euro',
          type: WalletType.bank,
          currencyCode: 'EUR',
          openingBalance: 200000,
        ),
      ];
      const summary = WalletSummary(
        assetTotalsByCurrency: {'USD': 500000, 'EUR': 200000},
      );

      expect(
        walletCurrencyFallback(
          selected: inr,
          summary: summary,
          wallets: wallets,
        )?.code,
        'USD',
      );
      // Skip when the selected currency is still held.
      expect(
        walletCurrencyFallback(
          selected: usd,
          summary: summary,
          wallets: wallets,
        ),
        isNull,
      );
      // Nothing to fall back to when no wallets/currencies remain.
      expect(
        walletCurrencyFallback(
          selected: inr,
          summary: const WalletSummary(),
          wallets: const [],
        ),
        isNull,
      );
    });

    test('fallback breaks equal balance ties alphabetically by code', () {
      final wallets = [
        wallet(name: 'Dollar', type: WalletType.bank, currencyCode: 'USD'),
        wallet(name: 'Euro', type: WalletType.bank, currencyCode: 'EUR'),
      ];
      expect(
        walletCurrencyFallback(
          selected: inr,
          summary: const WalletSummary(
            assetTotalsByCurrency: {'USD': 100000, 'EUR': 100000},
          ),
          wallets: wallets,
        ),
        Currency.fromCode('EUR'),
      );
    });
  });

  group('WalletSummaryCard currency footer', () {
    testWidgets('shows overlapping wallet-colored coins beside transfer', (
      tester,
    ) async {
      final wallets = [
        wallet(
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
        ),
        wallet(
          name: 'Dollar',
          type: WalletType.bank,
          currencyCode: 'USD',
          color: '#F59E0B',
        ),
        wallet(
          name: 'Euro',
          type: WalletType.bank,
          currencyCode: 'EUR',
          color: '#0EA5E9',
        ),
      ];
      const summary = WalletSummary(
        activeCount: 2,
        totalCount: 3,
        assetTotalsByCurrency: {'INR': 12600000, 'USD': 100000, 'EUR': 200000},
      );

      await tester.pumpWidget(
        buildSelector(summary: summary, selected: inr, wallets: wallets),
      );
      await tester.pumpAndSettle();

      final selector = find.byKey(const ValueKey('wallet-currencies-button'));
      expect(selector, findsOneWidget);
      expect(
        find.descendant(of: selector, matching: find.text('INR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: selector, matching: find.text('₹126k')),
        findsOneWidget,
      );

      final ink = tester.widget<Ink>(
        find.descendant(of: selector, matching: find.byType(Ink)),
      );
      expect(
        (ink.decoration! as BoxDecoration).color,
        AppPalette.light.primaryContainer,
      );
      expect(
        (ink.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(AppDim.rM),
      );

      final inrCoin = coinContainer(tester, 'INR');
      final usdCoin = coinContainer(tester, 'USD');
      final eurCoin = coinContainer(tester, 'EUR');
      expect(
        (inrCoin.decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#16A34A']!.light,
      );
      expect(
        (usdCoin.decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#F59E0B']!.light,
      );
      expect(
        (eurCoin.decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#0EA5E9']!.light,
      );
      for (final coin in [inrCoin, usdCoin, eurCoin]) {
        expect((coin.decoration! as BoxDecoration).shape, BoxShape.circle);
        expect(
          (coin.decoration! as BoxDecoration).border,
          isA<Border>().having(
            (border) => border.top.width,
            'width',
            AppDim.currencyCoinBorderWidth,
          ),
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-currency-coin-INR')),
          matching: find.text('₹'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-currency-coin-USD')),
          matching: find.text(r'$'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-currency-coin-EUR')),
          matching: find.text('€'),
        ),
        findsOneWidget,
      );

      final inrRect = tester.getRect(
        find.byKey(const ValueKey('wallet-currency-coin-INR')),
      );
      final usdRect = tester.getRect(
        find.byKey(const ValueKey('wallet-currency-coin-USD')),
      );
      final eurRect = tester.getRect(
        find.byKey(const ValueKey('wallet-currency-coin-EUR')),
      );
      // Selected currency is first, then other currencies sorted by code.
      expect(eurRect.left, greaterThan(inrRect.left));
      expect(usdRect.left, greaterThan(eurRect.left));
      expect(eurRect.left, lessThan(inrRect.right));
      expect(usdRect.left, lessThan(eurRect.right));
      expect(usdRect.top, closeTo(inrRect.top, 0.01));
      expect(eurRect.top, closeTo(inrRect.top, 0.01));

      final codeRect = tester.getRect(
        find.descendant(of: selector, matching: find.text('INR')),
      );
      final amountRect = tester.getRect(
        find.descendant(of: selector, matching: find.text('₹126k')),
      );
      final chevronRect = tester.getRect(
        find.descendant(
          of: selector,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
      );
      final selectorRect = tester.getRect(selector);
      expect(codeRect.left, closeTo(usdRect.right + AppDim.s, 0.01));
      expect(amountRect.right, lessThanOrEqualTo(chevronRect.left));
      expect(chevronRect.left - amountRect.right, closeTo(AppDim.xs, 0.01));
      expect(
        selectorRect.right - chevronRect.right,
        closeTo(AppDim.spacing12, 0.01),
      );

      final transfer = find.byKey(const ValueKey('wallet-transfer-button'));
      expect(transfer, findsOneWidget);
      final transferButton = tester.widget<AppButton>(transfer);
      expect(transferButton.icon, Icons.swap_horiz_rounded);
      expect(transferButton.type, AppButtonType.filled);
      expect(transferButton.variant, AppButtonVariant.primary);
      expect(transferButton.backgroundColor, isNull);
      expect(transferButton.foregroundColor, isNull);
      expect(transferButton.radius, AppDim.rM);
      expect(transferButton.height, AppDim.largeButtonHeight);
      final tooltipFinder = find.descendant(
        of: find.byType(AppTooltip),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip && widget.message == AppStrings.transfer,
        ),
      );
      final tooltip = tester.widget<Tooltip>(tooltipFinder);
      expect(tooltip.preferBelow, isFalse);
      expect(tooltip.verticalOffset, AppDim.s);
      expect(tooltip.margin, EdgeInsets.zero);
      expect(
        tooltip.padding,
        EdgeInsets.symmetric(
          horizontal: AppDim.spacing12,
          vertical: AppDim.xs15,
        ),
      );
      final tooltipDecoration = tooltip.decoration! as BoxDecoration;
      expect(tooltipDecoration.color, AppPalette.light.primary);
      expect(tooltipDecoration.borderRadius, BorderRadius.circular(AppDim.rS));
      expect(tooltip.textStyle?.color, AppPalette.light.onPrimary);
      final transferRect = tester.getRect(transfer);
      expect(transferRect.left, greaterThan(selectorRect.right));
      expect(transferRect.top, closeTo(selectorRect.top, 0.01));
      expect(transferRect.height, closeTo(selectorRect.height, 0.01));

      // The tooltip floats above the button with a real edge gap and centers
      // horizontally on the button.
      expect(
        tester.state<TooltipState>(tooltipFinder).ensureTooltipVisible(),
        isTrue,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final bubbleRect = tester.getRect(
        find
            .ancestor(
              of: find.text(AppStrings.transfer),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(transferRect.top - bubbleRect.bottom, closeTo(AppDim.s, 0.01));
      // Near the right edge the bubble shifts left to keep its screen margin.
      expect(bubbleRect.right, closeTo(800 - AppDim.m, 0.01));
      expect(bubbleRect.left, greaterThanOrEqualTo(AppDim.m));
    });

    testWidgets('uses dark theme wallet colors for the footer coins', (
      tester,
    ) async {
      final wallets = [
        wallet(
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
        ),
        wallet(
          name: 'Dollar',
          type: WalletType.bank,
          currencyCode: 'USD',
          color: '#EF4444',
        ),
      ];
      const summary = WalletSummary(
        assetTotalsByCurrency: {'INR': 100000, 'USD': 100000},
      );

      await tester.pumpWidget(
        buildSelector(
          summary: summary,
          selected: inr,
          wallets: wallets,
          theme: AppTheme.dark,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        (coinContainer(tester, 'INR').decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#16A34A']!.dark,
      );
      expect(
        (coinContainer(tester, 'USD').decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#EF4444']!.dark,
      );
      final ink = tester.widget<Ink>(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-currencies-button')),
          matching: find.byType(Ink),
        ),
      );
      expect(
        (ink.decoration! as BoxDecoration).color,
        AppPalette.dark.primaryContainer,
      );
      final transfer = tester.widget<AppButton>(
        find.byKey(const ValueKey('wallet-transfer-button')),
      );
      expect(transfer.type, AppButtonType.filled);
      expect(transfer.variant, AppButtonVariant.primary);
      expect(transfer.backgroundColor, isNull);
      expect(transfer.foregroundColor, isNull);
      final tooltip = tester.widget<Tooltip>(
        find.descendant(
          of: find.byType(AppTooltip),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Tooltip && widget.message == AppStrings.transfer,
          ),
        ),
      );
      expect(tooltip.preferBelow, isFalse);
      final tooltipDecoration = tooltip.decoration! as BoxDecoration;
      expect(tooltipDecoration.color, AppPalette.dark.primary);
      expect(tooltip.textStyle?.color, AppPalette.dark.onPrimary);
    });

    testWidgets('collapses extra currencies into an overflow coin', (
      tester,
    ) async {
      final wallets = [
        wallet(name: 'Rupee', type: WalletType.cash, currencyCode: 'INR'),
        wallet(name: 'Dollar', type: WalletType.bank, currencyCode: 'USD'),
        wallet(name: 'Euro', type: WalletType.bank, currencyCode: 'EUR'),
      ];
      const summary = WalletSummary(
        assetTotalsByCurrency: {'INR': 100000, 'USD': 100000, 'EUR': 100000},
      );

      await tester.pumpWidget(
        buildSelector(
          summary: summary,
          selected: inr,
          wallets: wallets,
          width: 300,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(
        find.byKey(const ValueKey('wallet-currency-coin-INR')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('wallet-currency-coin-EUR')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-currency-coin-USD')),
        findsNothing,
      );
      final overflow = find.byKey(
        const ValueKey('wallet-currency-coin-overflow'),
      );
      expect(overflow, findsOneWidget);
      expect(
        find.descendant(of: overflow, matching: find.text('+2')),
        findsOneWidget,
      );

      final selectorRect = tester.getRect(
        find.byKey(const ValueKey('wallet-currencies-button')),
      );
      final overflowRect = tester.getRect(overflow);
      expect(overflowRect.left, greaterThan(0));
      expect(overflowRect.right, lessThanOrEqualTo(selectorRect.right));
    });

    testWidgets('shows more currency coins as the footer gets wider', (
      tester,
    ) async {
      final currencyCodes = ['INR', 'USD', 'EUR', 'GBP', 'JPY', 'AUD'];
      final wallets = [
        for (final code in currencyCodes)
          wallet(name: code, type: WalletType.bank, currencyCode: code),
      ];
      final summary = WalletSummary(
        assetTotalsByCurrency: {for (final code in currencyCodes) code: 100000},
      );
      int coinCount() => find
          .byWidgetPredicate((widget) {
            final key = widget.key;
            return key is ValueKey<String> &&
                key.value.startsWith('wallet-currency-coin-');
          })
          .evaluate()
          .length;

      await tester.pumpWidget(
        buildSelector(
          summary: summary,
          selected: inr,
          wallets: wallets,
          width: 280,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final narrowCoins = coinCount();
      final narrowOverflow = find.byKey(
        const ValueKey('wallet-currency-coin-overflow'),
      );
      expect(narrowOverflow, findsOneWidget);
      expect(narrowCoins, lessThan(6));

      await tester.pumpWidget(
        buildSelector(
          summary: summary,
          selected: inr,
          wallets: wallets,
          width: 420,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final wideCoins = coinCount();
      expect(wideCoins, greaterThan(narrowCoins));
      expect(wideCoins, lessThanOrEqualTo(6));
      final selectorRect = tester.getRect(
        find.byKey(const ValueKey('wallet-currencies-button')),
      );
      for (final code in currencyCodes) {
        final coin = find.byKey(ValueKey('wallet-currency-coin-$code'));
        if (coin.evaluate().isNotEmpty) {
          final rect = tester.getRect(coin);
          expect(rect.left, greaterThanOrEqualTo(selectorRect.left));
          expect(rect.right, lessThanOrEqualTo(selectorRect.right));
        }
      }
    });

    testWidgets('fits small phones with large text and wide screens', (
      tester,
    ) async {
      final wallets = [
        wallet(
          name: 'Rupee',
          type: WalletType.cash,
          currencyCode: 'INR',
          color: '#16A34A',
        ),
        wallet(
          name: 'Dollar',
          type: WalletType.bank,
          currencyCode: 'USD',
          color: '#F59E0B',
        ),
      ];
      final summary = WalletSummary(
        activeCount: 2,
        totalCount: 2,
        assetTotalsByCurrency: {'INR': 12600000, 'USD': 100000},
        liabilityOutstandingByCurrency: {'INR': 1500000},
        creditLimitByCurrency: {'INR': 5000000},
      );

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final (size, textScale) in [
        (const Size(320, 568), 2.0),
        (const Size(800, 1200), 1.3),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: Scaffold(
              body: ListView(
                padding: EdgeInsets.all(AppDim.m),
                children: [
                  WalletSummaryCard(
                    summary: summary,
                    selectedCurrency: inr,
                    wallets: wallets,
                    onCurrencyTap: () {},
                    onTransfer: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final card = find.byType(WalletSummaryCard);
        final selector = find.byKey(const ValueKey('wallet-currencies-button'));
        final transfer = find.byKey(const ValueKey('wallet-transfer-button'));
        final cardRect = tester.getRect(card);
        final selectorRect = tester.getRect(selector);
        final transferRect = tester.getRect(transfer);
        expect(cardRect.left, greaterThanOrEqualTo(0));
        expect(cardRect.right, lessThanOrEqualTo(size.width));
        expect(selectorRect.left, greaterThanOrEqualTo(0));
        expect(selectorRect.right, lessThanOrEqualTo(size.width));
        expect(selectorRect.top, greaterThanOrEqualTo(cardRect.top));
        expect(selectorRect.bottom, lessThanOrEqualTo(cardRect.bottom));
        expect(transferRect.left, greaterThan(selectorRect.right));
        expect(transferRect.right, lessThanOrEqualTo(cardRect.right));
        expect(transferRect.top, closeTo(selectorRect.top, 0.01));
        expect(transferRect.height, closeTo(selectorRect.height, 0.01));
        expect(
          find.descendant(of: selector, matching: find.text('INR')),
          findsOneWidget,
        );
        final formatted = formatMinorUnits(12600000, inr);
        expect(
          find.descendant(of: selector, matching: find.text(formatted)),
          findsOneWidget,
        );
      }
    });
  });
}
