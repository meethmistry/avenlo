import 'package:avenlo/core/database/app_database.dart';

import '../models/attachment_model.dart';

class AttachmentRepository {
  AttachmentRepository(this._database);

  final AppDatabase _database;

  Future<List<Attachment>> getForTransaction(String transactionId) async {
    final db = await _database.database;
    final rows = await db.query(
      'attachments',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'created_at ASC',
    );
    return rows.map(Attachment.fromMap).toList(growable: false);
  }

  Future<Attachment> create(Attachment attachment) async {
    final db = await _database.database;
    await db.insert('attachments', attachment.toMap());
    return attachment;
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('attachments', where: 'id = ?', whereArgs: [id]);
  }
}
