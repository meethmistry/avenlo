import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

@immutable
class Currency {
  const Currency(
    this.code,
    this.name,
    this.symbol, {
    this.decimalDigits = 2,
    this.locale = 'en_US',
  });

  /// ISO 4217 code, e.g. USD. This is the only value that gets stored.
  final String code;
  final String name;
  final String symbol;

  /// Minor units: 0 for JPY/KRW/VND..., 3 for KWD/BHD/OMR...
  final int decimalDigits;

  /// Controls digit grouping (en_IN -> 1,23,456.00).
  final String locale;

  /// 999.5 -> ₹999.50; 1234.5 -> ₹1.23k; 1500000 -> ₹1.5m.
  /// Large amounts use compact k/m/b/t suffixes to avoid overflowing the UI.
  /// Letter symbols get a space: "CHF 1.23k".
  String format(num amount) {
    final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(symbol);
    final normalizedSymbol = needsSpace ? '$symbol\u00A0' : symbol;
    if (amount.abs() < 1000) {
      return NumberFormat.currency(
        locale: locale,
        symbol: normalizedSymbol,
        decimalDigits: decimalDigits,
      ).format(amount);
    }
    final sign = amount < 0 ? '-' : '';
    return '$sign$normalizedSymbol${_compactAmount(amount.abs())}';
  }

  String _compactAmount(num amount) {
    const units = <(num, String)>[
      (1000000000000, 't'),
      (1000000000, 'b'),
      (1000000, 'm'),
      (1000, 'k'),
    ];

    var index = units.indexWhere((unit) => amount >= unit.$1);
    final formatter = NumberFormat('0.##', locale);
    while (true) {
      final (divisor, suffix) = units[index];
      final rounded = (amount / divisor * 100).round() / 100;
      if (rounded >= 1000 && index > 0) {
        index--;
        continue;
      }
      return '${formatter.format(rounded)}$suffix';
    }
  }

  static const usd = Currency('USD', 'US Dollar', r'$');

  static const all = <Currency>[
    Currency('AED', 'UAE Dirham', 'AED'),
    Currency('AFN', 'Afghan Afghani', 'AFN'),
    Currency('ALL', 'Albanian Lek', 'ALL'),
    Currency('AMD', 'Armenian Dram', '֏'),
    Currency('ANG', 'Netherlands Antillean Guilder', 'ƒ'),
    Currency('AOA', 'Angolan Kwanza', 'Kz'),
    Currency('ARS', 'Argentine Peso', r'AR$'),
    Currency('AUD', 'Australian Dollar', r'A$'),
    Currency('AWG', 'Aruban Florin', 'Afl.'),
    Currency('AZN', 'Azerbaijani Manat', '₼'),
    Currency('BAM', 'Bosnia-Herzegovina Convertible Mark', 'KM'),
    Currency('BBD', 'Barbadian Dollar', r'Bds$'),
    Currency('BDT', 'Bangladeshi Taka', '৳', locale: 'en_IN'),
    Currency('BHD', 'Bahraini Dinar', 'BHD', decimalDigits: 3),
    Currency('BIF', 'Burundian Franc', 'FBu', decimalDigits: 0),
    Currency('BMD', 'Bermudian Dollar', r'BD$'),
    Currency('BND', 'Brunei Dollar', r'B$'),
    Currency('BOB', 'Bolivian Boliviano', 'Bs.'),
    Currency('BRL', 'Brazilian Real', r'R$'),
    Currency('BSD', 'Bahamian Dollar', r'B$'),
    Currency('BTN', 'Bhutanese Ngultrum', 'Nu.'),
    Currency('BWP', 'Botswana Pula', 'P'),
    Currency('BYN', 'Belarusian Ruble', 'Br'),
    Currency('BZD', 'Belize Dollar', r'BZ$'),
    Currency('CAD', 'Canadian Dollar', r'C$'),
    Currency('CDF', 'Congolese Franc', 'FC'),
    Currency('CHF', 'Swiss Franc', 'CHF'),
    Currency('CLP', 'Chilean Peso', r'CL$', decimalDigits: 0),
    Currency('CNY', 'Chinese Yuan', 'CN¥'),
    Currency('COP', 'Colombian Peso', r'CO$'),
    Currency('CRC', 'Costa Rican Colón', '₡'),
    Currency('CUP', 'Cuban Peso', r'CU$'),
    Currency('CVE', 'Cape Verdean Escudo', 'CVE'),
    Currency('CZK', 'Czech Koruna', 'Kč'),
    Currency('DJF', 'Djiboutian Franc', 'Fdj', decimalDigits: 0),
    Currency('DKK', 'Danish Krone', 'kr'),
    Currency('DOP', 'Dominican Peso', r'RD$'),
    Currency('DZD', 'Algerian Dinar', 'DA'),
    Currency('EGP', 'Egyptian Pound', 'E£'),
    Currency('ERN', 'Eritrean Nakfa', 'Nfk'),
    Currency('ETB', 'Ethiopian Birr', 'ETB'),
    Currency('EUR', 'Euro', '€'),
    Currency('FJD', 'Fijian Dollar', r'FJ$'),
    Currency('FKP', 'Falkland Islands Pound', 'FK£'),
    Currency('GBP', 'British Pound', '£'),
    Currency('GEL', 'Georgian Lari', '₾'),
    Currency('GHS', 'Ghanaian Cedi', 'GH₵'),
    Currency('GIP', 'Gibraltar Pound', 'GI£'),
    Currency('GMD', 'Gambian Dalasi', 'D'),
    Currency('GNF', 'Guinean Franc', 'FG', decimalDigits: 0),
    Currency('GTQ', 'Guatemalan Quetzal', 'Q'),
    Currency('GYD', 'Guyanese Dollar', r'G$'),
    Currency('HKD', 'Hong Kong Dollar', r'HK$'),
    Currency('HNL', 'Honduran Lempira', 'HNL'),
    Currency('HTG', 'Haitian Gourde', 'HTG'),
    Currency('HUF', 'Hungarian Forint', 'Ft'),
    Currency('IDR', 'Indonesian Rupiah', 'Rp', decimalDigits: 0),
    Currency('ILS', 'Israeli New Shekel', '₪'),
    Currency('INR', 'Indian Rupee', '₹', locale: 'en_IN'),
    Currency('IQD', 'Iraqi Dinar', 'IQD', decimalDigits: 3),
    Currency('IRR', 'Iranian Rial', 'IRR', decimalDigits: 0),
    Currency('ISK', 'Icelandic Króna', 'ISK', decimalDigits: 0),
    Currency('JMD', 'Jamaican Dollar', r'J$'),
    Currency('JOD', 'Jordanian Dinar', 'JOD', decimalDigits: 3),
    Currency('JPY', 'Japanese Yen', '¥', decimalDigits: 0),
    Currency('KES', 'Kenyan Shilling', 'KSh'),
    Currency('KGS', 'Kyrgyzstani Som', 'KGS'),
    Currency('KHR', 'Cambodian Riel', '៛'),
    Currency('KMF', 'Comorian Franc', 'CF', decimalDigits: 0),
    Currency('KPW', 'North Korean Won', 'KPW'),
    Currency('KRW', 'South Korean Won', '₩', decimalDigits: 0),
    Currency('KWD', 'Kuwaiti Dinar', 'KWD', decimalDigits: 3),
    Currency('KYD', 'Cayman Islands Dollar', r'CI$'),
    Currency('KZT', 'Kazakhstani Tenge', '₸'),
    Currency('LAK', 'Lao Kip', '₭'),
    Currency('LBP', 'Lebanese Pound', 'LBP'),
    Currency('LKR', 'Sri Lankan Rupee', 'Rs', locale: 'en_IN'),
    Currency('LRD', 'Liberian Dollar', r'L$'),
    Currency('LSL', 'Lesotho Loti', 'LSL'),
    Currency('LYD', 'Libyan Dinar', 'LYD', decimalDigits: 3),
    Currency('MAD', 'Moroccan Dirham', 'MAD'),
    Currency('MDL', 'Moldovan Leu', 'MDL'),
    Currency('MGA', 'Malagasy Ariary', 'Ar'),
    Currency('MKD', 'Macedonian Denar', 'ден'),
    Currency('MMK', 'Myanmar Kyat', 'K'),
    Currency('MNT', 'Mongolian Tögrög', '₮'),
    Currency('MOP', 'Macanese Pataca', r'MOP$'),
    Currency('MRU', 'Mauritanian Ouguiya', 'UM'),
    Currency('MUR', 'Mauritian Rupee', 'MUR'),
    Currency('MVR', 'Maldivian Rufiyaa', 'MVR'),
    Currency('MWK', 'Malawian Kwacha', 'MK'),
    Currency('MXN', 'Mexican Peso', r'MX$'),
    Currency('MYR', 'Malaysian Ringgit', 'RM'),
    Currency('MZN', 'Mozambican Metical', 'MT'),
    Currency('NAD', 'Namibian Dollar', r'N$'),
    Currency('NGN', 'Nigerian Naira', '₦'),
    Currency('NIO', 'Nicaraguan Córdoba', 'NIO'),
    Currency('NOK', 'Norwegian Krone', 'kr'),
    Currency('NPR', 'Nepalese Rupee', 'NPR', locale: 'en_IN'),
    Currency('NZD', 'New Zealand Dollar', r'NZ$'),
    Currency('OMR', 'Omani Rial', 'OMR', decimalDigits: 3),
    Currency('PAB', 'Panamanian Balboa', r'B/.'),
    Currency('PEN', 'Peruvian Sol', r'S/'),
    Currency('PGK', 'Papua New Guinean Kina', 'PGK'),
    Currency('PHP', 'Philippine Peso', '₱'),
    Currency('PKR', 'Pakistani Rupee', 'Rs', locale: 'en_IN'),
    Currency('PLN', 'Polish Złoty', 'zł'),
    Currency('PYG', 'Paraguayan Guaraní', '₲', decimalDigits: 0),
    Currency('QAR', 'Qatari Riyal', 'QAR'),
    Currency('RON', 'Romanian Leu', 'lei'),
    Currency('RSD', 'Serbian Dinar', 'RSD'),
    Currency('RUB', 'Russian Ruble', '₽'),
    Currency('RWF', 'Rwandan Franc', 'RF', decimalDigits: 0),
    Currency('SAR', 'Saudi Riyal', 'SAR'),
    Currency('SBD', 'Solomon Islands Dollar', r'SI$'),
    Currency('SCR', 'Seychellois Rupee', 'SCR'),
    Currency('SDG', 'Sudanese Pound', 'SDG'),
    Currency('SEK', 'Swedish Krona', 'kr'),
    Currency('SGD', 'Singapore Dollar', r'S$'),
    Currency('SHP', 'Saint Helena Pound', 'SH£'),
    Currency('SLE', 'Sierra Leonean Leone', 'Le'),
    Currency('SOS', 'Somali Shilling', 'Sh'),
    Currency('SRD', 'Surinamese Dollar', r'Sr$'),
    Currency('SSP', 'South Sudanese Pound', 'SSP'),
    Currency('STN', 'São Tomé and Príncipe Dobra', 'Db'),
    Currency('SYP', 'Syrian Pound', 'SYP'),
    Currency('SZL', 'Eswatini Lilangeni', 'E'),
    Currency('THB', 'Thai Baht', '฿'),
    Currency('TJS', 'Tajikistani Somoni', 'TJS'),
    Currency('TMT', 'Turkmenistani Manat', 'TMT'),
    Currency('TND', 'Tunisian Dinar', 'TND', decimalDigits: 3),
    Currency('TOP', 'Tongan Paʻanga', r'T$'),
    Currency('TRY', 'Turkish Lira', '₺'),
    Currency('TTD', 'Trinidad and Tobago Dollar', r'TT$'),
    Currency('TWD', 'New Taiwan Dollar', r'NT$'),
    Currency('TZS', 'Tanzanian Shilling', 'TSh'),
    Currency('UAH', 'Ukrainian Hryvnia', '₴'),
    Currency('UGX', 'Ugandan Shilling', 'USh', decimalDigits: 0),
    usd,
    Currency('UYU', 'Uruguayan Peso', r'UY$'),
    Currency('UZS', 'Uzbekistani Som', 'UZS'),
    Currency('VES', 'Venezuelan Bolívar', 'VES'),
    Currency('VND', 'Vietnamese Dong', '₫', decimalDigits: 0),
    Currency('VUV', 'Vanuatu Vatu', 'VT', decimalDigits: 0),
    Currency('WST', 'Samoan Tala', r'WS$'),
    Currency('XAF', 'Central African CFA Franc', 'FCFA', decimalDigits: 0),
    Currency('XCD', 'East Caribbean Dollar', r'EC$'),
    Currency('XOF', 'West African CFA Franc', 'CFA', decimalDigits: 0),
    Currency('XPF', 'CFP Franc', 'CFP', decimalDigits: 0),
    Currency('YER', 'Yemeni Rial', 'YER'),
    Currency('ZAR', 'South African Rand', 'R'),
    Currency('ZMW', 'Zambian Kwacha', 'ZK'),
    Currency('ZWG', 'Zimbabwe Gold', 'ZiG'),
  ];

  /// Shown first in the picker when the search box is empty.
  static const popularCodes = ['USD', 'EUR', 'GBP', 'INR', 'JPY', 'AUD', 'CAD'];

  /// Returns null when no code is saved or the code is unknown.
  static Currency? fromCodeOrNull(String? code) {
    if (code == null) return null;
    for (final currency in all) {
      if (currency.code == code) return currency;
    }
    return null;
  }

  /// Falls back to USD if nothing is saved or the code is unknown.
  static Currency fromCode(String? code) => fromCodeOrNull(code) ?? usd;

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
