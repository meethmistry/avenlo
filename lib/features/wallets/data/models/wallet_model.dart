import 'package:flutter/foundation.dart';

import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/core/utils/id_generator.dart';

enum WalletType {
  cash('cash'),
  bank('bank'),
  upi('upi'),
  savings('savings'),
  investment('investment'),
  creditCard('credit_card'),
  debitCard('debit_card'),
  custom('custom');

  const WalletType(this.dbValue);
  final String dbValue;

  bool get isLiability => this == WalletType.creditCard;

  static WalletType fromDb(String value) =>
      WalletType.values.firstWhere((item) => item.dbValue == value);
}

const Object _unset = Object();

@immutable
class Wallet {
  Wallet({
    String? id,
    required this.name,
    required this.type,
    this.openingBalance = 0,
    this.creditLimit = 0,
    required this.currencyCode,
    this.icon,
    this.color,
    this.description,
    this.includeInTotal = true,
    this.isActive = true,
    int? createdAt,
    int? updatedAt,
    this.deletedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory Wallet.fromMap(Map<String, Object?> map) => Wallet(
    id: map['id'] as String,
    name: map['name'] as String,
    type: WalletType.fromDb(map['type'] as String),
    openingBalance: map['opening_balance'] as int,
    creditLimit: map['credit_limit'] as int? ?? 0,
    currencyCode: map['currency_code'] as String,
    icon: map['icon'] as String?,
    color: map['color'] as String?,
    description: map['description'] as String?,
    includeInTotal: (map['include_in_total'] as int) == 1,
    isActive: (map['is_active'] as int) == 1,
    createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int,
    deletedAt: map['deleted_at'] as int?,
  );

  final String id;
  final String name;
  final WalletType type;
  final int openingBalance;
  final int creditLimit;
  final String currencyCode;
  final String? icon;
  final String? color;
  final String? description;
  final bool includeInTotal;
  final bool isActive;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  static const int minNameLength = 1;
  static const int maxNameLength = 30;
  static const int maxDescriptionLength = 200;

  bool get isDeleted => deletedAt != null;

  bool get isCreditCard => type.isLiability;

  Wallet copyWith({
    String? id,
    String? name,
    WalletType? type,
    int? openingBalance,
    int? creditLimit,
    String? currencyCode,
    Object? icon = _unset,
    Object? color = _unset,
    Object? description = _unset,
    bool? includeInTotal,
    bool? isActive,
    int? createdAt,
    int? updatedAt,
    Object? deletedAt = _unset,
  }) => Wallet(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    openingBalance: openingBalance ?? this.openingBalance,
    creditLimit: creditLimit ?? this.creditLimit,
    currencyCode: currencyCode ?? this.currencyCode,
    icon: identical(icon, _unset) ? this.icon : icon as String?,
    color: identical(color, _unset) ? this.color : color as String?,
    description: identical(description, _unset)
        ? this.description
        : description as String?,
    includeInTotal: includeInTotal ?? this.includeInTotal,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, _unset)
        ? this.deletedAt
        : deletedAt as int?,
  );

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'type': type.dbValue,
    'opening_balance': openingBalance,
    'credit_limit': creditLimit,
    'currency_code': currencyCode,
    'icon': icon,
    'color': color,
    'description': description,
    'include_in_total': includeInTotal ? 1 : 0,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
  };
}

@immutable
class WalletBalance {
  const WalletBalance({
    required this.walletId,
    required this.name,
    required this.type,
    required this.currencyCode,
    required this.includeInTotal,
    required this.isActive,
    required this.isLiability,
    this.creditLimit = 0,
    this.assetBalance,
    this.liabilityBalance,
    int? creditBalance,
  }) : _creditBalance = creditBalance;

  factory WalletBalance.fromMap(Map<String, Object?> map) => WalletBalance(
    walletId: map['wallet_id'] as String,
    name: map['name'] as String,
    type: WalletType.fromDb(map['type'] as String),
    currencyCode: map['currency_code'] as String,
    includeInTotal: (map['include_in_total'] as int) == 1,
    isActive: (map['is_active'] as int) == 1,
    isLiability: (map['is_liability'] as int) == 1,
    creditLimit: map['credit_limit'] as int? ?? 0,
    assetBalance: map['asset_balance'] as int?,
    liabilityBalance: map['liability_balance'] as int?,
    creditBalance: map['credit_balance'] as int?,
  );

  final String walletId;
  final String name;
  final WalletType type;
  final String currencyCode;
  final bool includeInTotal;
  final bool isActive;
  final bool isLiability;
  final int creditLimit;
  final int? assetBalance;
  final int? liabilityBalance;
  final int? _creditBalance;

  int get balance =>
      isLiability ? (liabilityBalance ?? 0) : (assetBalance ?? 0);

  /// Credit card overpayment / credit balance, reported separately from
  /// outstanding debt. Falls back to zero when the view did not provide it.
  int get creditBalance =>
      isLiability ? (_creditBalance ?? 0) : 0;

  bool get hasCreditBalance => isLiability && creditBalance > 0;

  int get outstandingBalance => isLiability ? balance : 0;

  int get availableCredit => isLiability
      ? FinanceMath.creditCardAvailable(
          creditLimit: creditLimit,
          outstandingBalance: balance,
        )
      : 0;

  double get creditUtilization => isLiability
      ? FinanceMath.creditCardUtilization(
          creditLimit: creditLimit,
          outstandingBalance: balance,
        )
      : 0;

  double get creditUtilizationPercent => creditUtilization * 100;

  double get creditAvailableRatio => isLiability
      ? FinanceMath.creditCardAvailableRatio(
          creditLimit: creditLimit,
          outstandingBalance: balance,
        )
      : 0;

  double get creditAvailablePercent => creditAvailableRatio * 100;

  bool get isCreditOverLimit =>
      isLiability &&
      FinanceMath.creditCardOverLimit(
        creditLimit: creditLimit,
        outstandingBalance: balance,
      );
}
