import 'dart:io';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/database/schema/database_schema_v1.dart';
import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const walletId = '11111111-1111-4111-8111-111111111111';
  const now = 1700000000000;

  Future<Directory> createTempDir() async {
    final dir = await Directory.systemTemp.createTemp(
      'avenlo_fresh_install_test',
    );
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    return dir;
  }

  test('fresh install creates v1 schema with credit limit, balance view, '
      'category description and seeded defaults', () async {
    final dir = await createTempDir();
    final dbPath = p.join(dir.path, 'fresh.db');
    final appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: dbPath,
    );
    addTearDown(appDatabase.close);
    final db = await appDatabase.database;

    final version = await db.rawQuery('PRAGMA user_version');
    expect(version.first.values.first, databaseSchemaVersion);
    expect(databaseSchemaVersion, 1);

    final walletColumns = await db.rawQuery('PRAGMA table_info(wallets)');
    expect(
      walletColumns.map((row) => row['name'] as String),
      contains('credit_limit'),
    );
    final categoryColumns = await db.rawQuery('PRAGMA table_info(categories)');
    expect(
      categoryColumns.map((row) => row['name'] as String),
      contains('description'),
    );

    await db.insert('wallets', {
      'id': walletId,
      'name': 'Credit Card',
      'type': 'credit_card',
      'opening_balance': -10000,
      'credit_limit': 50000,
      'currency_code': 'INR',
      'created_at': now,
      'updated_at': now,
    });
    final rows = await db.query(
      'v_wallet_balances',
      where: 'wallet_id = ?',
      whereArgs: [walletId],
    );
    expect(rows.single['credit_limit'], 50000);
    expect(rows.single['liability_balance'], 0);
    expect(rows.single['credit_balance'], 10000);
    expect(rows.single['available_credit'], 50000);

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
    expect(categories.length, DefaultCategories.all.length);
    expect(DefaultCategories.all, hasLength(24));
    expect(
      categories.where((row) => (row['is_default'] as int) == 1).length,
      DefaultCategories.all.length,
    );
    expect(
      categories.where((row) => row['description'] == null).length,
      DefaultCategories.all.length,
    );
  });

  test(
    'opening a legacy v1 database removes payment_method and keeps rows',
    () async {
      final dir = await createTempDir();
      final dbPath = p.join(dir.path, 'legacy.db');
      final currentTransactionsTable = schemaStatementsV1.firstWhere(
        (statement) => statement.contains('CREATE TABLE transactions ('),
      );
      final legacyTransactionsTable = currentTransactionsTable.replaceFirst(
        '    transaction_date INTEGER NOT NULL,',
        '''
    payment_method TEXT NOT NULL CHECK (payment_method IN (
      'cash', 'upi', 'bank_transfer', 'debit_card',
      'credit_card', 'net_banking', 'other'
    )),
    transaction_date INTEGER NOT NULL,''',
      );
      const legacyTransactionId = '22222222-2222-4222-8222-222222222222';

      final legacyDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) async {
            for (final statement in schemaStatementsV1) {
              await db.execute(
                statement == currentTransactionsTable
                    ? legacyTransactionsTable
                    : statement,
              );
            }
            await DefaultCategories.seed(db);
          },
        ),
      );
      await legacyDb.insert('wallets', {
        'id': walletId,
        'name': 'Cash',
        'type': 'cash',
        'opening_balance': 0,
        'credit_limit': 0,
        'currency_code': 'INR',
        'created_at': now,
        'updated_at': now,
      });
      await legacyDb.insert('transactions', {
        'id': legacyTransactionId,
        'type': 'expense',
        'title': 'Legacy expense',
        'amount': 100,
        'currency_code': 'INR',
        'category_id': DefaultCategories.groceriesId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });
      await legacyDb.close();

      final appDatabase = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(appDatabase.close);
      final db = await appDatabase.database;

      final columns = await db.rawQuery('PRAGMA table_info(transactions)');
      expect(
        columns.map((row) => row['name'] as String),
        isNot(contains('payment_method')),
      );
      final preserved = await db.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [legacyTransactionId],
      );
      expect(preserved.single['title'], 'Legacy expense');

      await db.insert('transactions', {
        'id': '33333333-3333-4333-8333-333333333333',
        'type': 'expense',
        'title': 'New expense',
        'amount': 200,
        'currency_code': 'INR',
        'category_id': DefaultCategories.groceriesId,
        'wallet_id': walletId,
        'transaction_date': now + 1,
        'created_at': now,
        'updated_at': now,
      });
      final inserted = await db.query(
        'transactions',
        where: 'title = ?',
        whereArgs: ['New expense'],
      );
      expect(inserted, hasLength(1));
      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, databaseSchemaVersion);
      final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
      expect(foreignKeys.first.values.first, 1);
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
