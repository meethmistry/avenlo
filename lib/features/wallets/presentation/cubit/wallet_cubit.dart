import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/wallet_history.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_query.dart';
import '../../data/models/wallet_summary.dart';
import '../../data/repositories/wallet_repository.dart';
import 'wallet_state.dart';

class WalletCubit extends Cubit<WalletState> {
  WalletCubit(this._repository) : super(const WalletInitial());

  final WalletRepository _repository;
  bool _includeInactive = false;
  WalletFilter _filter = const WalletFilter();
  String? _lastSelectedWalletId;
  int _loadSequence = 0;

  WalletFilter get filter => _filter;
  bool get includeInactive => _includeInactive;

  /// Last wallet chosen in a transaction form during this session.
  String? get lastSelectedWalletId => _lastSelectedWalletId;

  Future<void> load({bool includeInactive = false}) async {
    if (isClosed) return;
    _includeInactive = includeInactive;
    emit(const WalletLoading());
    await _load();
  }

  /// Reloads without flashing a full-screen loading state when data exists.
  Future<void> refresh() async {
    if (isClosed) return;
    if (state is WalletLoaded) {
      await _load();
    } else {
      await load(includeInactive: _includeInactive);
    }
  }

  Future<void> refreshBalances() => refresh();

  Future<void> loadSummary() async {
    if (isClosed) return;
    final sequence = _loadSequence;
    try {
      final summary = await _repository.getSummary();
      if (isClosed || sequence != _loadSequence) return;
      final current = state;
      if (current is WalletLoaded) {
        emit(current.copyWith(summary: summary));
      } else {
        await load(includeInactive: _includeInactive);
      }
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(WalletError(error.toString()));
    }
  }

  Future<void> loadActive() => load(includeInactive: false);

  Future<void> _load() async {
    final sequence = ++_loadSequence;
    try {
      final wallets = await _repository.getAll(
        includeInactive: _includeInactive,
      );
      if (isClosed || sequence != _loadSequence) return;
      final balances = await _repository.getBalances(
        includeInactive: _includeInactive,
      );
      if (isClosed || sequence != _loadSequence) return;
      final summary = await _repository.getSummary();
      if (isClosed || sequence != _loadSequence) return;
      emit(
        WalletLoaded(
          wallets: wallets,
          balances: {for (final balance in balances) balance.walletId: balance},
          summary: summary,
          filter: _filter,
        ),
      );
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(WalletError(error.toString()));
    }
  }

  Future<bool> create(Wallet wallet) =>
      _mutate(() => _repository.create(wallet));

  Future<bool> update(Wallet wallet) =>
      _mutate(() => _repository.update(wallet));

  Future<bool> setActive(String id, {required bool isActive}) =>
      _mutate(() => _repository.setActive(id, isActive: isActive));

  Future<bool> toggleActive(Wallet wallet) =>
      setActive(wallet.id, isActive: !wallet.isActive);

  Future<bool> setIncludeInTotal(String id, {required bool includeInTotal}) =>
      _mutate(
        () => _repository.setIncludeInTotal(id, includeInTotal: includeInTotal),
      );

  Future<bool> toggleIncludeInTotal(Wallet wallet) =>
      setIncludeInTotal(wallet.id, includeInTotal: !wallet.includeInTotal);

  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));

  Future<bool> softDelete(String id) =>
      _mutate(() => _repository.softDelete(id));

  Future<bool> restore(String id) => _mutate(() => _repository.restore(id));

  Future<WalletHistoryInfo> historyInfo(String id) =>
      _repository.getHistoryInfo(id);

  Future<Wallet?> fetchById(String id) => _repository.getById(id);

  Future<WalletFinancialSummary> financialSummary(String id) =>
      _repository.getFinancialSummary(id);

  void rememberWalletSelection(String walletId) {
    _lastSelectedWalletId = walletId;
  }

  // ---------------------------------------------------------------------------
  // Search / filter / sort (pure, no database query needed)
  // ---------------------------------------------------------------------------
  void setSearchQuery(String query) =>
      _setFilter(_filter.copyWith(query: query));

  void setTypeFilter(WalletType? type) => _setFilter(
    type == null
        ? _filter.copyWith(clearType: true)
        : _filter.copyWith(type: type),
  );

  void setStatusFilter(WalletStatusFilter status) =>
      _setFilter(_filter.copyWith(status: status));

  void setInclusionFilter(WalletInclusionFilter inclusion) =>
      _setFilter(_filter.copyWith(inclusion: inclusion));

  void setSortOrder(WalletSortOrder sort) =>
      _setFilter(_filter.copyWith(sort: sort));

  void applyFilter(WalletFilter filter) => _setFilter(filter);

  void clearFilters() => _setFilter(const WalletFilter());

  void _setFilter(WalletFilter filter) {
    _filter = filter;
    if (isClosed) return;
    final current = state;
    if (current is WalletLoaded) {
      emit(current.copyWith(filter: filter));
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (isClosed) return false;
    final sequence = _loadSequence;
    try {
      await action();
      if (isClosed) return false;
      await _load();
      return !isClosed && state is WalletLoaded;
    } catch (error) {
      if (!isClosed && sequence == _loadSequence) {
        emit(WalletError(error.toString(), cause: error));
      }
      return false;
    }
  }
}
