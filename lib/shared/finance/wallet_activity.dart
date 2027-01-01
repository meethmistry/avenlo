import 'package:flutter/foundation.dart';

enum WalletActivityType {
  income,
  expense,
  transferIn,
  transferOut,

  /// A transfer viewed in the global history (not from one wallet's side).
  transfer;

  bool get isTransfer =>
      this == WalletActivityType.transferIn ||
      this == WalletActivityType.transferOut ||
      this == WalletActivityType.transfer;

  bool get isIncome => this == WalletActivityType.income;
  bool get isExpense => this == WalletActivityType.expense;

  bool get isIncoming =>
      this == WalletActivityType.income ||
      this == WalletActivityType.transferIn;

  bool get isOutgoing =>
      this == WalletActivityType.expense ||
      this == WalletActivityType.transferOut;

  /// Effect on the wallet's stored balance formula.
  int get balanceEffect => isIncoming
      ? 1
      : isOutgoing
      ? -1
      : 0;
}

enum WalletActivityFilter { all, income, expense, transfers, categories }

@immutable
class WalletActivity {
  const WalletActivity({
    required this.id,
    required this.type,
    required this.date,
    required this.amount,
    required this.currencyCode,
    required this.title,
    this.walletId,
    this.walletName,
    this.categoryId,
    this.categoryParentId,
    this.categoryName,
    this.categoryIcon,
    this.description,
    this.note,
    this.counterpartyWalletName,
    this.fromWalletName,
    this.toWalletName,
    this.isCreditCardPayment = false,
    this.createdAt = 0,
  });

  /// Transaction or transfer id.
  final String id;
  final WalletActivityType type;
  final int date;
  final int amount;
  final String currencyCode;
  final String title;
  final String? walletId;
  final String? walletName;

  /// Stored category id on the transaction.
  final String? categoryId;

  /// Parent category id when [categoryId] is a subcategory.
  final String? categoryParentId;

  final String? categoryName;

  /// Stored category icon key (see `categoryIconOptions`), when available.
  final String? categoryIcon;
  final String? description;
  final String? note;
  final String? counterpartyWalletName;
  final String? fromWalletName;
  final String? toWalletName;
  final bool isCreditCardPayment;
  final int createdAt;

  bool get isTransfer => type.isTransfer;

  bool matches(WalletActivityFilter filter) {
    switch (filter) {
      case WalletActivityFilter.all:
        return true;
      case WalletActivityFilter.income:
        return type == WalletActivityType.income;
      case WalletActivityFilter.expense:
        return type == WalletActivityType.expense;
      case WalletActivityFilter.transfers:
        return type.isTransfer;
      case WalletActivityFilter.categories:
        return !type.isTransfer;
    }
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'type': type.name,
    'date': date,
    'amount': amount,
    'currency_code': currencyCode,
    'title': title,
    'wallet_id': walletId,
    'wallet_name': walletName,
    'category_id': categoryId,
    'category_parent_id': categoryParentId,
    'category_name': categoryName,
    'category_icon': categoryIcon,
    'description': description,
    'note': note,
    'counterparty_wallet_name': counterpartyWalletName,
    'from_wallet_name': fromWalletName,
    'to_wallet_name': toWalletName,
    'is_credit_card_payment': isCreditCardPayment,
    'created_at': createdAt,
  };
}

/// Multi-select activity filter with optional category selection.
///
/// [filters] may contain any of `income`, `expense`, `transfers` and
/// `categories`. `all` is exclusive and clears the other filters. When
/// [categoryIds] is not empty, income/expense activities must match either the
/// selected category id, its subcategory id, or its parent main category id.
@immutable
class WalletActivityFilterSelection {
  const WalletActivityFilterSelection({
    this.filters = const {WalletActivityFilter.all},
    this.categoryIds = const {},
  });

  const WalletActivityFilterSelection.all()
    : filters = const {WalletActivityFilter.all},
      categoryIds = const {};

  factory WalletActivityFilterSelection.fromFilter(
    WalletActivityFilter filter,
  ) => filter == WalletActivityFilter.all
      ? const WalletActivityFilterSelection.all()
      : WalletActivityFilterSelection(filters: Set.unmodifiable({filter}));

  final Set<WalletActivityFilter> filters;
  final Set<String> categoryIds;

  bool get isAll =>
      (filters.isEmpty || filters.contains(WalletActivityFilter.all)) &&
      categoryIds.isEmpty;

  bool get hasActiveFilters => !isAll;

  bool get hasCategoryFilter =>
      categoryIds.isNotEmpty ||
      filters.contains(WalletActivityFilter.categories);

  WalletActivityFilterSelection copyWith({
    Set<WalletActivityFilter>? filters,
    Set<String>? categoryIds,
  }) => WalletActivityFilterSelection(
    filters: filters ?? this.filters,
    categoryIds: categoryIds ?? this.categoryIds,
  );

  bool matches(WalletActivity activity) {
    if (isAll) return true;

    final hasExplicitIncome = filters.contains(WalletActivityFilter.income);
    final hasExplicitExpense = filters.contains(WalletActivityFilter.expense);
    final hasCategories =
        filters.contains(WalletActivityFilter.categories) ||
        categoryIds.isNotEmpty;
    final categoriesOnly =
        hasCategories && !hasExplicitIncome && !hasExplicitExpense;

    final bool typeMatches;
    switch (activity.type) {
      case WalletActivityType.income:
        typeMatches = hasExplicitIncome || categoriesOnly;
      case WalletActivityType.expense:
        typeMatches = hasExplicitExpense || categoriesOnly;
      case WalletActivityType.transferIn:
      case WalletActivityType.transferOut:
      case WalletActivityType.transfer:
        typeMatches = filters.contains(WalletActivityFilter.transfers);
    }
    if (!typeMatches) return false;

    if (categoryIds.isNotEmpty && !activity.type.isTransfer) {
      final categoryId = activity.categoryId;
      final parentId = activity.categoryParentId;
      final matchesCategory =
          (categoryId != null && categoryIds.contains(categoryId)) ||
          (parentId != null && categoryIds.contains(parentId));
      if (!matchesCategory) return false;
    }
    return true;
  }
}
