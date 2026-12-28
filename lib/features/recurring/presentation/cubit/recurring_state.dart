import '../../data/models/recurring_model.dart';

sealed class RecurringState {
  const RecurringState();
}

final class RecurringInitial extends RecurringState {
  const RecurringInitial();
}

final class RecurringLoading extends RecurringState {
  const RecurringLoading();
}

final class RecurringLoaded extends RecurringState {
  const RecurringLoaded(this.recurringTransactions);

  final List<RecurringTransaction> recurringTransactions;
}

final class RecurringError extends RecurringState {
  const RecurringError(this.message);

  final String message;
}
