import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/transaction_model.dart';

class TransactionRepository {
  TransactionRepository(this._database);

  final AppDatabase _database;

  Future<List<TransactionRecord>> getAll({
    int? fromDate,
    int? toDate,
    String? walletId,
    String? categoryId,
    TransactionType? type,
    bool includeDeleted = false,
  }) async {
    final db = await _database.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (!includeDeleted) conditions.add('deleted_at IS NULL');
    if (fromDate != null) {
      conditions.add('transaction_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      conditions.add('transaction_date <= ?');
      args.add(toDate);
    }
    if (walletId != null) {
      conditions.add('wallet_id = ?');
      args.add(walletId);
    }
    if (categoryId != null) {
      conditions.add('category_id = ?');
      args.add(categoryId);
    }
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.dbValue);
    }

    final rows = await db.query(
      'transactions',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(TransactionRecord.fromMap).toList(growable: false);
  }

  Future<TransactionRecord?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TransactionRecord.fromMap(rows.first);
  }

  /// Inserts the transaction atomically. Wallet balances (including credit
  /// card outstanding and available credit) are derived by database views,
  /// so this single write updates them consistently.
  Future<TransactionRecord> create(TransactionRecord transaction) async {
    return _database.transaction((txn) async {
      await txn.insert('transactions', transaction.toMap());
      return transaction;
    });
  }

  /// Edits the transaction atomically; derived balances recalculate.
  Future<TransactionRecord> update(TransactionRecord transaction) async {
    return _database.transaction((txn) async {
      final updated = TransactionRecord.fromMap({
        ...transaction.toMap(),
        'updated_at': AppClock.nowMs(),
      });
      await txn.update(
        'transactions',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
      return updated;
    });
  }

  Future<void> softDelete(String id) async {
    await _database.transaction((txn) async {
      final now = AppClock.nowMs();
      await txn.update(
        'transactions',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> restore(String id) async {
    await _database.transaction((txn) async {
      await txn.update(
        'transactions',
        {'deleted_at': null, 'updated_at': AppClock.nowMs()},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<TransactionTotals> getTotals({
    required String currencyCode,
    int? fromDate,
    int? toDate,
  }) async {
    final db = await _database.database;
    final conditions = <String>['deleted_at IS NULL', 'currency_code = ?'];
    final args = <Object?>[currencyCode];
    if (fromDate != null) {
      conditions.add('transaction_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      conditions.add('transaction_date <= ?');
      args.add(toDate);
    }

    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0)
          AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0)
          AS expense
      FROM transactions
      WHERE ${conditions.join(' AND ')}
    ''', args);

    final row = rows.first;
    return TransactionTotals(
      currencyCode: currencyCode,
      income: row['income'] as int,
      expense: row['expense'] as int,
    );
  }

  static int netSavings(TransactionTotals totals) =>
      FinanceMath.netSavings(income: totals.income, expenses: totals.expense);
}
