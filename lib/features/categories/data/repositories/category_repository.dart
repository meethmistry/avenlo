import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/category_model.dart';

class CategoryRepository {
  CategoryRepository(this._database);

  final AppDatabase _database;

  Future<List<Category>> getAll({
    CategoryType? type,
    String? parentId,
    bool includeInactive = false,
  }) async {
    final db = await _database.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (!includeInactive) conditions.add('is_active = 1');
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.dbValue);
    }
    if (parentId != null) {
      conditions.add('parent_id = ?');
      args.add(parentId);
    }

    final rows = await db.query(
      'categories',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC, name COLLATE NOCASE ASC',
    );
    return rows.map(Category.fromMap).toList(growable: false);
  }

  Future<Category?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<Category> create(Category category) async {
    final db = await _database.database;
    await db.insert('categories', category.toMap());
    return category;
  }

  Future<Category> update(Category category) async {
    final db = await _database.database;
    final updated = Category.fromMap({
      ...category.toMap(),
      'updated_at': AppClock.nowMs(),
    });
    await db.update(
      'categories',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
    return updated;
  }

  Future<void> setActive(String id, {required bool isActive}) async {
    final db = await _database.database;
    await db.update(
      'categories',
      {'is_active': isActive ? 1 : 0, 'updated_at': AppClock.nowMs()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Hard delete is blocked by RESTRICT when transactions, budgets or
  /// recurring rules still reference this category.
  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
