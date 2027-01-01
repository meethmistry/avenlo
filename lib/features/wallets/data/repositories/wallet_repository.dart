import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/database/validation/iso_currency_codes.dart';
import 'package:avenlo/core/finance/wallet_ledger.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import 'package:avenlo/shared/finance/wallet_activity.dart';
import '../models/wallet_history.dart';
import '../models/wallet_model.dart';
import '../models/wallet_query.dart';
import '../models/wallet_summary.dart';

class WalletRepository {
  WalletRepository(this._database);

  final AppDatabase _database;

  Future<List<Wallet>> getAll({
    bool includeInactive = false,
    bool includeDeleted = false,
    String? query,
    WalletType? type,
    bool? isActive,
    bool? includeInTotal,
    WalletSortOrder sort = WalletSortOrder.nameAsc,
  }) async {
    final db = await _database.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (!includeDeleted) conditions.add('deleted_at IS NULL');
    if (isActive != null) {
      conditions.add('is_active = ?');
      args.add(isActive ? 1 : 0);
    } else if (!includeInactive) {
      conditions.add('is_active = 1');
    }
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.dbValue);
    }
    if (includeInTotal != null) {
      conditions.add('include_in_total = ?');
      args.add(includeInTotal ? 1 : 0);
    }
    final q = query?.trim() ?? '';
    if (q.isNotEmpty) {
      conditions.add('instr(lower(name), lower(?)) > 0');
      args.add(q);
    }

    final orderBy = switch (sort) {
      WalletSortOrder.recentlyCreated =>
        'created_at DESC, name COLLATE NOCASE ASC',
      WalletSortOrder.nameDesc => 'name COLLATE NOCASE DESC',
      _ => 'name COLLATE NOCASE ASC',
    };

    final rows = await db.query(
      'wallets',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: orderBy,
    );
    return rows.map(Wallet.fromMap).toList();
  }

  Future<List<Wallet>> query({
    WalletFilter filter = const WalletFilter(),
    bool includeInactive = true,
    bool includeDeleted = false,
  }) {
    bool? active;
    switch (filter.status) {
      case WalletStatusFilter.all:
        active = null;
        break;
      case WalletStatusFilter.active:
        active = true;
        break;
      case WalletStatusFilter.inactive:
        active = false;
        break;
    }
    bool? includeInTotal;
    switch (filter.inclusion) {
      case WalletInclusionFilter.all:
        includeInTotal = null;
        break;
      case WalletInclusionFilter.included:
        includeInTotal = true;
        break;
      case WalletInclusionFilter.excluded:
        includeInTotal = false;
        break;
    }
    return getAll(
      includeInactive: includeInactive,
      includeDeleted: includeDeleted,
      query: filter.query,
      type: filter.type,
      isActive: active,
      includeInTotal: includeInTotal,
      sort: filter.sort,
    );
  }

  Future<Wallet?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Wallet.fromMap(rows.first);
  }

  Future<Wallet> create(Wallet wallet) async {
    final prepared = _prepareWallet(wallet);
    await _database.transaction((txn) async {
      await _ensureUniqueName(txn, prepared);
      await _validateOpeningBalance(txn, prepared);
      await txn.insert('wallets', prepared.toMap());
    });
    return prepared;
  }

  Future<Wallet> update(Wallet wallet) async {
    return _database.transaction((txn) async {
      final existing = await _loadWallet(txn, wallet.id);
      if (existing == null || existing.isDeleted) {
        throw WalletNotFoundException(wallet.id);
      }

      final prepared = _prepareWallet(wallet);
      final history = await _getHistoryInfo(txn, wallet.id);
      if (history.hasAny) {
        if (prepared.type.isLiability != existing.type.isLiability) {
          throw const WalletValidationException(
            'Cannot change a wallet between an asset and a credit card '
            'while financial history exists.',
          );
        }
        if (prepared.currencyCode != existing.currencyCode) {
          throw const WalletValidationException(
            'Cannot change wallet currency while financial history exists.',
          );
        }
      }
      await _ensureUniqueName(txn, prepared);
      final liabilityTermsChanged =
          prepared.openingBalance != existing.openingBalance ||
          prepared.type.isLiability != existing.type.isLiability ||
          (prepared.type.isLiability &&
              prepared.creditLimit != existing.creditLimit);
      if (liabilityTermsChanged) {
        await _validateOpeningBalance(txn, prepared);
      }

      final updated = Wallet.fromMap({
        ...prepared.toMap(),
        'updated_at': AppClock.nowMs(),
      });
      final affected = await txn.update(
        'wallets',
        updated.toMap(),
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [prepared.id],
      );
      if (affected == 0) throw WalletNotFoundException(wallet.id);
      return updated;
    });
  }

  Future<Wallet?> _loadWallet(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Wallet.fromMap(rows.first);
  }

  Future<void> _validateOpeningBalance(
    DatabaseExecutor txn,
    Wallet prepared,
  ) async {
    final totalsMap = await WalletLedgerEngine.loadTotals(txn, [prepared.id]);
    final totals = totalsMap[prepared.id] ?? WalletFlowTotals.zero;
    final isLiability = prepared.type.isLiability;
    final resulting = WalletLedgerEngine.balanceFromTotals(
      isLiability: isLiability,
      openingBalance: prepared.openingBalance,
      totals: totals,
    );
    if (isLiability) {
      // Credit cards may carry a credit balance (overpayment) or an over-limit
      // outstanding balance; only ensure the derived values fit in a SQLite
      // integer. Limit changes never alter the outstanding balance.
      final outstanding = WalletLedgerEngine.safeInt(
        resulting,
        label: 'Wallet balance',
      );
      WalletLedgerEngine.safeInt(
        WalletLedgerEngine.creditBalanceFromTotals(
          isLiability: isLiability,
          openingBalance: prepared.openingBalance,
          totals: totals,
        ),
        label: 'Credit balance',
      );
      WalletLedgerEngine.safeInt(
        BigInt.from(prepared.creditLimit) - BigInt.from(outstanding),
        label: 'Available credit',
      );
      return;
    }
    final safeResult = WalletLedgerEngine.safeInt(
      resulting,
      label: 'Wallet balance',
    );
    if (safeResult < 0) {
      throw WalletOpeningBalanceException(
        minimumOpeningBalance: WalletLedgerEngine.minimumAssetOpeningBalance(
          totals,
        ),
        resultingBalance: safeResult,
      );
    }
  }

  Future<void> setActive(String id, {required bool isActive}) async {
    final db = await _database.database;
    final affected = await db.update(
      'wallets',
      {'is_active': isActive ? 1 : 0, 'updated_at': AppClock.nowMs()},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (affected == 0) throw WalletNotFoundException(id);
  }

  Future<void> setIncludeInTotal(
    String id, {
    required bool includeInTotal,
  }) async {
    final db = await _database.database;
    final affected = await db.update(
      'wallets',
      {
        'include_in_total': includeInTotal ? 1 : 0,
        'updated_at': AppClock.nowMs(),
      },
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    if (affected == 0) throw WalletNotFoundException(id);
  }

  Future<void> softDelete(String id) async {
    await _database.transaction((txn) async {
      final existing = await _loadWallet(txn, id);
      if (existing == null) throw WalletNotFoundException(id);
      if (existing.isDeleted) return;
      final now = AppClock.nowMs();
      final affected = await txn.update(
        'wallets',
        {'deleted_at': now, 'is_active': 0, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      if (affected == 0) throw WalletNotFoundException(id);
    });
  }

  Future<void> restore(String id) async {
    await _database.transaction((txn) async {
      final existing = await _loadWallet(txn, id);
      if (existing == null) throw WalletNotFoundException(id);
      if (!existing.isDeleted) return;
      final now = AppClock.nowMs();
      final affected = await txn.update(
        'wallets',
        {'deleted_at': null, 'is_active': 1, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      if (affected == 0) throw WalletNotFoundException(id);
    });
  }

  /// Hard delete is intentionally restricted by foreign keys when history exists.
  Future<void> deletePermanently(String id) async {
    final db = await _database.database;
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
  }

  /// Deletes a wallet only when it has no active linked financial history.
  ///
  /// Soft-deleted transactions and transfers do not block deletion; they are
  /// purged together with the wallet so foreign keys and history triggers stay
  /// satisfied.
  Future<void> delete(String id) async {
    await _database.transaction((txn) async {
      final history = await _getHistoryInfo(txn, id);
      if (history.hasAny) {
        throw WalletDeletionNotAllowedException(history);
      }
      await txn.delete(
        'transactions',
        where: 'wallet_id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      await txn.delete(
        'transfers',
        where:
            '(from_wallet_id = ? OR to_wallet_id = ?) AND deleted_at IS NOT NULL',
        whereArgs: [id, id],
      );
      final affected = await txn.delete(
        'wallets',
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      if (affected == 0) throw WalletNotFoundException(id);
    });
  }

  Future<WalletHistoryInfo> getHistoryInfo(String id) async {
    final db = await _database.database;
    return _getHistoryInfo(db, id);
  }

  Future<WalletHistoryInfo> _getHistoryInfo(
    DatabaseExecutor db,
    String id,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM transactions
          WHERE wallet_id = ? AND deleted_at IS NULL) AS tx_count,
        (SELECT COUNT(*) FROM transfers
          WHERE (from_wallet_id = ? OR to_wallet_id = ?)
            AND deleted_at IS NULL) AS transfer_count,
        (SELECT COUNT(*) FROM recurring_transactions
          WHERE wallet_id = ?) AS recurring_count,
        (SELECT COUNT(*) FROM savings_contributions
          WHERE wallet_id = ?) AS savings_count
    ''',
      [id, id, id, id, id],
    );
    final row = rows.first;
    return WalletHistoryInfo(
      transactionCount: row['tx_count'] as int? ?? 0,
      transferCount: row['transfer_count'] as int? ?? 0,
      recurringCount: row['recurring_count'] as int? ?? 0,
      savingsContributionCount: row['savings_count'] as int? ?? 0,
    );
  }

  Future<bool> hasFinancialHistory(String id) async =>
      (await getHistoryInfo(id)).hasAny;

  Future<List<WalletBalance>> getBalances({
    bool includeInactive = false,
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final db = await _database.database;
    final conditions = <String>['deleted_at IS NULL'];
    if (!includeInactive) conditions.add('is_active = 1');
    final rows = await db.query(
      'wallets',
      where: conditions.join(' AND '),
      orderBy: 'name COLLATE NOCASE ASC',
    );
    final wallets = rows.map(Wallet.fromMap).toList(growable: false);
    // A balance is a point-in-time figure: all records up to the upper bound
    // contribute, regardless of any lower bound supplied for period views.
    final totals = await WalletLedgerEngine.loadTotals(
      db,
      wallets.map((wallet) => wallet.id),
      toDate: asOf ?? toDate,
    );
    return [
      for (final wallet in wallets)
        _balanceFor(wallet, totals[wallet.id] ?? WalletFlowTotals.zero),
    ];
  }

  Future<WalletBalance?> getBalance(
    String walletId, {
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'wallets',
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [walletId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final wallet = Wallet.fromMap(rows.first);
    final totals = await WalletLedgerEngine.loadTotals(db, [
      walletId,
    ], toDate: asOf ?? toDate);
    return _balanceFor(wallet, totals[walletId] ?? WalletFlowTotals.zero);
  }

  /// Chronological movements for [walletId] with running balances.
  Future<List<WalletLedgerEntry>> getLedger(
    String walletId, {
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final wallet = await getById(walletId);
    if (wallet == null || wallet.isDeleted) {
      throw WalletNotFoundException(walletId);
    }
    final db = await _database.database;
    return WalletLedgerEngine.buildLedger(
      db,
      walletId: walletId,
      isLiability: wallet.type.isLiability,
      openingBalance: wallet.openingBalance,
      fromDate: fromDate,
      toDate: toDate,
      asOf: asOf,
    );
  }

  WalletBalance _balanceFor(Wallet wallet, WalletFlowTotals totals) {
    final isLiability = wallet.type.isLiability;
    final balance = WalletLedgerEngine.safeBalance(
      isLiability: isLiability,
      openingBalance: wallet.openingBalance,
      totals: totals,
    );
    var creditBalance = 0;
    if (isLiability) {
      // Validate derived values eagerly so reads never expose a wrapped or
      // out-of-range integer to the UI.
      creditBalance = WalletLedgerEngine.safeInt(
        WalletLedgerEngine.creditBalanceFromTotals(
          isLiability: isLiability,
          openingBalance: wallet.openingBalance,
          totals: totals,
        ),
        label: 'Credit balance',
      );
      WalletLedgerEngine.safeInt(
        BigInt.from(wallet.creditLimit) - BigInt.from(balance),
        label: 'Available credit',
      );
    }
    return WalletBalance(
      walletId: wallet.id,
      name: wallet.name,
      type: wallet.type,
      currencyCode: wallet.currencyCode,
      includeInTotal: wallet.includeInTotal,
      isActive: wallet.isActive,
      isLiability: isLiability,
      creditLimit: wallet.creditLimit,
      assetBalance: isLiability ? null : balance,
      liabilityBalance: isLiability ? balance : null,
      creditBalance: isLiability ? creditBalance : 0,
    );
  }

  Future<WalletSummary> getSummary({
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final balances = await getBalances(
      includeInactive: true,
      fromDate: fromDate,
      toDate: toDate,
      asOf: asOf,
    );
    return WalletSummary.fromBalances(balances);
  }

  Future<WalletFinancialSummary> getFinancialSummary(
    String walletId, {
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final wallet = await getById(walletId);
    if (wallet == null || wallet.isDeleted) {
      throw WalletNotFoundException(walletId);
    }
    final db = await _database.database;
    final periodTotals = await WalletLedgerEngine.loadTotals(
      db,
      [walletId],
      fromDate: fromDate,
      toDate: toDate,
      asOf: asOf,
    );
    final totals = periodTotals[walletId] ?? WalletFlowTotals.zero;
    final hasPeriodLowerBound = fromDate != null;
    final cutoffTotals = hasPeriodLowerBound
        ? (await WalletLedgerEngine.loadTotals(
                db,
                [walletId],
                toDate: toDate,
                asOf: asOf,
              ))[walletId] ??
              WalletFlowTotals.zero
        : totals;
    final isLiability = wallet.type.isLiability;
    final currentBalance = WalletLedgerEngine.safeBalance(
      isLiability: isLiability,
      openingBalance: wallet.openingBalance,
      totals: cutoffTotals,
    );
    final creditBalance = isLiability
        ? WalletLedgerEngine.safeInt(
            WalletLedgerEngine.creditBalanceFromTotals(
              isLiability: isLiability,
              openingBalance: wallet.openingBalance,
              totals: cutoffTotals,
            ),
            label: 'Credit balance',
          )
        : 0;
    final availableCredit = isLiability
        ? WalletLedgerEngine.safeInt(
            BigInt.from(wallet.creditLimit) - BigInt.from(currentBalance),
            label: 'Available credit',
          )
        : 0;

    return WalletFinancialSummary(
      walletId: walletId,
      openingBalance: wallet.openingBalance,
      totalIncome: totals.income,
      totalExpenses: totals.expenses,
      totalIncomingTransfers: totals.incomingTransfers,
      totalOutgoingTransfers: totals.outgoingTransfers,
      currentBalance: currentBalance,
      isLiability: isLiability,
      creditLimit: isLiability ? wallet.creditLimit : 0,
      availableCredit: availableCredit,
      creditBalance: creditBalance,
    );
  }

  /// Returns unified income, expense and transfer history for one wallet.
  Future<List<WalletActivity>> getWalletActivities(
    String walletId, {
    WalletActivityFilter filter = WalletActivityFilter.all,
    int? fromDate,
    int? toDate,
  }) => _getActivities(
    walletId: walletId,
    filter: filter,
    fromDate: fromDate,
    toDate: toDate,
  );

  /// Returns unified income, expense and transfer history across all wallets.
  Future<List<WalletActivity>> getAllActivities({
    WalletActivityFilter filter = WalletActivityFilter.all,
    int? fromDate,
    int? toDate,
  }) => _getActivities(filter: filter, fromDate: fromDate, toDate: toDate);

  Future<List<WalletActivity>> _getActivities({
    String? walletId,
    WalletActivityFilter filter = WalletActivityFilter.all,
    int? fromDate,
    int? toDate,
  }) async {
    final db = await _database.database;
    final activities = <WalletActivity>[];

    final includeTransactions =
        filter == WalletActivityFilter.all ||
        filter == WalletActivityFilter.income ||
        filter == WalletActivityFilter.expense ||
        filter == WalletActivityFilter.categories;

    if (includeTransactions) {
      final conditions = <String>['t.deleted_at IS NULL'];
      final args = <Object?>[];
      if (walletId != null) {
        conditions.add('t.wallet_id = ?');
        args.add(walletId);
      }
      if (filter == WalletActivityFilter.income) {
        conditions.add("t.type = 'income'");
      } else if (filter == WalletActivityFilter.expense) {
        conditions.add("t.type = 'expense'");
      }
      if (fromDate != null) {
        conditions.add('t.transaction_date >= ?');
        args.add(fromDate);
      }
      if (toDate != null) {
        conditions.add('t.transaction_date <= ?');
        args.add(toDate);
      }

      final rows = await db.rawQuery('''
        SELECT
          t.id, t.type, t.title, t.amount, t.currency_code,
          t.transaction_date, t.description, t.notes, t.created_at,
          t.wallet_id, t.category_id, w.name AS wallet_name,
          c.name AS category_name, c.icon AS category_icon,
          c.parent_id AS category_parent_id
        FROM transactions t
        LEFT JOIN categories c ON c.id = t.category_id
        LEFT JOIN wallets w ON w.id = t.wallet_id
        WHERE ${conditions.join(' AND ')}
      ''', args);

      for (final row in rows) {
        final rawType = row['type'] as String;
        activities.add(
          WalletActivity(
            id: row['id'] as String,
            type: rawType == 'income'
                ? WalletActivityType.income
                : WalletActivityType.expense,
            date: row['transaction_date'] as int,
            amount: row['amount'] as int,
            currencyCode: row['currency_code'] as String,
            title: row['title'] as String,
            walletId: row['wallet_id'] as String? ?? walletId,
            walletName: row['wallet_name'] as String?,
            categoryId: row['category_id'] as String?,
            categoryParentId: row['category_parent_id'] as String?,
            categoryName: row['category_name'] as String?,
            categoryIcon: row['category_icon'] as String?,
            description: row['description'] as String?,
            note: row['notes'] as String?,
            createdAt: row['created_at'] as int,
          ),
        );
      }
    }

    final includeTransfers =
        filter == WalletActivityFilter.all ||
        filter == WalletActivityFilter.transfers;

    if (includeTransfers) {
      final conditions = <String>['tr.deleted_at IS NULL'];
      final args = <Object?>[];
      if (walletId != null) {
        conditions.add('(tr.from_wallet_id = ? OR tr.to_wallet_id = ?)');
        args.addAll([walletId, walletId]);
      }
      if (fromDate != null) {
        conditions.add('tr.transfer_date >= ?');
        args.add(fromDate);
      }
      if (toDate != null) {
        conditions.add('tr.transfer_date <= ?');
        args.add(toDate);
      }

      final rows = await db.rawQuery('''
        SELECT
          tr.id, tr.from_wallet_id, tr.to_wallet_id, tr.amount,
          tr.currency_code, tr.transfer_date, tr.note, tr.created_at,
          fw.name AS from_name, tw.name AS to_name,
          fw.type AS from_type, tw.type AS to_type
        FROM transfers tr
        LEFT JOIN wallets fw ON fw.id = tr.from_wallet_id
        LEFT JOIN wallets tw ON tw.id = tr.to_wallet_id
        WHERE ${conditions.join(' AND ')}
      ''', args);

      for (final row in rows) {
        final fromId = row['from_wallet_id'] as String;
        final toId = row['to_wallet_id'] as String;
        final isIncoming = walletId != null && toId == walletId;
        final fromName = row['from_name'] as String? ?? 'Wallet';
        final toName = row['to_name'] as String? ?? 'Wallet';
        final toIsCreditCard = row['to_type'] == WalletType.creditCard.dbValue;
        final type = walletId == null
            ? WalletActivityType.transfer
            : isIncoming
            ? WalletActivityType.transferIn
            : WalletActivityType.transferOut;
        final String title;
        if (walletId == null) {
          title = toIsCreditCard
              ? 'Credit card payment: $fromName → $toName'
              : 'Transfer: $fromName → $toName';
        } else if (isIncoming) {
          title = toIsCreditCard
              ? 'Credit card payment from $fromName'
              : 'Transfer from $fromName';
        } else {
          title = 'Transfer to $toName';
        }
        activities.add(
          WalletActivity(
            id: row['id'] as String,
            type: type,
            date: row['transfer_date'] as int,
            amount: row['amount'] as int,
            currencyCode: row['currency_code'] as String,
            title: title,
            walletId: walletId ?? fromId,
            walletName: walletId == null
                ? null
                : isIncoming
                ? toName
                : fromName,
            note: row['note'] as String?,
            counterpartyWalletName: walletId == null
                ? null
                : isIncoming
                ? fromName
                : toName,
            fromWalletName: fromName,
            toWalletName: toName,
            isCreditCardPayment: toIsCreditCard,
            createdAt: row['created_at'] as int,
          ),
        );
      }
    }

    activities.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });
    return activities.toList(growable: false);
  }

  Wallet _prepareWallet(Wallet wallet) {
    final name = wallet.name.trim();
    if (name.isEmpty) {
      throw const WalletValidationException('Wallet name cannot be empty.');
    }
    final currency = wallet.currencyCode.trim().toUpperCase();
    if (!iso4217CurrencyCodes.contains(currency)) {
      throw WalletValidationException(
        'Currency "$currency" is not a valid ISO 4217 code.',
      );
    }
    if (!wallet.type.isLiability && wallet.openingBalance < 0) {
      throw const WalletValidationException(
        'Opening balance cannot be negative for this wallet type.',
      );
    }
    WalletLedgerEngine.safeInt(
      BigInt.from(wallet.openingBalance),
      label: 'Opening balance',
    );
    if (wallet.type.isLiability) {
      if (wallet.creditLimit <= 0) {
        throw const WalletValidationException(
          'Credit limit must be greater than zero for credit cards.',
        );
      }
    } else if (wallet.creditLimit < 0) {
      throw const WalletValidationException('Credit limit cannot be negative.');
    }
    WalletLedgerEngine.safeInt(
      BigInt.from(wallet.creditLimit),
      label: 'Credit limit',
    );
    final rawDescription = wallet.description?.trim();
    final description = (rawDescription == null || rawDescription.isEmpty)
        ? null
        : rawDescription;
    return wallet.copyWith(
      name: name,
      currencyCode: currency,
      description: description,
      creditLimit: wallet.type.isLiability ? wallet.creditLimit : 0,
    );
  }

  Future<void> _ensureUniqueName(DatabaseExecutor db, Wallet wallet) async {
    final rows = await db.query(
      'wallets',
      columns: ['id'],
      where: 'deleted_at IS NULL AND lower(trim(name)) = lower(?) AND id <> ?',
      whereArgs: [wallet.name, wallet.id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      throw WalletValidationException(
        'A wallet named "${wallet.name}" already exists.',
      );
    }
  }
}
