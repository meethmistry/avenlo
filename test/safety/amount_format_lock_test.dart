import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

Wallet _wallet(String currencyCode) => Wallet(
  id: '11111111-1111-4111-8111-111111111111',
  name: 'Wallet',
  type: WalletType.bank,
  currencyCode: currencyCode,
);

void main() {
  group('parseAmountToMinorUnits locks', () {
    test('parses two-decimal amounts without floating point rounding', () {
      expect(
        parseAmountToMinorUnits('12.34', decimalDigits: 2),
        1234,
      );
      expect(parseAmountToMinorUnits('12.3', decimalDigits: 2), 1230);
      expect(parseAmountToMinorUnits('12', decimalDigits: 2), 1200);
      expect(parseAmountToMinorUnits('0', decimalDigits: 2), 0);
      expect(parseAmountToMinorUnits('0.01', decimalDigits: 2), 1);
      expect(parseAmountToMinorUnits(' 12.34 ', decimalDigits: 2), 1234);
      expect(parseAmountToMinorUnits('+12.34', decimalDigits: 2), 1234);
      expect(
        parseAmountToMinorUnits('999999999999.99', decimalDigits: 2),
        99999999999999,
      );
    });

    test('rejects malformed input and excess fraction digits', () {
      expect(parseAmountToMinorUnits('', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('   ', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('abc', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('.5', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('1.', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('1.234', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('1,234.00', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('1 234', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('--1', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('+', decimalDigits: 2), isNull);
      expect(parseAmountToMinorUnits('12.34.56', decimalDigits: 2), isNull);
    });

    test('handles negative values only when allowed', () {
      expect(parseAmountToMinorUnits('-12.34', decimalDigits: 2), isNull);
      expect(
        parseAmountToMinorUnits(
          '-12.34',
          decimalDigits: 2,
          allowNegative: true,
        ),
        -1234,
      );
      expect(
        parseAmountToMinorUnits('-0.01', decimalDigits: 2, allowNegative: true),
        -1,
      );
      expect(
        parseAmountToMinorUnits('-0', decimalDigits: 2, allowNegative: true),
        0,
      );
    });

    test('honors zero and three decimal currencies', () {
      expect(parseAmountToMinorUnits('1234', decimalDigits: 0), 1234);
      expect(parseAmountToMinorUnits('1234.5', decimalDigits: 0), isNull);
      expect(parseAmountToMinorUnits('1234.', decimalDigits: 0), isNull);
      expect(parseAmountToMinorUnits('1.234', decimalDigits: 3), 1234);
      expect(parseAmountToMinorUnits('1.2', decimalDigits: 3), 1200);
      expect(parseAmountToMinorUnits('1.2345', decimalDigits: 3), isNull);
    });
  });

  group('minorUnitsToInput locks', () {
    test('formats plain editable values with currency precision', () {
      expect(minorUnitsToInput(1234, Currency.usd), '12.34');
      expect(minorUnitsToInput(1200, Currency.usd), '12.00');
      expect(minorUnitsToInput(5, Currency.usd), '0.05');
      expect(minorUnitsToInput(0, Currency.usd), '0.00');
      expect(minorUnitsToInput(-5, Currency.usd), '-0.05');
      expect(minorUnitsToInput(-1234, Currency.usd), '-12.34');
      expect(minorUnitsToInput(123, Currency.fromCode('JPY')), '123');
      expect(minorUnitsToInput(-123, Currency.fromCode('JPY')), '-123');
      expect(minorUnitsToInput(1234, Currency.fromCode('KWD')), '1.234');
      expect(minorUnitsToInput(1000, Currency.fromCode('KWD')), '1.000');
    });
  });

  group('formatMinorUnits and wallet formatting locks', () {
    final inr = Currency.fromCode('INR');
    final jpy = Currency.fromCode('JPY');
    final kwd = Currency.fromCode('KWD');

    test('formats currencies with expected symbols and grouping', () {
      expect(formatMinorUnits(12345, Currency.usd), r'$123.45');
      expect(formatMinorUnits(-12345, Currency.usd), r'-$123.45');
      expect(formatMinorUnits(99999, inr), '\u20B9999.99');
      expect(formatMinorUnits(100000, inr), '\u20B91k');
      expect(formatMinorUnits(150000, inr), '\u20B91.5k');
      expect(formatMinorUnits(123400, inr), '\u20B91.23k');
      expect(formatMinorUnits(123456700, inr), '\u20B91.23m');
      expect(formatMinorUnits(123456789000, inr), '\u20B91.23b');
      expect(formatMinorUnits(123456789012300, inr), '\u20B91.23t');
      expect(formatMinorUnits(-100000, inr), '-\u20B91k');
      expect(formatMinorUnits(99999900, inr), '\u20B91m');
      expect(formatMinorUnits(99999999900, inr), '\u20B91b');
      expect(formatMinorUnits(99999999999900, inr), '\u20B91t');
      expect(formatMinorUnits(12345678901230000, inr), '\u20B9123.46t');
      expect(formatMinorUnits(1500, jpy), '\u00A51.5k');
      expect(formatMinorUnits(500, jpy), '\u00A5500');
      expect(formatMinorUnits(1234, kwd), 'KWD\u00A01.234');
      expect(formatMinorUnits(150000, Currency.fromCode('AED')), 'AED\u00A01.5k');
      expect(formatMinorUnits(50000, Currency.fromCode('CHF')), 'CHF\u00A0500.00');
    });

    test('code-based formatter resolves known codes and falls back to USD', () {
      expect(formatMinorUnitsForCode(100000, 'INR'), '\u20B91k');
      expect(formatMinorUnitsForCode(12345, 'USD'), r'$123.45');
      expect(formatMinorUnitsForCode(12345, 'UNKNOWN'), r'$123.45');
    });

    test('wallet detail format keeps whole amounts below 1000 short', () {
      final inrWallet = _wallet('INR');
      final usdWallet = _wallet('USD');
      final jpyWallet = _wallet('JPY');
      final kwdWallet = _wallet('KWD');

      expect(formatWalletDetailAmount(inrWallet, 0), '\u20B90');
      expect(formatWalletDetailAmount(inrWallet, 50000), '\u20B9500');
      expect(formatWalletDetailAmount(inrWallet, -50000), '-\u20B9500');
      expect(formatWalletDetailAmount(inrWallet, 100000), '\u20B91k');
      expect(formatWalletDetailAmount(inrWallet, 125000), '\u20B91.25k');
      expect(formatWalletDetailAmount(inrWallet, 999900), '\u20B910k');
      expect(formatWalletDetailAmount(inrWallet, 999000), '\u20B99.99k');
      expect(formatWalletDetailAmount(inrWallet, 1000050), '\u20B910k');
      expect(formatWalletDetailAmount(usdWallet, 50000), r'$500');
      expect(formatWalletDetailAmount(usdWallet, -50000), r'-$500');
      expect(formatWalletDetailAmount(usdWallet, 99999), r'$999.99');
      expect(formatWalletDetailAmount(usdWallet, 100000), r'$1k');
      expect(formatWalletDetailAmount(jpyWallet, 500), '\u00A5500');
      expect(formatWalletDetailAmount(jpyWallet, 1000), '\u00A51k');
      expect(formatWalletDetailAmount(kwdWallet, 500000), 'KWD\u00A0500');
      expect(formatWalletDetailAmount(kwdWallet, 500500), 'KWD\u00A0500.500');
      expect(
        formatWalletDetailAmount(_wallet('AED'), 50000),
        'AED\u00A0500',
      );
    });

    test('wallet amount helpers keep existing symbol spacing behavior', () {
      final inrWallet = _wallet('INR');
      final usdWallet = _wallet('USD');
      final aedWallet = _wallet('AED');
      expect(formatWalletBalance(_balance(12345, 'USD')), r'$123.45');
      expect(formatWalletAmount(inrWallet, 12345), '\u20B9123.45');
      expect(formatWalletAmountPlain(inrWallet, 12345), '123.45');
      expect(formatWalletAmountPlain(inrWallet, 1234567), '12.35k');
      expect(formatWalletAmountPlain(usdWallet, 12345), '123.45');
      expect(formatWalletAmountPlain(aedWallet, 10000), '100.00');
      expect(formatWalletAmountPlain(aedWallet, 100000), '1k');
      expect(formatBalanceAmount(100000, 'INR'), '\u20B91k');
    });
  });
}

WalletBalance _balance(int minorUnits, String code) => WalletBalance(
  walletId: '22222222-2222-4222-8222-222222222222',
  name: 'Wallet',
  type: WalletType.bank,
  currencyCode: code,
  includeInTotal: true,
  isActive: true,
  isLiability: false,
  assetBalance: minorUnits,
);
