import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/shared/finance/wallet_activity.dart';
import '../../data/repositories/wallet_repository.dart';
import 'wallet_details_state.dart';

class WalletDetailsCubit extends Cubit<WalletDetailsState> {
  WalletDetailsCubit(this._repository) : super(const WalletDetailsInitial());

  final WalletRepository _repository;
  String? _walletId;
  WalletActivityFilterSelection _selection =
      const WalletActivityFilterSelection.all();
  int? _fromDate;
  int? _toDate;
  int _loadSequence = 0;

  Future<void> load(
    String walletId, {
    WalletActivityFilterSelection selection =
        const WalletActivityFilterSelection.all(),
    WalletActivityFilter? filter,
    int? fromDate,
    int? toDate,
  }) async {
    if (isClosed) return;
    _walletId = walletId;
    _selection = filter != null
        ? WalletActivityFilterSelection.fromFilter(filter)
        : selection;
    _fromDate = fromDate;
    _toDate = toDate;
    if (!isClosed) emit(const WalletDetailsLoading());
    await _fetch();
  }

  Future<void> refresh() async {
    if (isClosed) return;
    final id = _walletId;
    if (id == null) return;
    if (state is WalletDetailsLoaded) {
      await _fetch();
    } else {
      await load(
        id,
        selection: _selection,
        fromDate: _fromDate,
        toDate: _toDate,
      );
    }
  }

  Future<void> setSelection(WalletActivityFilterSelection selection) async {
    if (isClosed) return;
    _selection = selection;
    final current = state;
    if (current is WalletDetailsLoaded) {
      emit(current.copyWith(selection: selection));
    }
  }

  Future<void> setFilter(WalletActivityFilter filter) =>
      setSelection(WalletActivityFilterSelection.fromFilter(filter));

  Future<void> setDateRange({int? fromDate, int? toDate}) async {
    if (isClosed) return;
    _fromDate = fromDate;
    _toDate = toDate;
    final current = state;
    if (current is WalletDetailsLoaded) {
      emit(
        current.copyWith(
          fromDate: fromDate,
          toDate: toDate,
          clearDateRange: fromDate == null && toDate == null,
        ),
      );
    }
    await _fetch(emitLoading: false);
  }

  Future<void> clearDateRange() => setDateRange();

  Future<void> _fetch({bool emitLoading = false}) async {
    if (isClosed) return;
    final id = _walletId;
    if (id == null) return;
    final sequence = ++_loadSequence;
    if (emitLoading) emit(const WalletDetailsLoading());
    final selection = _selection;
    final fromDate = _fromDate;
    final toDate = _toDate;
    try {
      final wallet = await _repository.getById(id);
      if (isClosed || sequence != _loadSequence) return;
      if (wallet == null || wallet.isDeleted) {
        emit(const WalletDetailsNotFound());
        return;
      }
      final balance = await _repository.getBalance(id, asOf: toDate);
      if (isClosed || sequence != _loadSequence) return;
      if (balance == null) {
        emit(const WalletDetailsNotFound());
        return;
      }
      final financialSummary = await _repository.getFinancialSummary(
        id,
        fromDate: fromDate,
        toDate: toDate,
      );
      if (isClosed || sequence != _loadSequence) return;
      // Load every activity type so filter-option counts are always available.
      // The loaded state applies the selected filter in memory.
      final activities = await _repository.getWalletActivities(
        id,
        filter: WalletActivityFilter.all,
        fromDate: fromDate,
        toDate: toDate,
      );
      if (isClosed || sequence != _loadSequence) return;
      final activeBalances = await _repository.getBalances();
      if (isClosed || sequence != _loadSequence) return;
      final otherActiveWallets = activeBalances.where(
        (other) => other.walletId != wallet.id && other.isActive,
      );
      final sameCurrencyWallets = otherActiveWallets.where(
        (other) => other.currencyCode == wallet.currencyCode,
      );
      emit(
        WalletDetailsLoaded(
          wallet: wallet,
          balance: balance,
          financialSummary: financialSummary,
          activities: activities,
          hasOtherActiveWallet: otherActiveWallets.isNotEmpty,
          hasSameCurrencyActiveWallet: sameCurrencyWallets.isNotEmpty,
          hasTransferSource: sameCurrencyWallets.any(
            (other) => !other.isLiability && other.balance > 0,
          ),
          hasTransferDestination: sameCurrencyWallets.any(
            (other) => other.isLiability ? other.balance > 0 : true,
          ),
          selection: selection,
          fromDate: fromDate,
          toDate: toDate,
        ),
      );
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(WalletDetailsError(error.toString()));
    }
  }
}
