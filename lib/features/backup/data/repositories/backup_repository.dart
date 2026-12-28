import 'package:avenlo/core/database/app_database.dart';

import '../models/backup_history_model.dart';

class BackupRepository {
  BackupRepository(this._database);

  final AppDatabase _database;

  Future<List<BackupHistory>> getAll({int limit = 100}) async {
    final db = await _database.database;
    final rows = await db.query(
      'backup_history',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(BackupHistory.fromMap).toList(growable: false);
  }

  Future<BackupHistory> create(BackupHistory backup) async {
    final db = await _database.database;
    await db.insert('backup_history', backup.toMap());
    return backup;
  }

  Future<void> updateStatus(
    String id, {
    required BackupStatus status,
    String? filePath,
    int? fileSize,
  }) async {
    final db = await _database.database;
    final updates = <String, Object?>{'status': status.dbValue};
    if (filePath != null) updates['file_path'] = filePath;
    if (fileSize != null) updates['file_size'] = fileSize;
    await db.update(
      'backup_history',
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('backup_history', where: 'id = ?', whereArgs: [id]);
  }
}
