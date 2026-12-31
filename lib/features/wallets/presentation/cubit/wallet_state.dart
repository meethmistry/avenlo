import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_query.dart';
import '../../data/models/wallet_summary.dart';

sealed class WalletState {
  const WalletState();
}

final class WalletInitial extends WalletState {
  const WalletInitial();
}

final class WalletLoading extends WalletState {
  const WalletLoading();
}

final class WalletLoaded extends WalletState {
  const WalletLoaded({
    required this.wallets,
    required this.balances,
    this.summary = const WalletSummary(),
    this.filter = const WalletFilter(),
  });

  final List<Wallet> wallets;
  final Map<String, WalletBalance> balances;
  final WalletSummary summary;
  final WalletFilter filter;

  bool get isEmpty => wallets.isEmpty;

  List<Wallet> get visibleWallets => filter.apply(wallets, balances);

  List<Wallet> get activeWallets =>
      wallets.where((wallet) => wallet.isActive).toList(growable: false);

  WalletBalance? balanceFor(String walletId) => balances[walletId];

  Wallet? walletById(String walletId) {
    for (final wallet in wallets) {
      if (wallet.id == walletId) return wallet;
    }
    return null;
  }

  WalletLoaded copyWith({
    List<Wallet>? wallets,
    Map<String, WalletBalance>? balances,
    WalletSummary? summary,
    WalletFilter? filter,
  }) => WalletLoaded(
    wallets: wallets ?? this.wallets,
    balances: balances ?? this.balances,
    summary: summary ?? this.summary,
    filter: filter ?? this.filter,
  );
}

final class WalletError extends WalletState {
  const WalletError(this.message, {this.cause});

  final String message;

  /// Original typed error when one is available (for field-level surfacing).
  final Object? cause;
}
