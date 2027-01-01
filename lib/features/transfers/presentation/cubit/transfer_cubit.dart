import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/transfer_model.dart';
import '../../data/repositories/transfer_repository.dart';
import 'transfer_state.dart';

class TransferCubit extends Cubit<TransferState> {
  TransferCubit(this._repository) : super(const TransferInitial());

  final TransferRepository _repository;
  String? _walletId;
  bool _includeDeleted = false;
  int _loadSequence = 0;

  Future<void> load({String? walletId, bool includeDeleted = false}) async {
    if (isClosed) return;
    _walletId = walletId;
    _includeDeleted = includeDeleted;
    emit(const TransferLoading());
    await _fetch();
  }

  Future<bool> create(TransferRecord transfer, {bool allowOverdraft = false}) =>
      _mutate(
        () => _repository.create(transfer, allowOverdraft: allowOverdraft),
      );

  Future<bool> update(TransferRecord transfer) =>
      _mutate(() => _repository.update(transfer));

  Future<bool> softDelete(String id) =>
      _mutate(() => _repository.softDelete(id));

  Future<bool> restore(String id) => _mutate(() => _repository.restore(id));

  Future<TransferRecord?> fetchById(String id) => _repository.getById(id);

  Future<void> refresh() async {
    if (isClosed) return;
    if (state is TransferLoaded) {
      await _fetch();
    } else {
      await load(walletId: _walletId, includeDeleted: _includeDeleted);
    }
  }

  Future<void> _fetch() async {
    if (isClosed) return;
    final sequence = ++_loadSequence;
    final walletId = _walletId;
    final includeDeleted = _includeDeleted;
    try {
      final transfers = await _repository.getAll(
        walletId: walletId,
        includeDeleted: includeDeleted,
      );
      if (isClosed || sequence != _loadSequence) return;
      emit(TransferLoaded(transfers));
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(TransferError(error.toString()));
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (isClosed) return false;
    final sequence = _loadSequence;
    try {
      await action();
      if (isClosed) return false;
      await _fetch();
      return !isClosed && state is TransferLoaded;
    } catch (error) {
      if (!isClosed && sequence == _loadSequence) {
        emit(TransferError(error.toString()));
      }
      return false;
    }
  }
}
