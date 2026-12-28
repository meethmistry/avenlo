import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum BudgetPeriodType {
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly'),
  custom('custom');

  const BudgetPeriodType(this.dbValue);
  final String dbValue;

  static BudgetPeriodType fromDb(String value) =>
      BudgetPeriodType.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class Budget {
  Budget({
    String? id,
    required this.name,
    required this.amount,
    required this.currencyCode,
    required this.periodType,
    required this.startDate,
    this.endDate,
    this.alertPercentage = 80,
    this.isActive = true,
    int? createdAt,
    int? updatedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory Budget.fromMap(Map<String, Object?> map) => Budget(
    id: map['id'] as String,
    name: map['name'] as String,
    amount: map['amount'] as int,
    currencyCode: map['currency_code'] as String,
    periodType: BudgetPeriodType.fromDb(map['period_type'] as String),
    startDate: map['start_date'] as int,
    endDate: map['end_date'] as int?,
    alertPercentage: map['alert_percentage'] as int,
    isActive: (map['is_active'] as int) == 1,
    createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int,
  );

  final String id;
  final String name;
  final int amount;
  final String currencyCode;
  final BudgetPeriodType periodType;
  final int startDate;
  final int? endDate;
  final int alertPercentage;
  final bool isActive;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'amount': amount,
    'currency_code': currencyCode,
    'period_type': periodType.dbValue,
    'start_date': startDate,
    'end_date': endDate,
    'alert_percentage': alertPercentage,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

@immutable
class BudgetCategory {
  BudgetCategory({
    String? id,
    required this.budgetId,
    required this.categoryId,
    this.allocatedAmount,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory BudgetCategory.fromMap(Map<String, Object?> map) => BudgetCategory(
    id: map['id'] as String,
    budgetId: map['budget_id'] as String,
    categoryId: map['category_id'] as String,
    allocatedAmount: map['allocated_amount'] as int?,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String budgetId;
  final String categoryId;
  final int? allocatedAmount;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'budget_id': budgetId,
    'category_id': categoryId,
    'allocated_amount': allocatedAmount,
    'created_at': createdAt,
  };
}

@immutable
class BudgetSpending {
  const BudgetSpending({
    required this.budgetId,
    required this.name,
    required this.budgetAmount,
    required this.currencyCode,
    required this.spentAmount,
    required this.remainingAmount,
    required this.alertPercentage,
    required this.isActive,
  });

  factory BudgetSpending.fromMap(Map<String, Object?> map) => BudgetSpending(
    budgetId: map['budget_id'] as String,
    name: map['name'] as String,
    budgetAmount: map['budget_amount'] as int,
    currencyCode: map['currency_code'] as String,
    spentAmount: map['spent_amount'] as int,
    remainingAmount: map['remaining_amount'] as int,
    alertPercentage: map['alert_percentage'] as int,
    isActive: (map['is_active'] as int) == 1,
  );

  final String budgetId;
  final String name;
  final int budgetAmount;
  final String currencyCode;
  final int spentAmount;
  final int remainingAmount;
  final int alertPercentage;
  final bool isActive;
}
