import 'dart:io';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/database/schema/database_schema_v1.dart';
import 'package:avenlo/core/database/schema/database_schema_v2.dart';
import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const walletId = '11111111-1111-4111-8111-111111111111';
  const legacyCategoryId = '99999999-9999-4999-8999-999999999999';
  const existingFoodId = '88888888-8888-4888-8888-888888888888';
  const existingShoppingId = '77777777-7777-4777-8777-777777777777';
  const now = 1700000000000;

  Future<Directory> createTempDir() async {
    final dir = await Directory.systemTemp.createTemp(
      'avenlo_migration_test',
    );
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    return dir;
  }

  test(
    'upgrades a version 1 database with credit limit, category description '
    'and seeded defaults',
    () async {
      final dir = await createTempDir();
      final dbPath = p.join(dir.path, 'legacy_v1.db');

      final legacy = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            for (final statement in schemaStatementsV1) {
              await db.execute(statement);
            }
          },
        ),
      );
      await legacy.insert('wallets', {
        'id': walletId,
        'name': 'Legacy Card',
        'type': 'credit_card',
        'opening_balance': -10000,
        'currency_code': 'INR',
        'created_at': now,
        'updated_at': now,
      });
      await legacy.insert('categories', {
        'id': legacyCategoryId,
        'name': 'Legacy Food',
        'type': 'expense',
        'created_at': now,
        'updated_at': now,
      });
      await legacy.close();

      final appDatabase = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(appDatabase.close);
      final db = await appDatabase.database;

      final walletColumns = await db.rawQuery('PRAGMA table_info(wallets)');
      expect(
        walletColumns.map((row) => row['name'] as String),
        contains('credit_limit'),
      );
      final categoryColumns = await db.rawQuery(
        'PRAGMA table_info(categories)',
      );
      expect(
        categoryColumns.map((row) => row['name'] as String),
        contains('description'),
      );
      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 3);

      await db.update(
        'wallets',
        {'credit_limit': 50000},
        where: 'id = ?',
        whereArgs: [walletId],
      );
      final rows = await db.query(
        'v_wallet_balances',
        where: 'wallet_id = ?',
        whereArgs: [walletId],
      );
      expect(rows.single['credit_limit'], 50000);
      expect(rows.single['liability_balance'], -10000);
      expect(rows.single['available_credit'], 60000);

      await expectLater(
        db.update(
          'wallets',
          {'credit_limit': -1},
          where: 'id = ?',
          whereArgs: [walletId],
        ),
        throwsA(isA<DatabaseException>()),
      );

      final categories = await db.query('categories');
      expect(categories.length, DefaultCategories.all.length + 1);
      final legacyRow = categories.firstWhere(
        (row) => row['id'] == legacyCategoryId,
      );
      expect(legacyRow['name'], 'Legacy Food');
      expect(legacyRow['description'], isNull);
      expect(
        categories.where((row) => (row['is_default'] as int) == 1).length,
        DefaultCategories.all.length,
      );
    },
  );

  test(
    'upgrades a version 2 database, preserves existing names and re-parents '
    'seeded subcategories under an existing main category',
    () async {
      final dir = await createTempDir();
      final dbPath = p.join(dir.path, 'legacy_v2.db');

      final legacy = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, version) async {
            for (final statement in schemaStatementsV1) {
              await db.execute(statement);
            }
            for (final statement in schemaStatementsV2) {
              await db.execute(statement);
            }
          },
        ),
      );
      await legacy.insert('categories', {
        'id': existingFoodId,
        'name': 'Food & Dining',
        'type': 'expense',
        'created_at': now,
        'updated_at': now,
      });
      await legacy.insert('categories', {
        'id': existingShoppingId,
        'name': 'Shopping',
        'type': 'expense',
        'created_at': now,
        'updated_at': now,
      });
      await legacy.close();

      final appDatabase = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(appDatabase.close);
      final db = await appDatabase.database;

      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 3);
      final columns = await db.rawQuery('PRAGMA table_info(categories)');
      expect(
        columns.map((row) => row['name'] as String),
        contains('description'),
      );

      final categories = await db.query('categories');
      expect(categories.length, DefaultCategories.all.length);

      final shoppingRows = categories
          .where((row) => row['name'] == 'Shopping')
          .toList();
      expect(shoppingRows, hasLength(1));
      expect(shoppingRows.single['id'], existingShoppingId);

      final seededFoodRows = categories
          .where((row) => row['id'] == DefaultCategories.foodAndDiningId)
          .toList();
      expect(seededFoodRows, isEmpty);

      final existingFoodRows = categories
          .where((row) => row['name'] == 'Food & Dining')
          .toList();
      expect(existingFoodRows, hasLength(1));
      expect(existingFoodRows.single['id'], existingFoodId);

      final childNames = {'Restaurants', 'Groceries', 'Coffee'};
      final children = categories
          .where(
            (row) =>
                childNames.contains(row['name']) &&
                row['parent_id'] == existingFoodId,
          )
          .toList();
      expect(children, hasLength(3));
      for (final child in children) {
        expect(child['is_default'], 1);
        expect(child['type'], 'expense');
      }
    },
  );

  test(
    'default category seed adds missing rows and never updates existing ones',
    () async {
      final appDatabase = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(appDatabase.close);
      final db = await appDatabase.database;

      expect(DefaultCategories.all, hasLength(24));
      expect(await _categoryCount(db), 24);

      await db.update(
        'categories',
        {
          'name': 'My Salary',
          'icon': 'star',
          'color': '#EF4444',
          'description': 'Edited by user',
        },
        where: 'id = ?',
        whereArgs: [DefaultCategories.salaryId],
      );
      final deleted = await db.delete(
        'categories',
        where: 'id = ?',
        whereArgs: [DefaultCategories.coffeeId],
      );
      expect(deleted, 1);
      expect(await _categoryCount(db), 23);

      await DefaultCategories.seed(db);

      expect(await _categoryCount(db), 24);
      final salaryRows = await db.query(
        'categories',
        where: 'id = ?',
        whereArgs: [DefaultCategories.salaryId],
      );
      expect(salaryRows, hasLength(1));
      expect(salaryRows.single['name'], 'My Salary');
      expect(salaryRows.single['icon'], 'star');
      expect(salaryRows.single['color'], '#EF4444');
      expect(salaryRows.single['description'], 'Edited by user');

      final coffeeRows = await db.query(
        'categories',
        where: 'id = ?',
        whereArgs: [DefaultCategories.coffeeId],
      );
      expect(coffeeRows, hasLength(1));
      expect(coffeeRows.single['name'], 'Coffee');
      expect(coffeeRows.single['parent_id'], DefaultCategories.foodAndDiningId);
      expect(coffeeRows.single['is_default'], 1);

      await DefaultCategories.seed(db);
      expect(await _categoryCount(db), 24);
    },
  );
}

Future<int> _categoryCount(Database db) async {
  final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM categories');
  return rows.first['count'] as int;
}
