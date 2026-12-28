import '../../data/models/transaction_model.dart';

sealed class TransactionState {
  const TransactionState();
}

final class TransactionInitial extends TransactionState {
  const TransactionInitial();
}

final class TransactionLoading extends TransactionState {
  const TransactionLoading();
}

final class TransactionLoaded extends TransactionState {
  const TransactionLoaded({required this.transactions, this.totals});

  final List<TransactionRecord> transactions;
  final TransactionTotals? totals;
}

final class TransactionError extends TransactionState {
  const TransactionError(this.message);

  final String message;
}
