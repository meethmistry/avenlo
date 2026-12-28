import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';

import '../../domain/recurrence_calculator.dart';
import '../models/recurring_model.dart';

class RecurringRepository {
  RecurringRepository(this._database);

  final AppDatabase _database;

  Future<List<RecurringTransaction>> getAll({bool? isActive}) async {
    final db = await _database.database;
    final rows = await db.query(
      'recurring_transactions',
      where: isActive == null ? null : 'is_active = ?',
      whereArgs: isActive == null ? null : [isActive ? 1 : 0],
      orderBy: 'next_occurrence ASC',
    );
    return rows.map(RecurringTransaction.fromMap).toList(growable: false);
  }

  Future<RecurringTransaction?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'recurring_transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : RecurringTransaction.fromMap(rows.first);
  }

  Future<List<RecurringTransaction>> getDue(int asOfMs) async {
    final db = await _database.database;
    final rows = await db.query(
      'recurring_transactions',
      where:
          'is_active = 1 AND next_occurrence <= ? '
          'AND (end_date IS NULL OR next_occurrence <= end_date)',
      whereArgs: [asOfMs],
      orderBy: 'next_occurrence ASC',
    );
    return rows.map(RecurringTransaction.fromMap).toList(growable: false);
  }

  Future<RecurringTransaction> create(RecurringTransaction recurring) async {
    final db = await _database.database;
    await db.insert('recurring_transactions', recurring.toMap());
    return recurring;
  }

  Future<RecurringTransaction> update(RecurringTransaction recurring) async {
    final db = await _database.database;
    final updated = RecurringTransaction.fromMap({
      ...recurring.toMap(),
      'updated_at': AppClock.nowMs(),
    });
    await db.update(
      'recurring_transactions',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [recurring.id],
    );
    return updated;
  }

  /// Generated transactions keep their history when a rule is deleted.
  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Atomically generates the next due transaction and advances the schedule.
  ///
  /// The unique partial index on (recurring_id, transaction_date) prevents
  /// duplicate generation for the same scheduled occurrence.
  Future<TransactionRecord?> generateNextTransaction(
    String recurringId, {
    PaymentMethod paymentMethod = PaymentMethod.other,
  }) async {
    return _database.transaction((txn) async {
      final recurringRows = await txn.query(
        'recurring_transactions',
        where: 'id = ?',
        whereArgs: [recurringId],
        limit: 1,
      );
      if (recurringRows.isEmpty) {
        throw StateError('Recurring transaction $recurringId not found');
      }
      final recurring = RecurringTransaction.fromMap(recurringRows.first);
      if (!recurring.isActive) return null;
      if (recurring.endDate != null &&
          recurring.nextOccurrence > recurring.endDate!) {
        return null;
      }

      final walletRows = await txn.query(
        'wallets',
        columns: ['currency_code'],
        where: 'id = ?',
        whereArgs: [recurring.walletId],
        limit: 1,
      );
      if (walletRows.isEmpty) {
        throw StateError('Wallet ${recurring.walletId} not found');
      }

      final now = AppClock.nowMs();
      final transaction = TransactionRecord(
        type: TransactionType.fromDb(recurring.type.dbValue),
        title: recurring.title,
        amount: recurring.amount,
        currencyCode: walletRows.first['currency_code'] as String,
        categoryId: recurring.categoryId,
        walletId: recurring.walletId,
        paymentMethod: paymentMethod,
        transactionDate: recurring.nextOccurrence,
        recurringId: recurring.id,
        createdAt: now,
        updatedAt: now,
      );
      await txn.insert('transactions', transaction.toMap());

      final nextOccurrence = RecurrenceCalculator.nextOccurrenceMs(
        startDate: recurring.startDate,
        frequency: recurring.frequency,
        interval: recurring.interval,
        currentOccurrence: recurring.nextOccurrence,
      );
      await txn.update(
        'recurring_transactions',
        {'next_occurrence': nextOccurrence, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [recurring.id],
      );

      return transaction;
    });
  }
}
