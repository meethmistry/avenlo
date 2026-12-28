import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';

import '../models/tag_model.dart';

class TagRepository {
  TagRepository(this._database);

  final AppDatabase _database;

  Future<List<Tag>> getAll() async {
    final db = await _database.database;
    final rows = await db.query('tags', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Tag.fromMap).toList(growable: false);
  }

  Future<Tag> create(Tag tag) async {
    final db = await _database.database;
    await db.insert('tags', tag.toMap());
    return tag;
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Tag>> getForTransaction(String transactionId) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*
      FROM tags t
      INNER JOIN transaction_tags tt ON tt.tag_id = t.id
      WHERE tt.transaction_id = ?
      ORDER BY t.name COLLATE NOCASE ASC
      ''',
      [transactionId],
    );
    return rows.map(Tag.fromMap).toList(growable: false);
  }

  Future<void> assign(String transactionId, String tagId) async {
    final db = await _database.database;
    await db.insert('transaction_tags', {
      'transaction_id': transactionId,
      'tag_id': tagId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> unassign(String transactionId, String tagId) async {
    final db = await _database.database;
    await db.delete(
      'transaction_tags',
      where: 'transaction_id = ? AND tag_id = ?',
      whereArgs: [transactionId, tagId],
    );
  }

  Future<void> replaceForTransaction(
    String transactionId,
    Set<String> tagIds,
  ) async {
    await _database.transaction((txn) async {
      await txn.delete(
        'transaction_tags',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );
      for (final tagId in tagIds) {
        await txn.insert('transaction_tags', {
          'transaction_id': transactionId,
          'tag_id': tagId,
        });
      }
    });
  }
}
