import 'dart:convert';

import 'package:avenlo/core/database/app_database.dart';

import '../models/audit_log_model.dart';

class AuditLogRepository {
  AuditLogRepository(this._database);

  final AppDatabase _database;

  Future<AuditLog> log({
    required String entityType,
    required String entityId,
    required AuditAction action,
    Map<String, Object?>? oldData,
    Map<String, Object?>? newData,
  }) async {
    final db = await _database.database;
    final entry = AuditLog(
      entityType: entityType,
      entityId: entityId,
      action: action,
      oldData: oldData == null ? null : jsonEncode(oldData),
      newData: newData == null ? null : jsonEncode(newData),
    );
    await db.insert('audit_logs', entry.toMap());
    return entry;
  }

  Future<List<AuditLog>> getAll({
    String? entityType,
    String? entityId,
    int limit = 200,
  }) async {
    final db = await _database.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (entityType != null) {
      conditions.add('entity_type = ?');
      args.add(entityType);
    }
    if (entityId != null) {
      conditions.add('entity_id = ?');
      args.add(entityId);
    }
    final rows = await db.query(
      'audit_logs',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(AuditLog.fromMap).toList(growable: false);
  }
}
