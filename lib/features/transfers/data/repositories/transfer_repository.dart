import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/finance/wallet_ledger.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/transfer_model.dart';

class InsufficientBalanceException implements Exception {
  const InsufficientBalanceException({
    required this.walletId,
    required this.available,
    required this.required,
  });

  final String walletId;
  final int available;
  final int required;

  @override
  String toString() =>
      'Insufficient balance in wallet $walletId: '
      'available $available, required $required';
}

class CreditCardPaymentExceededException implements Exception {
  const CreditCardPaymentExceededException({
    required this.walletId,
    required this.outstanding,
    required this.requested,
  });

  final String walletId;
  final int outstanding;
  final int requested;

  @override
  String toString() =>
      'Payment amount exceeds the credit card outstanding balance '
      '(outstanding $outstanding, requested $requested).';
}

class InvalidTransferException implements Exception {
  const InvalidTransferException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DuplicateTransferException implements Exception {
  const DuplicateTransferException(this.transferId);

  final String transferId;

  @override
  String toString() => 'Transfer $transferId has already been recorded.';
}

class _WalletInfo {
  const _WalletInfo({
    required this.id,
    required this.type,
    required this.currencyCode,
    required this.isActive,
    required this.openingBalance,
    required this.creditLimit,
  });

  final String id;
  final String type;
  final String currencyCode;
  final bool isActive;
  final int openingBalance;
  final int creditLimit;

  bool get isLiability => type == 'credit_card';
}

class TransferRepository {
  TransferRepository(this._database);

  final AppDatabase _database;

  Future<List<TransferRecord>> getAll({
    String? walletId,
    int? fromDate,
    int? toDate,
    bool includeDeleted = false,
  }) async {
    final db = await _database.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (!includeDeleted) conditions.add('deleted_at IS NULL');
    if (walletId != null) {
      conditions.add('(from_wallet_id = ? OR to_wallet_id = ?)');
      args.addAll([walletId, walletId]);
    }
    if (fromDate != null) {
      conditions.add('transfer_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      conditions.add('transfer_date <= ?');
      args.add(toDate);
    }

    final rows = await db.query(
      'transfers',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'transfer_date DESC, created_at DESC',
    );
    return rows.map(TransferRecord.fromMap).toList(growable: false);
  }

  Future<TransferRecord?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'transfers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TransferRecord.fromMap(rows.first);
  }

  /// Creates the transfer atomically and validates both account sides.
  ///
  /// For a credit card bill payment (asset account -> credit card) the source
  /// asset must have sufficient balance. Payments larger than the outstanding
  /// balance are allowed and become a credit balance (overpayment). Balances
  /// stay derived from transaction and transfer rows, so creating this row
  /// updates both accounts atomically.
  Future<TransferRecord> create(
    TransferRecord transfer, {
    bool allowOverdraft = false,
  }) async {
    return _database.transaction((txn) async {
      await _ensureNotDuplicate(txn, transfer.id);
      await _validateTransfer(txn, transfer, allowOverdraft: allowOverdraft);
      await txn.insert('transfers', transfer.toMap());
      return transfer;
    });
  }

  /// Updates the transfer atomically after re-validating both account sides
  /// against the balances that will result after the edit.
  Future<TransferRecord> update(
    TransferRecord transfer, {
    bool allowOverdraft = false,
  }) async {
    return _database.transaction((txn) async {
      final previous = await _loadTransfer(txn, transfer.id);
      if (previous == null || previous.isDeleted) {
        throw InvalidTransferException('Transfer ${transfer.id} not found.');
      }
      await _validateTransfer(
        txn,
        transfer,
        previous: previous,
        allowOverdraft: allowOverdraft,
      );
      final updated = TransferRecord.fromMap({
        ...transfer.toMap(),
        'updated_at': AppClock.nowMs(),
      });
      final affected = await txn.update(
        'transfers',
        updated.toMap(),
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [transfer.id],
      );
      if (affected == 0) {
        throw InvalidTransferException('Transfer ${transfer.id} not found.');
      }
      return updated;
    });
  }

  Future<void> softDelete(String id) async {
    await _database.transaction((txn) async {
      final previous = await _loadTransfer(txn, id);
      if (previous == null) {
        throw InvalidTransferException('Transfer $id not found.');
      }
      if (previous.isDeleted) return;
      final now = AppClock.nowMs();
      final affected = await txn.update(
        'transfers',
        {'deleted_at': now, 'updated_at': now},
        where: 'id = ? AND deleted_at IS NULL',
        whereArgs: [id],
      );
      if (affected == 0) {
        throw InvalidTransferException('Transfer $id not found.');
      }
    });
  }

  /// Restoring a deleted transfer is validated so it cannot overdraw an asset
  /// account. Credit card overpayments are allowed and tracked separately.
  Future<void> restore(String id) async {
    await _database.transaction((txn) async {
      final previous = await _loadTransfer(txn, id);
      if (previous == null) {
        throw InvalidTransferException('Transfer $id not found.');
      }
      if (!previous.isDeleted) return;
      final active = TransferRecord.fromMap({
        ...previous.toMap(),
        'deleted_at': null,
      });
      await _validateTransfer(txn, active, previous: previous);
      final affected = await txn.update(
        'transfers',
        {'deleted_at': null, 'updated_at': AppClock.nowMs()},
        where: 'id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      if (affected == 0) {
        throw InvalidTransferException('Transfer $id not found.');
      }
    });
  }

  Future<void> _ensureNotDuplicate(DatabaseExecutor txn, String id) async {
    final rows = await txn.query(
      'transfers',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isNotEmpty) throw DuplicateTransferException(id);
  }

  Future<TransferRecord?> _loadTransfer(DatabaseExecutor txn, String id) async {
    final rows = await txn.query(
      'transfers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TransferRecord.fromMap(rows.first);
  }

  Future<_WalletInfo> _loadWallet(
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
      ],
      where: allowDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw InvalidTransferException('Wallet $id not found.');
    }
    final row = rows.first;
    return _WalletInfo(
      id: row['id'] as String,
      type: row['type'] as String,
      currencyCode: row['currency_code'] as String,
      isActive: (row['is_active'] as int) == 1,
      openingBalance: row['opening_balance'] as int,
      creditLimit: row['credit_limit'] as int? ?? 0,
    );
  }

  Future<void> _validateTransfer(
    DatabaseExecutor txn,
    TransferRecord transfer, {
    TransferRecord? previous,
    bool allowOverdraft = false,
  }) async {
    if (transfer.amount <= 0) {
      throw const InvalidTransferException(
        'Transfer amount must be greater than zero.',
      );
    }
    if (transfer.fromWalletId == transfer.toWalletId) {
      throw const InvalidTransferException(
        'From and To wallets must be different.',
      );
    }

    final from = await _loadWallet(txn, transfer.fromWalletId);
    final to = await _loadWallet(txn, transfer.toWalletId);
    if (from.isLiability && to.isLiability) {
      throw const InvalidTransferException(
        'Transfers between credit cards are not supported.',
      );
    }
    if (from.isLiability) {
      throw const InvalidTransferException(
        'Credit cards cannot be used as a transfer source.',
      );
    }

    final previousIsActive = previous != null && !previous.isDeleted;
    final requiresActiveWallets =
        previous == null ||
        !previousIsActive ||
        previous.fromWalletId != from.id ||
        previous.toWalletId != to.id ||
        transfer.deletedAt == null && previous.isDeleted;
    if (requiresActiveWallets && (!from.isActive || !to.isActive)) {
      throw const InvalidTransferException(
        'Both wallets must be active to transfer.',
      );
    }

    if (from.currencyCode != transfer.currencyCode ||
        to.currencyCode != transfer.currencyCode ||
        from.currencyCode != to.currencyCode) {
      throw const InvalidTransferException(
        'Both wallets must use the same currency.',
      );
    }

    final newIsActive = transfer.deletedAt == null;
    if (!newIsActive) return;

    final affectedIds = <String>{
      if (previousIsActive) previous.fromWalletId,
      if (previousIsActive) previous.toWalletId,
      from.id,
      to.id,
    };
    final resolvedWallets = <String, _WalletInfo>{from.id: from, to.id: to};
    for (final id in affectedIds) {
      if (resolvedWallets.containsKey(id)) continue;
      resolvedWallets[id] = await _loadWallet(
        txn,
        id,
        allowDeleted:
            previousIsActive &&
            (previous.fromWalletId == id || previous.toWalletId == id),
      );
    }

    final totals = await WalletLedgerEngine.loadTotals(txn, affectedIds);
    final projections = <String, WalletFlowProjection>{
      for (final id in affectedIds)
        id: WalletFlowProjection(totals[id] ?? WalletFlowTotals.zero),
    };

    if (previousIsActive) {
      projections[previous.fromWalletId]!.addOutgoingTransfer(
        previous.amount,
        sign: -1,
      );
      projections[previous.toWalletId]!.addIncomingTransfer(
        previous.amount,
        sign: -1,
      );
    }

    int? sourceAvailableBefore;
    final sourceInfo = resolvedWallets[from.id]!;
    final sourceProjection = projections[from.id]!;
    final sourceBefore = WalletLedgerEngine.safeInt(
      sourceProjection.balance(
        isLiability: sourceInfo.isLiability,
        openingBalance: sourceInfo.openingBalance,
      ),
      label: 'Wallet balance',
    );
    sourceAvailableBefore = sourceBefore;
    if (!allowOverdraft && sourceBefore < transfer.amount) {
      throw InsufficientBalanceException(
        walletId: from.id,
        available: sourceBefore,
        required: transfer.amount,
      );
    }

    // Payments above the current outstanding balance are accepted and stored
    // as a separate credit balance (overpayment) on the card.
    sourceProjection.addOutgoingTransfer(transfer.amount);
    projections[to.id]!.addIncomingTransfer(transfer.amount);

    for (final id in affectedIds) {
      final wallet = resolvedWallets[id]!;
      final projection = projections[id]!;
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
            isLiability: true,
            openingBalance: wallet.openingBalance,
          ),
          label: 'Credit balance',
        );
        WalletLedgerEngine.safeInt(
          BigInt.from(wallet.creditLimit) - BigInt.from(finalBalance),
          label: 'Available credit',
        );
      }
      if (!allowOverdraft && !wallet.isLiability && finalBalance < 0) {
        if (id == from.id) {
          throw InsufficientBalanceException(
            walletId: from.id,
            available: sourceAvailableBefore,
            required: transfer.amount,
          );
        }
        throw InsufficientBalanceException(
          walletId: id,
          available: finalBalance,
          required: previousIsActive && previous.toWalletId == id
              ? previous.amount
              : 0,
        );
      }
    }
  }
}
