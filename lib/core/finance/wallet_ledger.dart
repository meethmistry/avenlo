import 'package:sqflite/sqflite.dart';

import 'finance_math.dart';

export 'finance_math.dart' show FinancialOverflowException;

/// Income, expense and transfer totals for a wallet.
class WalletFlowTotals {
  const WalletFlowTotals({
    this.income = 0,
    this.expenses = 0,
    this.incomingTransfers = 0,
    this.outgoingTransfers = 0,
  });

  static const WalletFlowTotals zero = WalletFlowTotals();

  final int income;
  final int expenses;
  final int incomingTransfers;
  final int outgoingTransfers;

  WalletFlowTotals copyWith({
    int? income,
    int? expenses,
    int? incomingTransfers,
    int? outgoingTransfers,
  }) => WalletFlowTotals(
    income: income ?? this.income,
    expenses: expenses ?? this.expenses,
    incomingTransfers: incomingTransfers ?? this.incomingTransfers,
    outgoingTransfers: outgoingTransfers ?? this.outgoingTransfers,
  );
}

/// BigInt-backed projection of a wallet's flows.
///
/// Repositories use this to validate an edit before writing it, so overflow
/// and overdraft checks run against the latest rows inside the same
/// transaction as the write.
class WalletFlowProjection {
  WalletFlowProjection([WalletFlowTotals totals = WalletFlowTotals.zero])
    : income = BigInt.from(totals.income),
      expenses = BigInt.from(totals.expenses),
      incomingTransfers = BigInt.from(totals.incomingTransfers),
      outgoingTransfers = BigInt.from(totals.outgoingTransfers);

  BigInt income;
  BigInt expenses;
  BigInt incomingTransfers;
  BigInt outgoingTransfers;

  void addTransaction({
    required String type,
    required int amount,
    int sign = 1,
  }) {
    final delta = BigInt.from(amount) * BigInt.from(sign);
    if (type == 'income') {
      income += delta;
    } else {
      expenses += delta;
    }
  }

  void addIncomingTransfer(int amount, {int sign = 1}) {
    incomingTransfers += BigInt.from(amount) * BigInt.from(sign);
  }

  void addOutgoingTransfer(int amount, {int sign = 1}) {
    outgoingTransfers += BigInt.from(amount) * BigInt.from(sign);
  }

  /// Signed net before clamping. For liabilities this may be negative,
  /// representing an overpayment / credit balance.
  BigInt signedBalance({
    required bool isLiability,
    required int openingBalance,
  }) {
    final opening = BigInt.from(openingBalance);
    return isLiability
        ? opening + expenses - income + outgoingTransfers - incomingTransfers
        : opening + income - expenses + incomingTransfers - outgoingTransfers;
  }

  /// Displayed wallet balance: asset balance for assets and the outstanding
  /// amount (never negative, never capped at the limit) for credit cards.
  BigInt balance({required bool isLiability, required int openingBalance}) {
    final signed = signedBalance(
      isLiability: isLiability,
      openingBalance: openingBalance,
    );
    if (!isLiability) return signed;
    return signed > BigInt.zero ? signed : BigInt.zero;
  }

  /// Credit card overpayment / credit balance: the negative part of the signed
  /// net. Always zero for asset wallets.
  BigInt creditBalance({
    required bool isLiability,
    required int openingBalance,
  }) {
    if (!isLiability) return BigInt.zero;
    final signed = signedBalance(
      isLiability: isLiability,
      openingBalance: openingBalance,
    );
    return signed < BigInt.zero ? -signed : BigInt.zero;
  }

  WalletFlowTotals toTotals() => WalletFlowTotals(
    income: WalletLedgerEngine.safeInt(income, label: 'Total income'),
    expenses: WalletLedgerEngine.safeInt(expenses, label: 'Total expenses'),
    incomingTransfers: WalletLedgerEngine.safeInt(
      incomingTransfers,
      label: 'Total incoming transfers',
    ),
    outgoingTransfers: WalletLedgerEngine.safeInt(
      outgoingTransfers,
      label: 'Total outgoing transfers',
    ),
  );
}

enum WalletLedgerEntryType { income, expense, transferIn, transferOut }

/// One chronologically ordered ledger movement with the wallet balance after
/// applying it.
class WalletLedgerEntry {
  const WalletLedgerEntry({
    required this.id,
    required this.type,
    required this.date,
    required this.createdAt,
    required this.amount,
    required this.delta,
    required this.balanceAfter,
    this.creditBalanceAfter = 0,
  });

  final String id;
  final WalletLedgerEntryType type;
  final int date;
  final int createdAt;
  final int amount;

  /// Change applied to the wallet's signed balance (asset balance for assets,
  /// signed liability net for credit cards).
  final int delta;

  /// Running asset balance, or running outstanding amount (clamped at zero)
  /// for credit cards.
  final int balanceAfter;

  /// Running credit card overpayment after this entry; always zero for assets.
  final int creditBalanceAfter;

  int get balance => balanceAfter;

  int get creditBalance => creditBalanceAfter;
}

/// Deterministic, date-aware wallet balance calculations.
///
/// Current balances include all non-deleted records. Historical requests use
/// an inclusive upper bound on the record's effective date/timestamp. Ledger
/// entries with the same timestamp are ordered deterministically by creation
/// time, record kind and id.
class WalletLedgerEngine {
  const WalletLedgerEngine._();

  static const int maxSqliteInteger = FinanceMath.maxSqliteInteger;
  static const int minSqliteInteger = FinanceMath.minSqliteInteger;

  static int safeInt(BigInt value, {String label = 'Financial amount'}) =>
      FinanceMath.safeInt(value, label: label);

  static int incomeDelta(WalletLedgerEntryType type, int amount) =>
      type == WalletLedgerEntryType.income ? amount : -amount;

  /// Signed net before clamping liability overpayments.
  static BigInt signedBalanceFromTotals({
    required bool isLiability,
    required int openingBalance,
    required WalletFlowTotals totals,
  }) {
    final opening = BigInt.from(openingBalance);
    final income = BigInt.from(totals.income);
    final expenses = BigInt.from(totals.expenses);
    final incoming = BigInt.from(totals.incomingTransfers);
    final outgoing = BigInt.from(totals.outgoingTransfers);
    return isLiability
        ? opening + expenses - income + outgoing - incoming
        : opening + income - expenses + incoming - outgoing;
  }

  /// Displayed balance: asset balance for assets, clamped outstanding for
  /// credit cards.
  static BigInt balanceFromTotals({
    required bool isLiability,
    required int openingBalance,
    required WalletFlowTotals totals,
  }) {
    final signed = signedBalanceFromTotals(
      isLiability: isLiability,
      openingBalance: openingBalance,
      totals: totals,
    );
    if (!isLiability) return signed;
    return signed > BigInt.zero ? signed : BigInt.zero;
  }

  /// Credit card overpayment for the given totals; always zero for assets.
  static BigInt creditBalanceFromTotals({
    required bool isLiability,
    required int openingBalance,
    required WalletFlowTotals totals,
  }) {
    if (!isLiability) return BigInt.zero;
    final signed = signedBalanceFromTotals(
      isLiability: isLiability,
      openingBalance: openingBalance,
      totals: totals,
    );
    return signed < BigInt.zero ? -signed : BigInt.zero;
  }

  static int safeBalance({
    required bool isLiability,
    required int openingBalance,
    required WalletFlowTotals totals,
  }) => safeInt(
    balanceFromTotals(
      isLiability: isLiability,
      openingBalance: openingBalance,
      totals: totals,
    ),
    label: 'Wallet balance',
  );

  static BigInt transactionEffect({
    required bool isLiability,
    required String type,
    required int amount,
  }) {
    final value = BigInt.from(amount);
    if (isLiability) {
      return type == 'expense' ? value : -value;
    }
    return type == 'income' ? value : -value;
  }

  static BigInt transferEffect({
    required bool isLiability,
    required bool incoming,
    required int amount,
  }) {
    final value = BigInt.from(amount);
    if (isLiability) {
      return incoming ? -value : value;
    }
    return incoming ? value : -value;
  }

  /// Minimum non-negative opening balance an asset wallet needs so its
  /// resulting balance does not go below zero.
  static int minimumAssetOpeningBalance(WalletFlowTotals totals) {
    final netFlow =
        BigInt.from(totals.income) -
        BigInt.from(totals.expenses) +
        BigInt.from(totals.incomingTransfers) -
        BigInt.from(totals.outgoingTransfers);
    final minimum = netFlow < BigInt.zero ? -netFlow : BigInt.zero;
    return safeInt(minimum, label: 'Minimum opening balance');
  }

  /// Loads non-deleted income/expense/transfer totals per wallet.
  ///
  /// [fromDate] and [asOf]/[toDate] are inclusive bounds. When both [asOf] and
  /// [toDate] are supplied, [asOf] takes precedence.
  static Future<Map<String, WalletFlowTotals>> loadTotals(
    DatabaseExecutor db,
    Iterable<String> walletIds, {
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final ids = walletIds.toSet();
    if (ids.isEmpty) return const <String, WalletFlowTotals>{};
    final cutoff = asOf ?? toDate;

    final income = <String, BigInt>{};
    final expenses = <String, BigInt>{};
    final incoming = <String, BigInt>{};
    final outgoing = <String, BigInt>{};

    final txConditions = <String>['deleted_at IS NULL'];
    final txArgs = <Object?>[];
    if (fromDate != null) {
      txConditions.add('transaction_date >= ?');
      txArgs.add(fromDate);
    }
    if (cutoff != null) {
      txConditions.add('transaction_date <= ?');
      txArgs.add(cutoff);
    }
    final txRows = await db.query(
      'transactions',
      columns: ['wallet_id', 'type', 'amount'],
      where: txConditions.join(' AND '),
      whereArgs: txArgs,
    );
    for (final row in txRows) {
      final walletId = row['wallet_id'] as String;
      if (!ids.contains(walletId)) continue;
      final amount = BigInt.from(row['amount'] as int);
      if (row['type'] == 'income') {
        income[walletId] = (income[walletId] ?? BigInt.zero) + amount;
      } else {
        expenses[walletId] = (expenses[walletId] ?? BigInt.zero) + amount;
      }
    }

    final transferConditions = <String>['deleted_at IS NULL'];
    final transferArgs = <Object?>[];
    if (fromDate != null) {
      transferConditions.add('transfer_date >= ?');
      transferArgs.add(fromDate);
    }
    if (cutoff != null) {
      transferConditions.add('transfer_date <= ?');
      transferArgs.add(cutoff);
    }
    final transferRows = await db.query(
      'transfers',
      columns: ['from_wallet_id', 'to_wallet_id', 'amount'],
      where: transferConditions.join(' AND '),
      whereArgs: transferArgs,
    );
    for (final row in transferRows) {
      final fromId = row['from_wallet_id'] as String;
      final toId = row['to_wallet_id'] as String;
      final amount = BigInt.from(row['amount'] as int);
      if (ids.contains(toId)) {
        incoming[toId] = (incoming[toId] ?? BigInt.zero) + amount;
      }
      if (ids.contains(fromId)) {
        outgoing[fromId] = (outgoing[fromId] ?? BigInt.zero) + amount;
      }
    }

    return <String, WalletFlowTotals>{
      for (final id in ids)
        id: WalletFlowTotals(
          income: safeInt(income[id] ?? BigInt.zero, label: 'Total income'),
          expenses: safeInt(
            expenses[id] ?? BigInt.zero,
            label: 'Total expenses',
          ),
          incomingTransfers: safeInt(
            incoming[id] ?? BigInt.zero,
            label: 'Total incoming transfers',
          ),
          outgoingTransfers: safeInt(
            outgoing[id] ?? BigInt.zero,
            label: 'Total outgoing transfers',
          ),
        ),
    };
  }

  /// Builds a deterministic chronological ledger for one wallet.
  ///
  /// [fromDate] filters the returned entries only; earlier records still
  /// contribute to each returned entry's running balance. [toDate] and [asOf]
  /// are inclusive upper bounds (`asOf` takes precedence when both are given).
  static Future<List<WalletLedgerEntry>> buildLedger(
    DatabaseExecutor db, {
    required String walletId,
    required bool isLiability,
    required int openingBalance,
    int? fromDate,
    int? toDate,
    int? asOf,
  }) async {
    final cutoff = asOf ?? toDate;
    final txConditions = <String>['wallet_id = ?', 'deleted_at IS NULL'];
    final txArgs = <Object?>[walletId];
    if (cutoff != null) {
      txConditions.add('transaction_date <= ?');
      txArgs.add(cutoff);
    }
    final txRows = await db.query(
      'transactions',
      columns: ['id', 'type', 'amount', 'transaction_date', 'created_at'],
      where: txConditions.join(' AND '),
      whereArgs: txArgs,
    );

    final transferConditions = <String>[
      '(from_wallet_id = ? OR to_wallet_id = ?)',
      'deleted_at IS NULL',
    ];
    final transferArgs = <Object?>[walletId, walletId];
    if (cutoff != null) {
      transferConditions.add('transfer_date <= ?');
      transferArgs.add(cutoff);
    }
    final transferRows = await db.query(
      'transfers',
      columns: [
        'id',
        'from_wallet_id',
        'to_wallet_id',
        'amount',
        'transfer_date',
        'created_at',
      ],
      where: transferConditions.join(' AND '),
      whereArgs: transferArgs,
    );

    final rawEvents = <_LedgerEvent>[];
    for (final row in txRows) {
      final type = row['type'] as String;
      final amount = row['amount'] as int;
      rawEvents.add(
        _LedgerEvent(
          id: row['id'] as String,
          kindOrder: 0,
          type: type == 'income'
              ? WalletLedgerEntryType.income
              : WalletLedgerEntryType.expense,
          date: row['transaction_date'] as int,
          createdAt: row['created_at'] as int,
          amount: amount,
          delta: transactionEffect(
            isLiability: isLiability,
            type: type,
            amount: amount,
          ),
        ),
      );
    }
    for (final row in transferRows) {
      final amount = row['amount'] as int;
      final incoming = row['to_wallet_id'] == walletId;
      rawEvents.add(
        _LedgerEvent(
          id: row['id'] as String,
          kindOrder: 1,
          type: incoming
              ? WalletLedgerEntryType.transferIn
              : WalletLedgerEntryType.transferOut,
          date: row['transfer_date'] as int,
          createdAt: row['created_at'] as int,
          amount: amount,
          delta: transferEffect(
            isLiability: isLiability,
            incoming: incoming,
            amount: amount,
          ),
        ),
      );
    }

    rawEvents.sort((a, b) {
      var result = a.date.compareTo(b.date);
      if (result != 0) return result;
      result = a.createdAt.compareTo(b.createdAt);
      if (result != 0) return result;
      result = a.kindOrder.compareTo(b.kindOrder);
      if (result != 0) return result;
      return a.id.compareTo(b.id);
    });

    var running = BigInt.from(openingBalance);
    final entries = <WalletLedgerEntry>[];
    for (final event in rawEvents) {
      running += event.delta;
      final safeDelta = safeInt(event.delta, label: 'Ledger movement');
      final BigInt displayed;
      final BigInt credit;
      if (isLiability) {
        displayed = running > BigInt.zero ? running : BigInt.zero;
        credit = running < BigInt.zero ? -running : BigInt.zero;
      } else {
        displayed = running;
        credit = BigInt.zero;
      }
      final safeDisplayed = safeInt(displayed, label: 'Wallet balance');
      final safeCredit = safeInt(credit, label: 'Credit balance');
      if (fromDate != null && event.date < fromDate) continue;
      entries.add(
        WalletLedgerEntry(
          id: event.id,
          type: event.type,
          date: event.date,
          createdAt: event.createdAt,
          amount: event.amount,
          delta: safeDelta,
          balanceAfter: safeDisplayed,
          creditBalanceAfter: safeCredit,
        ),
      );
    }
    return List<WalletLedgerEntry>.unmodifiable(entries);
  }
}

class _LedgerEvent {
  const _LedgerEvent({
    required this.id,
    required this.kindOrder,
    required this.type,
    required this.date,
    required this.createdAt,
    required this.amount,
    required this.delta,
  });

  final String id;
  final int kindOrder;
  final WalletLedgerEntryType type;
  final int date;
  final int createdAt;
  final int amount;
  final BigInt delta;
}
