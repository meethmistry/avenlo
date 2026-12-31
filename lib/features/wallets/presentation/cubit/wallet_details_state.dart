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
    this.filter = WalletActivityFilter.all,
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
  final WalletActivityFilter filter;
  final int? fromDate;
  final int? toDate;

  bool get hasDateRange => fromDate != null || toDate != null;

  List<WalletActivity> get visibleActivities =>
      activities.where((activity) => activity.matches(filter)).toList();

  bool get hasActiveFilters =>
      filter != WalletActivityFilter.all || hasDateRange;

  WalletDetailsLoaded copyWith({
    Wallet? wallet,
    WalletBalance? balance,
    WalletFinancialSummary? financialSummary,
    List<WalletActivity>? activities,
    bool? hasOtherActiveWallet,
    bool? hasSameCurrencyActiveWallet,
    bool? hasTransferSource,
    bool? hasTransferDestination,
    WalletActivityFilter? filter,
    int? fromDate,
    int? toDate,
    bool clearDateRange = false,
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
    filter: filter ?? this.filter,
    fromDate: clearDateRange ? null : (fromDate ?? this.fromDate),
    toDate: clearDateRange ? null : (toDate ?? this.toDate),
  );
}

final class WalletDetailsNotFound extends WalletDetailsState {
  const WalletDetailsNotFound();
}

final class WalletDetailsError extends WalletDetailsState {
  const WalletDetailsError(this.message);

  final String message;
}
