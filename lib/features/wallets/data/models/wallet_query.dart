import 'package:flutter/foundation.dart';

import 'wallet_model.dart';

enum WalletStatusFilter { all, active, inactive }

enum WalletInclusionFilter { all, included, excluded }

enum WalletSortOrder {
  nameAsc,
  nameDesc,
  balanceHigh,
  balanceLow,
  recentlyCreated,
}

/// Pure wallet search/filter/sort rules shared by the repository and cubit.
@immutable
class WalletFilter {
  const WalletFilter({
    this.query = '',
    this.type,
    this.status = WalletStatusFilter.all,
    this.inclusion = WalletInclusionFilter.all,
    this.sort = WalletSortOrder.nameAsc,
  });

  final String query;
  final WalletType? type;
  final WalletStatusFilter status;
  final WalletInclusionFilter inclusion;
  final WalletSortOrder sort;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      type != null ||
      status != WalletStatusFilter.all ||
      inclusion != WalletInclusionFilter.all;

  bool matches(Wallet wallet) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !wallet.name.toLowerCase().contains(q)) {
      return false;
    }
    if (type != null && wallet.type != type) return false;
    if (status == WalletStatusFilter.active && !wallet.isActive) return false;
    if (status == WalletStatusFilter.inactive && wallet.isActive) return false;
    if (inclusion == WalletInclusionFilter.included && !wallet.includeInTotal) {
      return false;
    }
    if (inclusion == WalletInclusionFilter.excluded && wallet.includeInTotal) {
      return false;
    }
    return true;
  }

  List<Wallet> apply(
    List<Wallet> wallets,
    Map<String, WalletBalance> balances,
  ) {
    final result = wallets.where(matches).toList(growable: false);
    final sorted = List<Wallet>.of(result);
    int balanceOf(Wallet wallet) => balances[wallet.id]?.balance ?? 0;

    sorted.sort((a, b) {
      switch (sort) {
        case WalletSortOrder.nameAsc:
          return _compareName(a, b);
        case WalletSortOrder.nameDesc:
          return _compareName(b, a);
        case WalletSortOrder.balanceHigh:
          final byBalance = balanceOf(b).compareTo(balanceOf(a));
          return byBalance != 0 ? byBalance : _compareName(a, b);
        case WalletSortOrder.balanceLow:
          final byBalance = balanceOf(a).compareTo(balanceOf(b));
          return byBalance != 0 ? byBalance : _compareName(a, b);
        case WalletSortOrder.recentlyCreated:
          final byCreated = b.createdAt.compareTo(a.createdAt);
          return byCreated != 0 ? byCreated : _compareName(a, b);
      }
    });
    return sorted;
  }

  static int _compareName(Wallet a, Wallet b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());

  WalletFilter copyWith({
    String? query,
    WalletType? type,
    bool clearType = false,
    WalletStatusFilter? status,
    WalletInclusionFilter? inclusion,
    WalletSortOrder? sort,
  }) => WalletFilter(
    query: query ?? this.query,
    type: clearType ? null : (type ?? this.type),
    status: status ?? this.status,
    inclusion: inclusion ?? this.inclusion,
    sort: sort ?? this.sort,
  );
}
