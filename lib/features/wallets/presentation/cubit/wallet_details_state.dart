import 'package:avenlo/shared/finance/wallet_activity.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_summary.dart';

sealed class WalletDetailsState {
  const WalletDetailsState();
}

final class WalletDetailsInitial extends WalletDetailsState {
  const WalletDetailsInitial();
}

final class WalletDetailsLoading extends WalletDetailsState {
  const WalletDetailsLoading();
}

final class WalletDetailsLoaded extends WalletDetailsState {
  const WalletDetailsLoaded({
    required this.wallet,
    required this.balance,
    required this.financialSummary,
    required this.activities,
    this.hasOtherActiveWallet = false,
    this.hasSameCurrencyActiveWallet = false,
    this.hasTransferSource = false,
    this.hasTransferDestination = false,
    this.selection = const WalletActivityFilterSelection.all(),
    this.fromDate,
    this.toDate,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final WalletFinancialSummary financialSummary;
  final List<WalletActivity> activities;
  final bool hasOtherActiveWallet;
  final bool hasSameCurrencyActiveWallet;
  final bool hasTransferSource;
  final bool hasTransferDestination;
  final WalletActivityFilterSelection selection;
  final int? fromDate;
  final int? toDate;

  /// Primary activity filter for simple single-type selections. Multi-select
  /// selections are represented by [selection]; this getter preserves the
  /// legacy API for callers that only need a single filter value.
  WalletActivityFilter get filter {
    if (selection.isAll) return WalletActivityFilter.all;
    final activeTypes = selection.filters
        .where(
          (filter) =>
              filter != WalletActivityFilter.all &&
              filter != WalletActivityFilter.categories,
        )
        .toSet();
    if (activeTypes.length == 1 &&
        selection.categoryIds.isEmpty &&
        !selection.filters.contains(WalletActivityFilter.categories)) {
      return activeTypes.single;
    }
    if (activeTypes.isEmpty && selection.hasCategoryFilter) {
      return WalletActivityFilter.categories;
    }
    return WalletActivityFilter.all;
  }

  bool get hasDateRange => fromDate != null || toDate != null;

  List<WalletActivity> get visibleActivities =>
      activities.where(selection.matches).toList();

  bool get hasActiveFilters => selection.hasActiveFilters || hasDateRange;

  WalletDetailsLoaded copyWith({
    Wallet? wallet,
    WalletBalance? balance,
    WalletFinancialSummary? financialSummary,
    List<WalletActivity>? activities,
    bool? hasOtherActiveWallet,
    bool? hasSameCurrencyActiveWallet,
    bool? hasTransferSource,
    bool? hasTransferDestination,
    WalletActivityFilterSelection? selection,
    WalletActivityFilter? filter,
    int? fromDate,
    int? toDate,
    bool clearDateRange = false,
    bool clearFromDate = false,
    bool clearToDate = false,
  }) => WalletDetailsLoaded(
    wallet: wallet ?? this.wallet,
    balance: balance ?? this.balance,
    financialSummary: financialSummary ?? this.financialSummary,
    activities: activities ?? this.activities,
    hasOtherActiveWallet: hasOtherActiveWallet ?? this.hasOtherActiveWallet,
    hasSameCurrencyActiveWallet:
        hasSameCurrencyActiveWallet ?? this.hasSameCurrencyActiveWallet,
    hasTransferSource: hasTransferSource ?? this.hasTransferSource,
    hasTransferDestination:
        hasTransferDestination ?? this.hasTransferDestination,
    selection:
        selection ??
        (filter != null
            ? WalletActivityFilterSelection.fromFilter(filter)
            : this.selection),
    fromDate: clearDateRange || clearFromDate
        ? null
        : (fromDate ?? this.fromDate),
    toDate: clearDateRange || clearToDate
        ? null
        : (toDate ?? this.toDate),
  );
}

final class WalletDetailsNotFound extends WalletDetailsState {
  const WalletDetailsNotFound();
}

final class WalletDetailsError extends WalletDetailsState {
  const WalletDetailsError(this.message);

  final String message;
}
