import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/transaction_model.dart';
import '../../data/repositories/transaction_repository.dart';
import 'transaction_state.dart';

class TransactionCubit extends Cubit<TransactionState> {
  TransactionCubit(this._repository) : super(const TransactionInitial());

  final TransactionRepository _repository;
  int? _fromDate;
  int? _toDate;
  String? _walletId;
  String? _categoryId;
  TransactionType? _type;
  bool _includeDeleted = false;
  String? _currencyCode;
  int _loadSequence = 0;

  Future<void> load({
    int? fromDate,
    int? toDate,
    String? walletId,
    String? categoryId,
    TransactionType? type,
    bool includeDeleted = false,
    String? currencyCode,
  }) async {
    if (isClosed) return;
    _fromDate = fromDate;
    _toDate = toDate;
    _walletId = walletId;
    _categoryId = categoryId;
    _type = type;
    _includeDeleted = includeDeleted;
    _currencyCode = currencyCode;

    emit(const TransactionLoading());
    await _fetch();
  }

  Future<void> refresh() async {
    if (isClosed) return;
    if (state is TransactionLoaded) {
      await _fetch();
    } else {
      await load(
        fromDate: _fromDate,
        toDate: _toDate,
        walletId: _walletId,
        categoryId: _categoryId,
        type: _type,
        includeDeleted: _includeDeleted,
        currencyCode: _currencyCode,
      );
    }
  }

  Future<bool> create(TransactionRecord transaction) =>
      _mutate(() => _repository.create(transaction));

  Future<bool> update(TransactionRecord transaction) =>
      _mutate(() => _repository.update(transaction));

  Future<bool> softDelete(String id) =>
      _mutate(() => _repository.softDelete(id));

  Future<bool> restore(String id) => _mutate(() => _repository.restore(id));

  Future<TransactionRecord?> fetchById(String id) => _repository.getById(id);

  Future<void> _fetch() async {
    if (isClosed) return;
    final sequence = ++_loadSequence;
    final fromDate = _fromDate;
    final toDate = _toDate;
    final walletId = _walletId;
    final categoryId = _categoryId;
    final type = _type;
    final includeDeleted = _includeDeleted;
    final currencyCode = _currencyCode;
    try {
      final transactions = await _repository.getAll(
        fromDate: fromDate,
        toDate: toDate,
        walletId: walletId,
        categoryId: categoryId,
        type: type,
        includeDeleted: includeDeleted,
      );
      if (isClosed || sequence != _loadSequence) return;
      final totals = currencyCode == null
          ? null
          : await _repository.getTotals(
              currencyCode: currencyCode,
              fromDate: fromDate,
              toDate: toDate,
            );
      if (isClosed || sequence != _loadSequence) return;
      emit(TransactionLoaded(transactions: transactions, totals: totals));
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(TransactionError(error.toString()));
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (isClosed) return false;
    final sequence = _loadSequence;
    try {
      await action();
      if (isClosed) return false;
      await _fetch();
      return !isClosed && state is TransactionLoaded;
    } catch (error) {
      if (!isClosed && sequence == _loadSequence) {
        emit(TransactionError(error.toString()));
      }
      return false;
    }
  }
}
