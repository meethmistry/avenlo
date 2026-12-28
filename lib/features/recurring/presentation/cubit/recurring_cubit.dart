import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/features/transactions/data/models/transaction_model.dart';

import '../../data/models/recurring_model.dart';
import '../../data/repositories/recurring_repository.dart';
import 'recurring_state.dart';

class RecurringCubit extends Cubit<RecurringState> {
  RecurringCubit(this._repository) : super(const RecurringInitial());

  final RecurringRepository _repository;
  bool? _isActive;

  Future<void> load({bool? isActive}) async {
    _isActive = isActive;
    emit(const RecurringLoading());
    try {
      final recurring = await _repository.getAll(isActive: isActive);
      emit(RecurringLoaded(recurring));
    } catch (error) {
      emit(RecurringError(error.toString()));
    }
  }

  Future<bool> create(RecurringTransaction recurring) =>
      _mutate(() => _repository.create(recurring));

  Future<bool> update(RecurringTransaction recurring) =>
      _mutate(() => _repository.update(recurring));

  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));

  Future<TransactionRecord?> generateNext(
    String recurringId, {
    PaymentMethod paymentMethod = PaymentMethod.other,
  }) async {
    try {
      final transaction = await _repository.generateNextTransaction(
        recurringId,
        paymentMethod: paymentMethod,
      );
      await load(isActive: _isActive);
      return transaction;
    } catch (error) {
      emit(RecurringError(error.toString()));
      return null;
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load(isActive: _isActive);
      return true;
    } catch (error) {
      emit(RecurringError(error.toString()));
      return false;
    }
  }
}
