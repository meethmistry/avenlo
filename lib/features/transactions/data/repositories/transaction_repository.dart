import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/finance/finance_math.dart';
import 'package:avenlo/core/finance/wallet_ledger.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/transaction_model.dart';

class InsufficientWalletBalanceException implements Exception {
  const InsufficientWalletBalanceException({
    required this.walletId,
    required this.available,
    required this.required,
  });

  final String walletId;
  final int available;
  final int required;

  @override
  String toString() =>
      'Amount exceeds available wallet balance '
      '(available $available, required $required).';
}

class InvalidTransactionException implements Exception {
  const InvalidTransactionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TransactionNotFoundException implements Exception {
  const TransactionNotFoundException(this.transactionId);

  final String transactionId;

  @override
  String toString() => 'Transaction $transactionId not found.';
}

class _WalletFinancialInfo {
  const _WalletFinancialInfo({
    required this.id,
    required this.isLiability,
    required this.currencyCode,
    required this.isActive,
    required this.openingBalance,
    required this.creditLimit,
  });

  final String id;
  final bool isLiability;
  final String currencyCode;
  final bool isActive;
  final int openingBalance;
  final int creditLimit;
}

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
  Future<TransactionRecord> create(
    TransactionRecord transaction, {
    bool allowOverdraft = false,
  }) async {
    return _database.transaction((txn) async {
      await _validateReferences(txn, transaction, requireActiveWallet: true);
      await _validateFinancials(
        txn,
        transaction,
        previous: null,
        allowOverdraft: allowOverdraft,
      );
      await txn.insert('transactions', transaction.toMap());
      return transaction;
    });
  }

  /// Edits the transaction atomically; derived balances recalculate.
  Future<TransactionRecord> update(
    TransactionRecord transaction, {
    bool allowOverdraft = false,
  }) async {
    return _database.transaction((txn) async {
      final previous = await _loadTransaction(txn, transaction.id);
      if (previous == null || previous.isDeleted) {
        throw TransactionNotFoundException(transaction.id);
      }
      await _validateReferences(
        txn,
        transaction,
        requireActiveWallet:
            transaction.deletedAt == null &&
            previous.walletId != transaction.walletId,
      );
      await _validateFinancials(
        txn,
        transaction,
        previous: previous,
        allowOverdraft: allowOverdraft,
      );
      final updated = TransactionRecord.fromMap({
        ...transaction.toMap(),
        'updated_at': AppClock.nowMs(),
      });
      final affected = await txn.update(
        'transactions',
        updated.toMap(),
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transaction.id],
      );
      if (affected == 0) {
        throw TransactionNotFoundException(transaction.id);
      }
      return updated;
    });
  }

  Future<void> softDelete(String id) async {
    await _database.transaction((txn) async {
      final previous = await _loadTransaction(txn, id);
      if (previous == null) throw TransactionNotFoundException(id);
      if (previous.isDeleted) return;
      final now = AppClock.nowMs();
      final affected = await txn.update(
        'transactions',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      if (affected == 0) throw TransactionNotFoundException(id);
    });
  }

  Future<void> restore(String id) async {
    await _database.transaction((txn) async {
      final previous = await _loadTransaction(txn, id);
      if (previous == null) throw TransactionNotFoundException(id);
      if (!previous.isDeleted) return;
      final active = TransactionRecord.fromMap({
        ...previous.toMap(),
        'deleted_at': null,
      });
      await _validateReferences(txn, active, requireActiveWallet: true);
      await _validateFinancials(txn, active, previous: previous);
      final affected = await txn.update(
        'transactions',
        {'deleted_at': null, 'updated_at': AppClock.nowMs()},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      if (affected == 0) throw TransactionNotFoundException(id);
    });
  }

  Future<TransactionRecord?> _loadTransaction(
    DatabaseExecutor txn,
    String id,
  ) async {
    final rows = await txn.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TransactionRecord.fromMap(rows.first);
  }

  Future<_WalletFinancialInfo> _loadWallet(
    DatabaseExecutor txn,
    String id, {
    bool allowDeleted = false,
  }) async {
    final rows = await txn.query(
      'wallets',
      columns: [
        'id',
        'type',
        'currency_code',
        'is_active',
        'opening_balance',
        'credit_limit',
        'deleted_at',
      ],
      where: allowDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw InvalidTransactionException('Wallet $id not found.');
    }
    final row = rows.first;
    return _WalletFinancialInfo(
      id: row['id'] as String,
      isLiability: row['type'] == 'credit_card',
      currencyCode: row['currency_code'] as String,
      isActive: (row['is_active'] as int) == 1,
      openingBalance: row['opening_balance'] as int,
      creditLimit: row['credit_limit'] as int? ?? 0,
    );
  }

  Future<void> _validateReferences(
    DatabaseExecutor txn,
    TransactionRecord transaction, {
    required bool requireActiveWallet,
  }) async {
    final wallet = await _loadWallet(txn, transaction.walletId);
    if (requireActiveWallet && !wallet.isActive) {
      throw const InvalidTransactionException(
        'Wallet must be active for this transaction.',
      );
    }
    if (wallet.currencyCode != transaction.currencyCode) {
      throw const InvalidTransactionException(
        'Transaction currency must match wallet currency.',
      );
    }
    final categoryRows = await txn.query(
      'categories',
      columns: ['type'],
      where: 'id = ?',
      whereArgs: [transaction.categoryId],
      limit: 1,
    );
    if (categoryRows.isEmpty) {
      throw InvalidTransactionException(
        'Category ${transaction.categoryId} not found.',
      );
    }
    if (categoryRows.first['type'] != transaction.type.dbValue) {
      throw const InvalidTransactionException(
        'Category type must match transaction type.',
      );
    }
  }

  Future<void> _validateFinancials(
    DatabaseExecutor txn,
    TransactionRecord transaction, {
    TransactionRecord? previous,
    bool allowOverdraft = false,
  }) async {
    final previousIsActive = previous != null && !previous.isDeleted;
    final newIsActive = transaction.deletedAt == null;
    final affectedIds = <String>{
      if (previousIsActive) previous.walletId,
      if (newIsActive) transaction.walletId,
    };
    if (affectedIds.isEmpty) return;

    final wallets = <String, _WalletFinancialInfo>{};
    for (final id in affectedIds) {
      wallets[id] = await _loadWallet(
        txn,
        id,
        allowDeleted: previousIsActive && previous.walletId == id,
      );
    }
    final totals = await WalletLedgerEngine.loadTotals(txn, affectedIds);
    final projections = <String, WalletFlowProjection>{
      for (final id in affectedIds)
        id: WalletFlowProjection(totals[id] ?? WalletFlowTotals.zero),
    };

    if (previousIsActive) {
      projections[previous.walletId]!.addTransaction(
        type: previous.type.dbValue,
        amount: previous.amount,
        sign: -1,
      );
    }

    int? targetAvailableBefore;
    if (newIsActive) {
      final targetInfo = wallets[transaction.walletId]!;
      final targetProjection = projections[transaction.walletId]!;
      final beforeBalance = WalletLedgerEngine.safeInt(
        targetProjection.balance(
          isLiability: targetInfo.isLiability,
          openingBalance: targetInfo.openingBalance,
        ),
        label: 'Wallet balance',
      );
      // Credit card spending is never rejected for exceeding the limit; it is
      // recorded as actual activity and surfaced as an over-limit warning.
      if (!allowOverdraft &&
          !targetInfo.isLiability &&
          transaction.type == TransactionType.expense) {
        targetAvailableBefore = beforeBalance;
        if (transaction.amount > beforeBalance) {
          throw InsufficientWalletBalanceException(
            walletId: transaction.walletId,
            available: beforeBalance,
            required: transaction.amount,
          );
        }
      }
      targetProjection.addTransaction(
        type: transaction.type.dbValue,
        amount: transaction.amount,
      );
    }

    for (final id in affectedIds) {
      final wallet = wallets[id]!;
      final projection = projections[id]!;
      // Enforce integer bounds for every stored component as well as the
      // resulting balance before writing.
      projection.toTotals();
      final finalBalance = WalletLedgerEngine.safeInt(
        projection.balance(
          isLiability: wallet.isLiability,
          openingBalance: wallet.openingBalance,
        ),
        label: 'Wallet balance',
      );
      if (wallet.isLiability) {
        WalletLedgerEngine.safeInt(
          projection.creditBalance(
            isLiability: wallet.isLiability,
            openingBalance: wallet.openingBalance,
          ),
          label: 'Credit balance',
        );
        WalletLedgerEngine.safeInt(
          BigInt.from(wallet.creditLimit) - BigInt.from(finalBalance),
          label: 'Available credit',
        );
      }
      if (!wallet.isLiability && !allowOverdraft && finalBalance < 0) {
        if (newIsActive &&
            transaction.type == TransactionType.expense &&
            transaction.walletId == id) {
          throw InsufficientWalletBalanceException(
            walletId: id,
            available: targetAvailableBefore ?? finalBalance,
            required: transaction.amount,
          );
        }
        throw InsufficientWalletBalanceException(
          walletId: id,
          available: finalBalance,
          required: previousIsActive && previous.walletId == id
              ? previous.amount
              : 0,
        );
      }
    }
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
