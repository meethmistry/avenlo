import 'dart:io';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/database/schema/database_schema_v1.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'upgrades a version 1 database with credit limit and available credit',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'avenlo_migration_test',
      );
      final dbPath = p.join(dir.path, 'legacy.db');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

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
      const walletId = '11111111-1111-4111-8111-111111111111';
      await legacy.insert('wallets', {
        'id': walletId,
        'name': 'Legacy Card',
        'type': 'credit_card',
        'opening_balance': -10000,
        'currency_code': 'INR',
        'created_at': 1700000000000,
        'updated_at': 1700000000000,
      });
      await legacy.close();

      final appDatabase = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      final db = await appDatabase.database;

      final columns = await db.rawQuery('PRAGMA table_info(wallets)');
      expect(
        columns.map((row) => row['name'] as String),
        contains('credit_limit'),
      );
      final version = await db.rawQuery('PRAGMA user_version');
      expect(version.first.values.first, 2);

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

      await appDatabase.close();
    },
  );
}
