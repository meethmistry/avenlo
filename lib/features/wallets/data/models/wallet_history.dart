import 'package:flutter/foundation.dart';

/// Counts of records that reference a wallet and must be preserved.
@immutable
class WalletHistoryInfo {
  const WalletHistoryInfo({
    this.transactionCount = 0,
    this.transferCount = 0,
    this.recurringCount = 0,
    this.savingsContributionCount = 0,
  });

  final int transactionCount;
  final int transferCount;
  final int recurringCount;
  final int savingsContributionCount;

  bool get hasAny =>
      transactionCount > 0 ||
      transferCount > 0 ||
      recurringCount > 0 ||
      savingsContributionCount > 0;

  bool get hasTransactionsOrTransfers =>
      transactionCount > 0 || transferCount > 0;

  int get totalCount =>
      transactionCount +
      transferCount +
      recurringCount +
      savingsContributionCount;

  String get reason {
    if (!hasAny) return '';
    final parts = <String>[];
    if (transactionCount > 0) {
      parts.add(
        '$transactionCount transaction${transactionCount == 1 ? '' : 's'}',
      );
    }
    if (transferCount > 0) {
      parts.add('$transferCount transfer${transferCount == 1 ? '' : 's'}');
    }
    if (recurringCount > 0) {
      parts.add(
        '$recurringCount recurring rule${recurringCount == 1 ? '' : 's'}',
      );
    }
    if (savingsContributionCount > 0) {
      parts.add(
        '$savingsContributionCount savings contribution'
        '${savingsContributionCount == 1 ? '' : 's'}',
      );
    }
    return parts.join(', ');
  }

  @override
  String toString() => 'WalletHistoryInfo($reason)';
}

class WalletValidationException implements Exception {
  const WalletValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Thrown when editing a wallet's opening balance would leave an asset wallet
/// with a negative derived balance.
class WalletOpeningBalanceException extends WalletValidationException {
  WalletOpeningBalanceException({
    required this.minimumOpeningBalance,
    required this.resultingBalance,
  }) : super(
         'Opening balance is too low. Minimum permitted opening balance is '
         '$minimumOpeningBalance minor units (resulting balance '
         '$resultingBalance minor units).',
       );

  /// Smallest non-negative opening balance that keeps the derived balance at
  /// or above zero with all currently stored records.
  final int minimumOpeningBalance;

  /// Derived asset balance that the rejected opening balance would produce.
  final int resultingBalance;
}

class WalletNotFoundException implements Exception {
  const WalletNotFoundException(this.walletId);

  final String walletId;

  @override
  String toString() => 'Wallet not found';
}

class WalletDeletionNotAllowedException implements Exception {
  const WalletDeletionNotAllowedException(this.history);

  final WalletHistoryInfo history;

  @override
  String toString() =>
      'Cannot delete a wallet with financial history '
      '(${history.reason}). Deactivate it instead.';
}
