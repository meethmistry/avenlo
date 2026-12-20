import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';

import '../../helpers/in_memory_storage.dart';

Widget _wrap(CurrencyCubit cubit) {
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: AppTheme.light,
      home: const OverviewPage(),
    ),
  );
}

void main() {
  testWidgets('opens mandatory currency dialog when currency is null',
      (tester) async {
    final storage = InMemoryStorage();
    HydratedBloc.storage = storage;
    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(_wrap(cubit));
    await tester.pumpAndSettle();

    expect(cubit.state, isNull);
    expect(find.text('Select currency'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);

    // Tapping outside must not dismiss the mandatory dialog.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Select currency'), findsOneWidget);

    // Confirm the default choice to unlock the app.
    await tester.tap(find.text('Apply USD'));
    await tester.pumpAndSettle();

    expect(find.text('Select currency'), findsNothing);
    expect(cubit.state, Currency.usd);
    expect(storage.values['CurrencyCubit'], {'code': 'USD'});
  });

  testWidgets('does not open dialog when currency is already stored',
      (tester) async {
    HydratedBloc.storage = InMemoryStorage({
      'CurrencyCubit': {'code': 'INR'},
    });
    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(_wrap(cubit));
    await tester.pumpAndSettle();

    expect(cubit.state, Currency.fromCode('INR'));
    expect(find.text('Select currency'), findsNothing);
  });
}
