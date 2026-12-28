import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum TransactionType {
  income('income'),
  expense('expense');

  const TransactionType(this.dbValue);
  final String dbValue;

  static TransactionType fromDb(String value) =>
      TransactionType.values.firstWhere((item) => item.dbValue == value);
}

enum PaymentMethod {
  cash('cash'),
  upi('upi'),
  bankTransfer('bank_transfer'),
  debitCard('debit_card'),
  creditCard('credit_card'),
  netBanking('net_banking'),
  other('other');

  const PaymentMethod(this.dbValue);
  final String dbValue;

  static PaymentMethod fromDb(String value) =>
      PaymentMethod.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class TransactionRecord {
  TransactionRecord({
    String? id,
    required this.type,
    required this.title,
    required this.amount,
    required this.currencyCode,
    required this.categoryId,
    required this.walletId,
    required this.paymentMethod,
    required this.transactionDate,
    this.description,
    this.notes,
    this.recurringId,
    this.isCleared = true,
    int? createdAt,
    int? updatedAt,
    this.deletedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory TransactionRecord.fromMap(Map<String, Object?> map) =>
      TransactionRecord(
        id: map['id'] as String,
        type: TransactionType.fromDb(map['type'] as String),
        title: map['title'] as String,
        amount: map['amount'] as int,
        currencyCode: map['currency_code'] as String,
        categoryId: map['category_id'] as String,
        walletId: map['wallet_id'] as String,
        paymentMethod: PaymentMethod.fromDb(map['payment_method'] as String),
        transactionDate: map['transaction_date'] as int,
        description: map['description'] as String?,
        notes: map['notes'] as String?,
        recurringId: map['recurring_id'] as String?,
        isCleared: (map['is_cleared'] as int) == 1,
        createdAt: map['created_at'] as int,
        updatedAt: map['updated_at'] as int,
        deletedAt: map['deleted_at'] as int?,
      );

  final String id;
  final TransactionType type;
  final String title;
  final int amount;
  final String currencyCode;
  final String categoryId;
  final String walletId;
  final PaymentMethod paymentMethod;
  final int transactionDate;
  final String? description;
  final String? notes;
  final String? recurringId;
  final bool isCleared;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  static const int maxDescriptionLength = 200;
  static const int maxNotesLength = 200;

  bool get isDeleted => deletedAt != null;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'type': type.dbValue,
    'title': title,
    'amount': amount,
    'currency_code': currencyCode,
    'category_id': categoryId,
    'wallet_id': walletId,
    'payment_method': paymentMethod.dbValue,
    'transaction_date': transactionDate,
    'description': description,
    'notes': notes,
    'recurring_id': recurringId,
    'is_cleared': isCleared ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
  };
}

@immutable
class TransactionTotals {
  const TransactionTotals({
    required this.currencyCode,
    required this.income,
    required this.expense,
  });

  final String currencyCode;
  final int income;
  final int expense;

  int get netSavings => income - expense;
}
