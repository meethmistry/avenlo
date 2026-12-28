import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum AuditAction {
  create('create'),
  update('update'),
  delete('delete'),
  restore('restore');

  const AuditAction(this.dbValue);
  final String dbValue;

  static AuditAction fromDb(String value) =>
      AuditAction.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class AuditLog {
  AuditLog({
    String? id,
    required this.entityType,
    required this.entityId,
    required this.action,
    this.oldData,
    this.newData,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory AuditLog.fromMap(Map<String, Object?> map) => AuditLog(
    id: map['id'] as String,
    entityType: map['entity_type'] as String,
    entityId: map['entity_id'] as String,
    action: AuditAction.fromDb(map['action'] as String),
    oldData: map['old_data'] as String?,
    newData: map['new_data'] as String?,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String entityType;
  final String entityId;
  final AuditAction action;
  final String? oldData;
  final String? newData;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'entity_type': entityType,
    'entity_id': entityId,
    'action': action.dbValue,
    'old_data': oldData,
    'new_data': newData,
    'created_at': createdAt,
  };
}
