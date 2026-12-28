import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum SavingsGoalStatus {
  active('active'),
  completed('completed'),
  paused('paused'),
  cancelled('cancelled');

  const SavingsGoalStatus(this.dbValue);
  final String dbValue;

  static SavingsGoalStatus fromDb(String value) =>
      SavingsGoalStatus.values.firstWhere((item) => item.dbValue == value);
}

enum SavingsContributionType {
  contribution('contribution'),
  withdrawal('withdrawal');

  const SavingsContributionType(this.dbValue);
  final String dbValue;

  static SavingsContributionType fromDb(String value) => SavingsContributionType
      .values
      .firstWhere((item) => item.dbValue == value);
}

@immutable
class SavingsGoal {
  SavingsGoal({
    String? id,
    required this.name,
    required this.targetAmount,
    required this.currencyCode,
    this.targetDate,
    this.description,
    this.icon,
    required this.status,
    int? createdAt,
    int? updatedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory SavingsGoal.fromMap(Map<String, Object?> map) => SavingsGoal(
    id: map['id'] as String,
    name: map['name'] as String,
    targetAmount: map['target_amount'] as int,
    currencyCode: map['currency_code'] as String,
    targetDate: map['target_date'] as int?,
    description: map['description'] as String?,
    icon: map['icon'] as String?,
    status: SavingsGoalStatus.fromDb(map['status'] as String),
    createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int,
  );

  final String id;
  final String name;
  final int targetAmount;
  final String currencyCode;
  final int? targetDate;
  final String? description;
  final String? icon;
  final SavingsGoalStatus status;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'target_amount': targetAmount,
    'currency_code': currencyCode,
    'target_date': targetDate,
    'description': description,
    'icon': icon,
    'status': status.dbValue,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

@immutable
class SavingsContribution {
  SavingsContribution({
    String? id,
    required this.goalId,
    this.walletId,
    required this.type,
    required this.amount,
    required this.contributionDate,
    this.note,
    int? createdAt,
    int? updatedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory SavingsContribution.fromMap(Map<String, Object?> map) =>
      SavingsContribution(
        id: map['id'] as String,
        goalId: map['goal_id'] as String,
        walletId: map['wallet_id'] as String?,
        type: SavingsContributionType.fromDb(map['type'] as String),
        amount: map['amount'] as int,
        contributionDate: map['contribution_date'] as int,
        note: map['note'] as String?,
        createdAt: map['created_at'] as int,
        updatedAt: map['updated_at'] as int,
      );

  final String id;
  final String goalId;
  final String? walletId;
  final SavingsContributionType type;
  final int amount;
  final int contributionDate;
  final String? note;
  final int createdAt;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'goal_id': goalId,
    'wallet_id': walletId,
    'type': type.dbValue,
    'amount': amount,
    'contribution_date': contributionDate,
    'note': note,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

@immutable
class SavingsGoalProgress {
  const SavingsGoalProgress({
    required this.goalId,
    required this.name,
    required this.targetAmount,
    required this.currencyCode,
    required this.status,
    required this.totalContributions,
    required this.totalWithdrawals,
    required this.currentSavings,
    required this.remainingToTarget,
  });

  factory SavingsGoalProgress.fromMap(Map<String, Object?> map) =>
      SavingsGoalProgress(
        goalId: map['goal_id'] as String,
        name: map['name'] as String,
        targetAmount: map['target_amount'] as int,
        currencyCode: map['currency_code'] as String,
        status: SavingsGoalStatus.fromDb(map['status'] as String),
        totalContributions: map['total_contributions'] as int,
        totalWithdrawals: map['total_withdrawals'] as int,
        currentSavings: map['current_savings'] as int,
        remainingToTarget: map['remaining_to_target'] as int,
      );

  final String goalId;
  final String name;
  final int targetAmount;
  final String currencyCode;
  final SavingsGoalStatus status;
  final int totalContributions;
  final int totalWithdrawals;
  final int currentSavings;
  final int remainingToTarget;
}
