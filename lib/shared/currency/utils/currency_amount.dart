import 'dart:math' as math;

import '../model/currency_model.dart';

/// Parses a decimal text amount into integer minor units without floating
/// point arithmetic. Returns null for invalid input.
int? parseAmountToMinorUnits(
  String raw, {
  required int decimalDigits,
  bool allowNegative = false,
}) {
  final input = raw.trim();
  if (input.isEmpty) return null;

  var unsigned = input;
  var negative = false;
  if (unsigned.startsWith('-')) {
    if (!allowNegative) return null;
    negative = true;
    unsigned = unsigned.substring(1);
  } else if (unsigned.startsWith('+')) {
    unsigned = unsigned.substring(1);
  }
  if (unsigned.isEmpty) return null;
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(unsigned)) return null;

  final parts = unsigned.split('.');
  final fraction = parts.length == 2 ? parts[1] : '';
  if (fraction.length > decimalDigits) return null;

  final whole = int.tryParse(parts[0]);
  if (whole == null) return null;

  final factor = math.pow(10, decimalDigits).toInt();
  final paddedFraction = decimalDigits == 0
      ? ''
      : fraction.padRight(decimalDigits, '0');
  final fractionValue = decimalDigits == 0
      ? 0
      : int.tryParse(paddedFraction) ?? 0;

  final minor = whole * factor + fractionValue;
  return negative ? -minor : minor;
}

/// Formats integer minor units using the given currency's locale/symbol.
String formatMinorUnits(int minorUnits, Currency currency) {
  final factor = math.pow(10, currency.decimalDigits);
  return currency.format(minorUnits / factor);
}

String formatMinorUnitsForCode(int minorUnits, String currencyCode) =>
    formatMinorUnits(minorUnits, Currency.fromCode(currencyCode));

/// Converts minor units to a plain editable decimal string (no symbol).
String minorUnitsToInput(int minorUnits, Currency currency) {
  final factor = math.pow(10, currency.decimalDigits).toInt();
  final negative = minorUnits < 0;
  final abs = minorUnits.abs();
  final whole = abs ~/ factor;
  if (currency.decimalDigits == 0) {
    return '${negative ? '-' : ''}$whole';
  }
  final fraction = (abs % factor).toString().padLeft(
    currency.decimalDigits,
    '0',
  );
  return '${negative ? '-' : ''}$whole.$fraction';
}
