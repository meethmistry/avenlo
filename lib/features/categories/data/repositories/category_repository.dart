import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';

import '../models/category_exceptions.dart';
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
    if (!includeInactive) {
      conditions.add('is_active = 1');
      // Children of an inactive parent stay active in storage but are hidden
      // from active-only queries and pickers until the parent is reactivated.
      conditions.add(
        '(parent_id IS NULL OR EXISTS ('
        'SELECT 1 FROM categories AS parent '
        'WHERE parent.id = categories.parent_id AND parent.is_active = 1'
        '))',
      );
    }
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
    return _findById(db, id);
  }

  Future<Category> create(Category category) async {
    return _database.transaction((txn) async {
      final existingById = await _findById(txn, category.id);
      if (existingById != null) {
        throw const CategoryValidationException(CategoryStrings.duplicateName);
      }
      final prepared = await _validateAndPrepare(txn, category);
      await txn.insert('categories', prepared.toMap());
      return prepared;
    });
  }

  Future<Category> update(Category category) async {
    return _database.transaction((txn) async {
      final existing = await _findById(txn, category.id);
      if (existing == null) throw CategoryNotFoundException(category.id);

      final prepared = await _validateAndPrepare(
        txn,
        category,
        existing: existing,
      );
      final updated = Category.fromMap(<String, Object?>{
        ...prepared.toMap(),
        'id': existing.id,
        'is_default': existing.isDefault ? 1 : 0,
        'is_active': existing.isActive ? 1 : 0,
        'created_at': existing.createdAt,
        'updated_at': AppClock.nowMs(),
      });
      await txn.update(
        'categories',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [existing.id],
      );
      return updated;
    });
  }

  Future<void> setActive(String id, {required bool isActive}) async {
    await _database.transaction((txn) async {
      final existing = await _findById(txn, id);
      if (existing == null) throw CategoryNotFoundException(id);
      if (isActive) {
        await _ensureNoActiveSiblingClash(txn, existing);
      }
      await txn.update(
        'categories',
        <String, Object?>{
          'is_active': isActive ? 1 : 0,
          'updated_at': AppClock.nowMs(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Deletes a user-created category that has no children and no usage.
  ///
  /// Usage includes soft-deleted/restorable transactions, recurring
  /// transactions and budget links.
  Future<void> delete(String id) async {
    await _database.transaction((txn) async {
      final existing = await _findById(txn, id);
      if (existing == null) throw CategoryNotFoundException(id);
      final usage = await _getUsageInfo(txn, id);

      if (existing.isDefault) {
        throw CategoryDeletionNotAllowedException(
          reason: CategoryDeletionBlockReason.defaultCategory,
          usage: usage,
          categoryName: existing.name,
        );
      }
      if (usage.childCount > 0) {
        throw CategoryDeletionNotAllowedException(
          reason: CategoryDeletionBlockReason.hasChildren,
          usage: usage,
          categoryName: existing.name,
        );
      }
      if (usage.isUsed) {
        throw CategoryDeletionNotAllowedException(
          reason: CategoryDeletionBlockReason.inUse,
          usage: usage,
          categoryName: existing.name,
        );
      }

      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<CategoryUsageInfo> getUsageInfo(String id) async {
    final db = await _database.database;
    return _getUsageInfo(db, id);
  }

  /// Category ids referenced by any transaction (including soft-deleted),
  /// recurring transaction or budget.
  Future<Set<String>> getUsedCategoryIds() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT category_id FROM transactions WHERE category_id IS NOT NULL
      UNION
      SELECT category_id FROM recurring_transactions
        WHERE category_id IS NOT NULL
      UNION
      SELECT category_id FROM budget_categories WHERE category_id IS NOT NULL
    ''');
    return rows.map((row) => row['category_id'] as String).toSet();
  }

  Future<Category?> _findById(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<Category> _validateAndPrepare(
    DatabaseExecutor db,
    Category category, {
    Category? existing,
  }) async {
    final name = category.name.trim();
    if (name.isEmpty) {
      throw const CategoryValidationException(CategoryStrings.nameRequired);
    }
    if (name.length > Category.maxNameLength) {
      throw const CategoryValidationException(CategoryStrings.nameTooLong);
    }

    final rawParentId = category.parentId?.trim();
    final parentId = (rawParentId == null || rawParentId.isEmpty)
        ? null
        : rawParentId;

    if (parentId != null) {
      if (parentId == category.id) {
        throw const CategoryValidationException(CategoryStrings.selfParent);
      }
      final parent = await _findById(db, parentId);
      if (parent == null) {
        throw const CategoryValidationException(CategoryStrings.parentNotFound);
      }
      if (parent.parentId != null) {
        throw const CategoryValidationException(CategoryStrings.maxTwoLevels);
      }
      if (parent.type != category.type) {
        throw const CategoryValidationException(
          CategoryStrings.parentTypeMismatch,
        );
      }
    }

    // Subcategories do not have a description; main categories keep the
    // optional description with the shared maximum length.
    final String? description;
    if (parentId != null) {
      description = null;
    } else {
      final rawDescription = category.description?.trim();
      if (rawDescription != null &&
          rawDescription.length > Category.maxDescriptionLength) {
        throw const CategoryValidationException(
          CategoryStrings.descriptionTooLong,
        );
      }
      description = (rawDescription == null || rawDescription.isEmpty)
          ? null
          : rawDescription;
    }

    if (existing != null) {
      final childCount = await _countChildren(db, existing.id);
      if (childCount > 0 && parentId != null) {
        throw const CategoryValidationException(
          CategoryStrings.categoryWithChildrenCannotMove,
        );
      }
      if (existing.type != category.type) {
        if (childCount > 0) {
          throw const CategoryValidationException(
            CategoryStrings.cannotChangeTypeWithChildren,
          );
        }
        final usage = await _getUsageInfo(db, existing.id);
        if (usage.isUsed) {
          throw const CategoryValidationException(
            CategoryStrings.cannotChangeTypeUsed,
          );
        }
      }
    }

    final excludeId = existing?.id ?? category.id;
    final nameConflicts = parentId == null
        ? await db.query(
            'categories',
            columns: ['id'],
            where:
                'type = ? AND parent_id IS NULL '
                'AND lower(trim(name)) = lower(?) AND id <> ?',
            whereArgs: [category.type.dbValue, name, excludeId],
            limit: 1,
          )
        : await db.query(
            'categories',
            columns: ['id'],
            where:
                'type = ? AND parent_id = ? '
                'AND lower(trim(name)) = lower(?) AND id <> ?',
            whereArgs: [category.type.dbValue, parentId, name, excludeId],
            limit: 1,
          );
    if (nameConflicts.isNotEmpty) {
      throw const CategoryValidationException(CategoryStrings.duplicateName);
    }

    return category.copyWith(
      name: name,
      description: description,
      parentId: parentId,
    );
  }

  Future<void> _ensureNoActiveSiblingClash(
    DatabaseExecutor db,
    Category category,
  ) async {
    final name = category.name.trim();
    final rows = category.parentId == null
        ? await db.query(
            'categories',
            columns: ['id'],
            where:
                'type = ? AND parent_id IS NULL AND is_active = 1 '
                'AND lower(trim(name)) = lower(?) AND id <> ?',
            whereArgs: [category.type.dbValue, name, category.id],
            limit: 1,
          )
        : await db.query(
            'categories',
            columns: ['id'],
            where:
                'type = ? AND parent_id = ? AND is_active = 1 '
                'AND lower(trim(name)) = lower(?) AND id <> ?',
            whereArgs: [
              category.type.dbValue,
              category.parentId,
              name,
              category.id,
            ],
            limit: 1,
          );
    if (rows.isNotEmpty) {
      throw CategoryValidationException(CategoryStrings.activeNameClash(name));
    }
  }

  Future<int> _countChildren(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS child_count FROM categories WHERE parent_id = ?',
      [id],
    );
    return (rows.first['child_count'] as int?) ?? 0;
  }

  Future<CategoryUsageInfo> _getUsageInfo(
    DatabaseExecutor db,
    String id,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM transactions WHERE category_id = ?) AS tx_count,
        (SELECT COUNT(*) FROM recurring_transactions
          WHERE category_id = ?) AS recurring_count,
        (SELECT COUNT(*) FROM budget_categories
          WHERE category_id = ?) AS budget_count,
        (SELECT COUNT(*) FROM categories WHERE parent_id = ?) AS child_count
      ''',
      [id, id, id, id],
    );
    final row = rows.first;
    return CategoryUsageInfo(
      transactionCount: (row['tx_count'] as int?) ?? 0,
      recurringCount: (row['recurring_count'] as int?) ?? 0,
      budgetCount: (row['budget_count'] as int?) ?? 0,
      childCount: (row['child_count'] as int?) ?? 0,
    );
  }
}
