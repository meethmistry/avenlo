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

enum WalletActivityFilter { all, income, expense, transfers }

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
