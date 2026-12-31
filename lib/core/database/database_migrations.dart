import 'package:sqflite/sqflite.dart';

import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'schema/database_schema_v1.dart';

/// Runs schema creation and future version upgrades.
class DatabaseMigrations {
  const DatabaseMigrations._();

  static Future<void> onCreate(Database db, int version) async {
    for (final statement in schemaStatementsV1) {
      await db.execute(statement);
    }
    await DefaultCategories.seed(db);
  }

  /// Empty until post-release schema migrations are added.
  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {}

  /// Repairs databases created before `payment_method` was removed from the v1
  /// schema. The schema version did not change, so SQLite will not invoke
  /// [onUpgrade]; rebuild the table in place while keeping existing rows.
  static Future<void> onOpen(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(transactions)');
    if (columns.isEmpty ||
        !columns.any((row) => row['name'] == 'payment_method')) {
      await _clearSubcategoryDescriptions(db);
      return;
    }

    final createTable = schemaStatementsV1.firstWhere(
      (statement) => statement.contains('CREATE TABLE transactions ('),
    );
    final createReplacementTable = createTable.replaceFirst(
      'CREATE TABLE transactions',
      'CREATE TABLE transactions_new',
    );
    final transactionIndexOption = RegExp(
      r'CREATE (?:UNIQUE )?INDEX \w+\s+ON transactions\(',
    );
    final rebuildStatements = schemaStatementsV1
        .where((statement) {
          final normalized = statement.trimLeft();
          return normalized.startsWith(
                'CREATE TRIGGER trg_transactions_validate_',
              ) ||
              transactionIndexOption.hasMatch(normalized);
        })
        .toList(growable: false);

    // Foreign keys must be disabled outside the rebuild transaction so
    // attachments and transaction_tags keep referencing the replacement table.
    await db.execute('PRAGMA foreign_keys = OFF');
    try {
      await db.transaction((txn) async {
        await txn.execute(createReplacementTable);
        final newColumns = await txn.rawQuery(
          'PRAGMA table_info(transactions_new)',
        );
        final columnList = newColumns
            .map((row) => row['name'] as String)
            .join(', ');
        await txn.execute(
          'INSERT INTO transactions_new ($columnList) '
          'SELECT $columnList FROM transactions',
        );
        await txn.execute('DROP TABLE transactions');
        await txn.execute(createTable);
        await txn.execute(
          'INSERT INTO transactions ($columnList) '
          'SELECT $columnList FROM transactions_new',
        );
        await txn.execute('DROP TABLE transactions_new');
        for (final statement in rebuildStatements) {
          await txn.execute(statement);
        }
      });
    } finally {
      await db.execute('PRAGMA foreign_keys = ON');
    }
    await _clearSubcategoryDescriptions(db);
  }

  /// Subcategories no longer store descriptions; clear any legacy values.
  static Future<void> _clearSubcategoryDescriptions(Database db) async {
    await db.rawUpdate(
      'UPDATE categories SET description = NULL '
      'WHERE parent_id IS NOT NULL AND description IS NOT NULL',
    );
  }
}
