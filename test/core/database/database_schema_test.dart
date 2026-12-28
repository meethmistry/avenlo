import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDatabase;
  late Database db;

  const walletId = '11111111-1111-4111-8111-111111111111';
  const wallet2Id = '22222222-2222-4222-8222-222222222222';
  const incomeCategoryId = '33333333-3333-4333-8333-333333333333';
  const expenseCategoryId = '44444444-4444-4444-8444-444444444444';
  const childExpenseId = '55555555-5555-4555-8555-555555555555';
  const now = 1700000000000;

  setUp(() async {
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    db = await appDatabase.database;
    await db.insert('wallets', {
      'id': walletId,
      'name': 'Cash',
      'type': 'cash',
      'opening_balance': 100000,
      'currency_code': 'INR',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('wallets', {
      'id': wallet2Id,
      'name': 'Bank',
      'type': 'bank',
      'opening_balance': 50000,
      'currency_code': 'INR',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('categories', {
      'id': incomeCategoryId,
      'name': 'Test Income',
      'type': 'income',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('categories', {
      'id': expenseCategoryId,
      'name': 'Test Food',
      'type': 'expense',
      'created_at': now,
      'updated_at': now,
    });
  });

  tearDown(() async {
    await appDatabase.close();
  });

  test('enables foreign keys and creates all 18 tables', () async {
    final fk = await db.rawQuery('PRAGMA foreign_keys');
    expect(fk.first.values.first, 1);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    final names = tables.map((row) => row['name'] as String).toSet();
    expect(
      names,
      containsAll(<String>{
        'wallets',
        'categories',
        'transactions',
        'transfers',
        'budgets',
        'budget_categories',
        'savings_goals',
        'savings_contributions',
        'recurring_transactions',
        'attachments',
        'tags',
        'transaction_tags',
        'notifications',
        'app_settings',
        'audit_logs',
        'backup_history',
        'calculator_history',
        'saved_reports',
      }),
    );
    expect(names.length, 18);
  });

  test('creates required indexes and derived views', () async {
    final objects = await db.rawQuery(
      "SELECT name, type FROM sqlite_master WHERE type IN ('index', 'view')",
    );
    final indexes = objects
        .where((row) => row['type'] == 'index')
        .map((row) => row['name'] as String)
        .toSet();
    final views = objects
        .where((row) => row['type'] == 'view')
        .map((row) => row['name'] as String)
        .toSet();

    expect(
      indexes,
      containsAll(<String>{
        'ix_transactions_transaction_date',
        'ix_transactions_wallet_id',
        'ix_transactions_category_id',
        'ix_transactions_type',
        'ix_transactions_recurring_id',
        'ix_transactions_wallet_date',
        'ix_transactions_date_type',
        'ix_transactions_category_date',
        'ix_transfers_from_wallet_id',
        'ix_transfers_to_wallet_id',
        'ix_transfers_transfer_date',
        'ix_budgets_is_active',
        'ix_savings_goals_status',
        'ix_notifications_is_read',
        'ix_notifications_created_at',
      }),
    );
    expect(
      views,
      containsAll(<String>{
        'v_wallet_balances',
        'v_transaction_totals',
        'v_budget_spending',
        'v_savings_goal_progress',
      }),
    );
  });

  test('wallet checks reject invalid values', () async {
    await expectLater(
      db.insert('wallets', {
        'id': IdGenerator.newId(),
        'name': '   ',
        'type': 'cash',
        'currency_code': 'INR',
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.insert('wallets', {
        'id': IdGenerator.newId(),
        'name': 'Broken',
        'type': 'cash',
        'opening_balance': -1,
        'currency_code': 'INR',
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.insert('wallets', {
        'id': IdGenerator.newId(),
        'name': 'Bad Currency',
        'type': 'cash',
        'currency_code': 'ZZZ',
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    final creditCardId = IdGenerator.newId();
    await db.insert('wallets', {
      'id': creditCardId,
      'name': 'Credit Card',
      'type': 'credit_card',
      'opening_balance': -10000,
      'currency_code': 'INR',
      'created_at': now,
      'updated_at': now,
    });
    final row = await db.query(
      'v_wallet_balances',
      where: 'wallet_id = ?',
      whereArgs: [creditCardId],
    );
    expect(row.first['is_liability'], 1);
    expect(row.first['asset_balance'], isNull);
    expect(row.first['liability_balance'], -10000);
  });

  test('category hierarchy rejects type mismatch and cycles', () async {
    await db.insert('categories', {
      'id': childExpenseId,
      'name': 'Restaurants',
      'type': 'expense',
      'parent_id': expenseCategoryId,
      'created_at': now,
      'updated_at': now,
    });

    await expectLater(
      db.insert('categories', {
        'id': IdGenerator.newId(),
        'name': 'Wrong Parent',
        'type': 'income',
        'parent_id': expenseCategoryId,
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.update(
        'categories',
        {'parent_id': childExpenseId},
        where: 'id = ?',
        whereArgs: [expenseCategoryId],
      ),
      throwsA(isA<DatabaseException>()),
    );
  });

  test(
    'transactions enforce category type, wallet status and currency',
    () async {
      final txId = IdGenerator.newId();
      await db.insert('transactions', {
        'id': txId,
        'type': 'expense',
        'title': 'Lunch',
        'amount': 2500,
        'currency_code': 'INR',
        'category_id': expenseCategoryId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });

      await expectLater(
        db.insert('transactions', {
          'id': IdGenerator.newId(),
          'type': 'income',
          'title': 'Wrong category',
          'amount': 2500,
          'currency_code': 'INR',
          'category_id': expenseCategoryId,
          'wallet_id': walletId,
          'payment_method': 'cash',
          'transaction_date': now,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<DatabaseException>()),
      );

      await expectLater(
        db.insert('transactions', {
          'id': IdGenerator.newId(),
          'type': 'expense',
          'title': 'Wrong currency',
          'amount': 2500,
          'currency_code': 'USD',
          'category_id': expenseCategoryId,
          'wallet_id': walletId,
          'payment_method': 'cash',
          'transaction_date': now,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<DatabaseException>()),
      );

      await db.update(
        'wallets',
        {'is_active': 0},
        where: 'id = ?',
        whereArgs: [wallet2Id],
      );
      await expectLater(
        db.insert('transactions', {
          'id': IdGenerator.newId(),
          'type': 'expense',
          'title': 'Inactive wallet',
          'amount': 2500,
          'currency_code': 'INR',
          'category_id': expenseCategoryId,
          'wallet_id': wallet2Id,
          'payment_method': 'cash',
          'transaction_date': now,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test('transfers reject same wallet and currency mismatch', () async {
    await expectLater(
      db.insert('transfers', {
        'id': IdGenerator.newId(),
        'from_wallet_id': walletId,
        'to_wallet_id': walletId,
        'amount': 100,
        'currency_code': 'INR',
        'transfer_date': now,
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.insert('transfers', {
        'id': IdGenerator.newId(),
        'from_wallet_id': walletId,
        'to_wallet_id': wallet2Id,
        'amount': 100,
        'currency_code': 'USD',
        'transfer_date': now,
        'created_at': now,
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test(
    'savings contributions prevent over-withdrawal and currency mismatch',
    () async {
      final goalId = IdGenerator.newId();
      await db.insert('savings_goals', {
        'id': goalId,
        'name': 'Emergency Fund',
        'target_amount': 100000,
        'currency_code': 'INR',
        'status': 'active',
        'created_at': now,
        'updated_at': now,
      });
      await db.insert('savings_contributions', {
        'id': IdGenerator.newId(),
        'goal_id': goalId,
        'wallet_id': walletId,
        'type': 'contribution',
        'amount': 10000,
        'contribution_date': now,
        'created_at': now,
        'updated_at': now,
      });

      await expectLater(
        db.insert('savings_contributions', {
          'id': IdGenerator.newId(),
          'goal_id': goalId,
          'wallet_id': walletId,
          'type': 'withdrawal',
          'amount': 10001,
          'contribution_date': now,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<DatabaseException>()),
      );

      await db.insert('savings_contributions', {
        'id': IdGenerator.newId(),
        'goal_id': goalId,
        'wallet_id': walletId,
        'type': 'withdrawal',
        'amount': 5000,
        'contribution_date': now,
        'created_at': now,
        'updated_at': now,
      });

      final progress = await db.query(
        'v_savings_goal_progress',
        where: 'goal_id = ?',
        whereArgs: [goalId],
      );
      expect(progress.first['current_savings'], 5000);
      expect(progress.first['remaining_to_target'], 95000);
    },
  );

  test(
    'wallet balance view excludes soft-deleted rows and transfers',
    () async {
      await db.insert('transactions', {
        'id': IdGenerator.newId(),
        'type': 'income',
        'title': 'Salary',
        'amount': 20000,
        'currency_code': 'INR',
        'category_id': incomeCategoryId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });
      await db.insert('transactions', {
        'id': IdGenerator.newId(),
        'type': 'expense',
        'title': 'Food',
        'amount': 5000,
        'currency_code': 'INR',
        'category_id': expenseCategoryId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });
      await db.insert('transactions', {
        'id': IdGenerator.newId(),
        'type': 'expense',
        'title': 'Deleted',
        'amount': 9000,
        'currency_code': 'INR',
        'category_id': expenseCategoryId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
        'deleted_at': now,
      });
      await db.insert('transfers', {
        'id': IdGenerator.newId(),
        'from_wallet_id': walletId,
        'to_wallet_id': wallet2Id,
        'amount': 10000,
        'currency_code': 'INR',
        'transfer_date': now,
        'created_at': now,
        'updated_at': now,
      });

      final balances = await db.query('v_wallet_balances');
      final cash = balances.firstWhere((row) => row['wallet_id'] == walletId);
      final bank = balances.firstWhere((row) => row['wallet_id'] == wallet2Id);
      expect(cash['asset_balance'], 100000 + 20000 - 5000 - 10000);
      expect(bank['asset_balance'], 50000 + 10000);

      final totals = await db.query('v_transaction_totals');
      final income = totals.firstWhere((row) => row['type'] == 'income');
      final expense = totals.firstWhere((row) => row['type'] == 'expense');
      expect(income['total_amount'], 20000);
      expect(expense['total_amount'], 5000);
    },
  );

  test('settings, JSON fields and enum checks reject invalid data', () async {
    await expectLater(
      db.insert('app_settings', {
        'key': 'theme_mode',
        'value': 'neon',
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      db.insert('app_settings', {
        'key': 'api_token',
        'value': 'secret',
        'updated_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await db.insert('app_settings', {
      'key': 'theme_mode',
      'value': 'dark',
      'updated_at': now,
    });

    await expectLater(
      db.insert('calculator_history', {
        'id': IdGenerator.newId(),
        'calculator_type': 'EMI',
        'input_data': 'not-json',
        'result_data': '{}',
        'created_at': now,
      }),
      throwsA(isA<DatabaseException>()),
    );

    await db.insert('calculator_history', {
      'id': IdGenerator.newId(),
      'calculator_type': 'EMI',
      'input_data': '{"principal":100000}',
      'result_data': '{"emi":1000}',
      'created_at': now,
    });
  });

  test(
    'soft-deleted wallets cannot be hard-deleted when history exists',
    () async {
      await db.insert('transactions', {
        'id': IdGenerator.newId(),
        'type': 'expense',
        'title': 'Food',
        'amount': 100,
        'currency_code': 'INR',
        'category_id': expenseCategoryId,
        'wallet_id': walletId,
        'payment_method': 'cash',
        'transaction_date': now,
        'created_at': now,
        'updated_at': now,
      });

      await expectLater(
        db.delete('wallets', where: 'id = ?', whereArgs: [walletId]),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test('wallet with savings contribution history cannot be deleted', () async {
    final goalId = IdGenerator.newId();
    await db.insert('savings_goals', {
      'id': goalId,
      'name': 'Goal',
      'target_amount': 10000,
      'currency_code': 'INR',
      'status': 'active',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('savings_contributions', {
      'id': IdGenerator.newId(),
      'goal_id': goalId,
      'wallet_id': walletId,
      'type': 'contribution',
      'amount': 1000,
      'contribution_date': now,
      'created_at': now,
      'updated_at': now,
    });

    await expectLater(
      db.delete('wallets', where: 'id = ?', whereArgs: [walletId]),
      throwsA(isA<DatabaseException>()),
    );
  });
}
