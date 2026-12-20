import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../model/currency_model.dart';

/// Holds the selected currency and saves it automatically (like ThemeCubit).
///
/// `null` means the user has not picked a currency yet. The overview screen
/// shows a mandatory picker dialog until a currency is selected.
class CurrencyCubit extends HydratedCubit<Currency?> {
  CurrencyCubit() : super(null);

  void setCurrency(Currency currency) {
    if (currency != state) emit(currency);
  }

  @override
  Currency? fromJson(Map<String, dynamic> json) =>
      Currency.fromCodeOrNull(json['code'] as String?);

  @override
  Map<String, dynamic>? toJson(Currency? state) =>
      state == null ? null : {'code': state.code};
}
