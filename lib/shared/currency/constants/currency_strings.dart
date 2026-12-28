/// Copy used by the shared currency picker and currency selection flow.
abstract class CurrencyStrings {
  static const currencyPopular = 'Popular';

  static const currencyAll = 'All currencies';

  static const selectCurrency = 'Select currency';

  static const currencyRequiredMessage =
      'Please select a currency first to use the app.';

  static const searchCurrencyHint = 'Search name, code or symbol';

  static const noCurrencyFound = 'No currency found';

  static const noCurrencyBalance = 'No currencies with balance yet';

  static String currencyCount(int count) =>
      count == 1 ? '1 currency' : '$count currencies';

  static String applyCurrency(String code) => 'Apply $code';

  static String currencySubtitle(String code, String name) => '$code  $name';

  static String currencyTrailing(String code, String symbol) =>
      '$code  $symbol';

  static String currencyCodeName(String code, String name) => '$code  ·  $name';
}
