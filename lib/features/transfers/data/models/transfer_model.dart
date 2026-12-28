import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

@immutable
class TransferRecord {
  TransferRecord({
    String? id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    required this.currencyCode,
    required this.transferDate,
    this.note,
    int? createdAt,
    int? updatedAt,
    this.deletedAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs(),
       updatedAt = updatedAt ?? createdAt ?? AppClock.nowMs();

  factory TransferRecord.fromMap(Map<String, Object?> map) => TransferRecord(
    id: map['id'] as String,
    fromWalletId: map['from_wallet_id'] as String,
    toWalletId: map['to_wallet_id'] as String,
    amount: map['amount'] as int,
    currencyCode: map['currency_code'] as String,
    transferDate: map['transfer_date'] as int,
    note: map['note'] as String?,
    createdAt: map['created_at'] as int,
    updatedAt: map['updated_at'] as int,
    deletedAt: map['deleted_at'] as int?,
  );

  final String id;
  final String fromWalletId;
  final String toWalletId;
  final int amount;
  final String currencyCode;
  final int transferDate;
  final String? note;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  static const int maxNoteLength = 200;

  bool get isDeleted => deletedAt != null;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'from_wallet_id': fromWalletId,
    'to_wallet_id': toWalletId,
    'amount': amount,
    'currency_code': currencyCode,
    'transfer_date': transferDate,
    'note': note,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
  };
}
