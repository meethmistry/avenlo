import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

void main() {
  group('formatMinorUnits', () {
    final inr = Currency.fromCode('INR');
    final aed = Currency.fromCode('AED');

    test('keeps full formatting below one thousand', () {
      expect(formatMinorUnits(99999, inr), '₹999.99');
      expect(formatMinorUnits(12345, Currency.usd), r'$123.45');
    });

    test('uses compact k suffix from one thousand', () {
      expect(formatMinorUnits(100000, inr), '₹1k');
      expect(formatMinorUnits(150000, inr), '₹1.5k');
      expect(formatMinorUnits(123400, inr), '₹1.23k');
    });

    test('uses m, b and t suffixes for large amounts', () {
      expect(formatMinorUnits(123456700, inr), '₹1.23m');
      expect(formatMinorUnits(123456789000, inr), '₹1.23b');
      expect(formatMinorUnits(123456789012300, inr), '₹1.23t');
    });

    test('promotes units when rounding reaches one thousand', () {
      expect(formatMinorUnits(99999900, inr), '₹1m');
      expect(formatMinorUnits(99999999900, inr), '₹1b');
      expect(formatMinorUnits(99999999999900, inr), '₹1t');
      expect(formatMinorUnits(12345678901230000, inr), '₹123.46t');
    });

    test('formats negative amounts with the sign before the symbol', () {
      expect(formatMinorUnits(-100000, inr), '-₹1k');
    });

    test('keeps spaces for letter symbols and zero-decimal currencies', () {
      expect(formatMinorUnits(100000, aed), 'AED\u00A01k');
      expect(formatMinorUnits(1500, Currency.fromCode('JPY')), '¥1.5k');
    });
  });
}
