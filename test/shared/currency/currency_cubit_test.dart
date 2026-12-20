import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';

import '../../helpers/in_memory_storage.dart';

void main() {
  late InMemoryStorage storage;

  setUp(() {
    storage = InMemoryStorage();
    HydratedBloc.storage = storage;
  });

  group('CurrencyCubit', () {
    test('starts as null when no currency is stored', () async {
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      expect(cubit.state, isNull);
    });

    test('stores the selected currency and restores it like theme', () async {
      final cubit = CurrencyCubit();
      final inr = Currency.fromCode('INR');

      cubit.setCurrency(inr);
      expect(cubit.state, inr);
      expect(storage.values['CurrencyCubit'], {'code': 'INR'});
      await cubit.close();

      final restored = CurrencyCubit();
      addTearDown(restored.close);
      expect(restored.state, inr);
    });

    test('hydrates unknown stored code as null', () async {
      HydratedBloc.storage = InMemoryStorage({
        'CurrencyCubit': {'code': 'NOPE'},
      });

      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      expect(cubit.state, isNull);
    });

    test('fromJson / toJson handle null and valid values', () async {
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      expect(cubit.toJson(null), isNull);
      expect(cubit.toJson(Currency.usd), {'code': 'USD'});
      expect(cubit.fromJson({'code': 'EUR'}), Currency.fromCode('EUR'));
      expect(cubit.fromJson({}), isNull);
    });
  });
}
