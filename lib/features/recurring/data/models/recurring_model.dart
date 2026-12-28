import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum RecurringFrequency {
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  const RecurringFrequency(this.dbValue);
  final String dbValue;

  static RecurringFrequency fromDb(String value) =>
      RecurringFrequency.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class RecurringTransaction {
  RecurringTransaction({
    String? id,
    required this.type,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.walletId,
    required this.frequency,
    required this.interval,
    required this.startDate,
    this.endDate,
    required this.nextOccurrence,
    this.autoCreate = false,
    this.isActive = true,
    int? createdAt,
    int? updatedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory RecurringTransaction.fromMap(Map<String, Object?> map) =>
      RecurringTransaction(
        id: map['id'] as String,
        type: TransactionRecurringType.fromDb(map['type'] as String),
        title: map['title'] as String,
        amount: map['amount'] as int,
        categoryId: map['category_id'] as String,
        walletId: map['wallet_id'] as String,
        frequency: RecurringFrequency.fromDb(map['frequency'] as String),
        interval: map['interval'] as int,
        startDate: map['start_date'] as int,
        endDate: map['end_date'] as int?,
        nextOccurrence: map['next_occurrence'] as int,
        autoCreate: (map['auto_create'] as int) == 1,
        isActive: (map['is_active'] as int) == 1,
        createdAt: map['created_at'] as int,
        updatedAt: map['updated_at'] as int,
      );

  final String id;
  final TransactionRecurringType type;
  final String title;
  final int amount;
  final String categoryId;
  final String walletId;
  final RecurringFrequency frequency;
  final int interval;
  final int startDate;
  final int? endDate;
  final int nextOccurrence;
  final bool autoCreate;
  final bool isActive;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'type': type.dbValue,
    'title': title,
    'amount': amount,
    'category_id': categoryId,
    'wallet_id': walletId,
    'frequency': frequency.dbValue,
    'interval': interval,
    'start_date': startDate,
    'end_date': endDate,
    'next_occurrence': nextOccurrence,
    'auto_create': autoCreate ? 1 : 0,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

/// Mirrors transactions.type without coupling the model to that feature.
enum TransactionRecurringType {
  income('income'),
  expense('expense');

  const TransactionRecurringType(this.dbValue);
  final String dbValue;

  static TransactionRecurringType fromDb(String value) =>
      TransactionRecurringType.values.firstWhere(
        (item) => item.dbValue == value,
      );
}
