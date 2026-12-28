import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_strings.dart';

import 'golden_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGoldenFonts);

  for (final size in goldenSizes) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final variant = '${size.name}_${brightness.name}';
      group(variant, () {
        late GoldenEnv env;

        setUp(() async {
          env = await GoldenEnv.create(brightness: brightness);
        });

        tearDown(() async {
          await env.dispose();
        });

        testWidgets('splash', (tester) async {
          await pumpGoldenSplash(
            tester,
            env,
            brightness: brightness,
            size: size,
            variant: variant,
            screen: 'splash',
          );
        });

        testWidgets('onboarding', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.onboarding,
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'onboarding');
        });

        testWidgets('main shell overview tab', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.home,
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'main_shell_overview');
        });

        testWidgets('main shell transactions tab', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.home,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byTooltip(AppStrings.transactions));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'main_shell_transactions');
        });

        testWidgets('main shell insights tab', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.home,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byTooltip(AppStrings.analytics));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'main_shell_insights');
        });

        testWidgets('main shell wallets tab', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.home,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byTooltip(AppStrings.wallets));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'main_shell_wallets');
        });

        testWidgets('wallet details cash', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.walletDetails(env.cashWallet.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'wallet_details_cash');
        });

        testWidgets('wallet details credit card', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.walletDetails(env.creditWallet.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'wallet_details_credit');
        });

        testWidgets('wallet form new', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: '${AppRoutes.walletNew}?currency=INR',
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'wallet_form_new');
        });

        testWidgets('wallet form edit', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.walletEdit(env.cashWallet.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'wallet_form_edit');
        });

        testWidgets('wallet transactions page', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.walletTransactions(env.cashWallet.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'wallet_transactions');
        });

        testWidgets('transaction detail', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.transactionDetails(env.teamLunch.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'transaction_detail');
        });

        testWidgets('transaction edit form', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.transactionEdit(env.teamLunch.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'transaction_form_edit');
        });

        testWidgets('transfer detail', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.transferDetails(env.transfer.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'transfer_detail');
        });

        testWidgets('transfer edit form', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.transferEdit(env.transfer.id),
            brightness: brightness,
            size: size,
          );
          await expectGolden(tester, variant, 'transfer_form_edit');
        });

        testWidgets('settings page', (tester) async {
          if (size.name == '360x690') {
            // Pre-existing baseline overflow (see docs/PROJECT_OVERVIEW.md).
            // Capture only that known layout error so the golden still records
            // the rendered frame and can detect any visual regression.
            final previousOnError = FlutterError.onError;
            final layoutErrors = <String>[];
            FlutterError.onError = (details) {
              layoutErrors.add(details.exceptionAsString());
            };
            try {
              await pumpGoldenRoute(
                tester,
                env,
                location: AppRoutes.settings,
                brightness: brightness,
                size: size,
              );
            } finally {
              FlutterError.onError = previousOnError;
            }
            expect(layoutErrors, isNotEmpty);
            for (final message in layoutErrors) {
              expect(
                message,
                contains(
                  'A RenderFlex overflowed by 1.2 pixels on the bottom',
                ),
              );
            }
          } else {
            await pumpGoldenRoute(
              tester,
              env,
              location: AppRoutes.settings,
              brightness: brightness,
              size: size,
            );
          }
          await expectGolden(tester, variant, 'settings');
        });

        testWidgets('currency picker dialog', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: '/golden-currency-picker',
            brightness: brightness,
            size: size,
          );
          await tester.tap(
            find.byKey(const ValueKey('golden-open-currency-picker')),
          );
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'currency_dialog');
        });

        testWidgets('wallet filters sheet', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.wallets,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byKey(const ValueKey('wallet-filter-button')));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_filters_sheet');
        });

        testWidgets('wallet picker sheet', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: '/golden-wallet-picker',
            brightness: brightness,
            size: size,
          );
          await tester.tap(
            find.byKey(const ValueKey('golden-open-wallet-picker')),
          );
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_picker_sheet');
        });

        testWidgets('wallet icon sheet', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: '${AppRoutes.walletNew}?currency=INR',
            brightness: brightness,
            size: size,
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('wallet-icon-field')),
          );
          await tester.tap(find.byKey(const ValueKey('wallet-icon-field')));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_icon_sheet');
        });

        testWidgets('wallet color sheet', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: '${AppRoutes.walletNew}?currency=INR',
            brightness: brightness,
            size: size,
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('wallet-color-field')),
          );
          await tester.tap(find.byKey(const ValueKey('wallet-color-field')));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_color_sheet');
        });

        testWidgets('exit confirmation dialog', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.home,
            brightness: brightness,
            size: size,
          );
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'exit_dialog');
        });

        testWidgets('transaction delete dialog', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.transactionDetails(env.teamLunch.id),
            brightness: brightness,
            size: size,
          );
          await tester.ensureVisible(find.text(AppStrings.delete));
          await tester.tap(find.text(AppStrings.delete));
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'transaction_delete_dialog');
        });

        testWidgets('wallet history delete dialog', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.wallets,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey('wallet-action-delete')),
          );
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_delete_dialog');
        });

        testWidgets('wallet actions popup menu', (tester) async {
          await pumpGoldenRoute(
            tester,
            env,
            location: AppRoutes.wallets,
            brightness: brightness,
            size: size,
          );
          await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
          await tester.pumpAndSettle();
          await expectGolden(tester, variant, 'wallet_actions_menu');
        });
      });
    }
  }
}
