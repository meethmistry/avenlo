import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/shared/finance/wallet_activity.dart';
import '../../data/repositories/wallet_repository.dart';
import 'wallet_details_state.dart';

class WalletDetailsCubit extends Cubit<WalletDetailsState> {
  WalletDetailsCubit(this._repository) : super(const WalletDetailsInitial());

  final WalletRepository _repository;
  String? _walletId;
  WalletActivityFilter _filter = WalletActivityFilter.all;
  int? _fromDate;
  int? _toDate;
  int _loadSequence = 0;

  Future<void> load(
    String walletId, {
    WalletActivityFilter filter = WalletActivityFilter.all,
    int? fromDate,
    int? toDate,
  }) async {
    if (isClosed) return;
    _walletId = walletId;
    _filter = filter;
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
      await load(id, filter: _filter, fromDate: _fromDate, toDate: _toDate);
    }
  }

  Future<void> setFilter(WalletActivityFilter filter) async {
    if (isClosed) return;
    _filter = filter;
    final current = state;
    if (current is WalletDetailsLoaded) {
      emit(current.copyWith(filter: filter));
    }
    await _fetch(emitLoading: false);
  }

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
    final filter = _filter;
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
      final activities = await _repository.getWalletActivities(
        id,
        filter: filter,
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
          filter: filter,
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
