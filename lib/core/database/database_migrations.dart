import 'package:sqflite/sqflite.dart';

import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'schema/database_schema_v1.dart';
import 'schema/database_schema_v2.dart';
import 'schema/database_schema_v3.dart';

/// Runs schema creation and future version upgrades.
class DatabaseMigrations {
  const DatabaseMigrations._();

  static Future<void> onCreate(Database db, int version) async {
    for (final statement in schemaStatementsV1) {
      await db.execute(statement);
    }
    if (version >= 2) {
      await _applyV2(db);
    }
    if (version >= 3) {
      await _applyV3(db);
    }
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (newVersion > databaseSchemaVersion) {
      throw StateError(
        'Unsupported database version $newVersion '
        '(current schema is $databaseSchemaVersion).',
      );
    }
    if (oldVersion < 2) {
      await _applyV2(db);
    }
    if (oldVersion < 3) {
      await _applyV3(db);
    }
  }

  static Future<void> _applyV2(Database db) async {
    for (final statement in schemaStatementsV2) {
      await db.execute(statement);
    }
  }

  static Future<void> _applyV3(Database db) async {
    for (final statement in schemaStatementsV3) {
      await db.execute(statement);
    }
    await DefaultCategories.seed(db);
  }
}
