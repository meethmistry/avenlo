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
}
