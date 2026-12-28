import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';

import '../../helpers/in_memory_storage.dart';
import 'package:avenlo/shared/currency/constants/currency_strings.dart';

void main() {
  testWidgets('non-mandatory dialog can be closed with the close icon', (
    tester,
  ) async {
    HydratedBloc.storage = InMemoryStorage();
    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCurrencyDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Select currency'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(
      find.text(CurrencyStrings.currencyPopular.toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.text(formatMinorUnits(1000000, Currency.fromCode('INR'))),
      findsNothing,
    );
    expect(
      find.text(formatMinorUnits(100000, Currency.fromCode('USD'))),
      findsNothing,
    );

    final searchField = tester.widget<TextField>(
      find.descendant(
        of: find.byType(AppTextField),
        matching: find.byType(TextField),
      ),
    );
    expect(searchField.decoration?.enabledBorder?.borderSide, BorderSide.none);
    final focusedBorder =
        searchField.decoration?.focusedBorder! as OutlineInputBorder;
    expect(focusedBorder.borderSide.color, AppPalette.light.primaryText);
    expect(focusedBorder.borderSide.width, AppDim.emphasisBorderWidth);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Select currency'), findsNothing);
    expect(cubit.state, isNull);
  });

  testWidgets(
    'available balances mode shows only held currencies with amounts and applies',
    (tester) async {
      HydratedBloc.storage = InMemoryStorage({
        'CurrencyCubit': {'code': 'INR'},
      });
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showCurrencyDialog(
                      context,
                      availableBalances: const {'INR': 1000000, 'USD': 100000},
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text(CurrencyStrings.selectCurrency), findsOneWidget);
      expect(find.text(CurrencyStrings.currencyCount(2)), findsOneWidget);
      expect(
        find.text(CurrencyStrings.currencyPopular.toUpperCase()),
        findsNothing,
      );
      expect(
        find.text(CurrencyStrings.currencyAll.toUpperCase()),
        findsNothing,
      );
      expect(find.text('INR'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('EUR'), findsNothing);
      expect(
        find.text(formatMinorUnits(1000000, Currency.fromCode('INR'))),
        findsOneWidget,
      );
      expect(
        find.text(formatMinorUnits(100000, Currency.fromCode('USD'))),
        findsOneWidget,
      );
      expect(find.text(CurrencyStrings.applyCurrency('INR')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        'usd',
      );
      await tester.pump();
      expect(find.text('INR'), findsNothing);
      expect(find.text('USD'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        '',
      );
      await tester.pump();
      await tester.tap(find.text('USD'));
      await tester.pump();

      expect(find.text(CurrencyStrings.applyCurrency('USD')), findsOneWidget);
      expect(cubit.state, Currency.fromCode('INR'));

      await tester.tap(find.text(CurrencyStrings.applyCurrency('USD')));
      await tester.pumpAndSettle();
      expect(find.text(CurrencyStrings.selectCurrency), findsNothing);
      expect(cubit.state, Currency.fromCode('USD'));
    },
  );

  testWidgets(
    'available balances mode shows an empty state with no currencies',
    (tester) async {
      HydratedBloc.storage = InMemoryStorage();
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showCurrencyDialog(
                      context,
                      availableBalances: const {},
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text(CurrencyStrings.noCurrencyBalance), findsOneWidget);
      final apply = tester.widget<AppButton>(
        find.widgetWithText(AppButton, CurrencyStrings.applyCurrency('USD')),
      );
      expect(apply.onPressed, isNull);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text(CurrencyStrings.selectCurrency), findsNothing);
    },
  );

  testWidgets(
    'mandatory first-time picker still shows all currencies without amounts',
    (tester) async {
      HydratedBloc.storage = InMemoryStorage();
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        showCurrencyDialog(context, mandatory: true),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(
        find.text(CurrencyStrings.currencyRequiredMessage),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        'AED',
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('currency-picker-list')),
          matching: find.text('UAE Dirham'),
        ),
        findsOneWidget,
      );
      expect(
        find.text(formatMinorUnits(1000000, Currency.fromCode('INR'))),
        findsNothing,
      );
      expect(
        find.text(formatMinorUnits(100000, Currency.fromCode('USD'))),
        findsNothing,
      );
    },
  );
}
