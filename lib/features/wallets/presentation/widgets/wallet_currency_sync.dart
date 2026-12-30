import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';

import 'wallet_currency_selector.dart';

/// Keeps the app-wide default currency valid when wallets change.
///
/// If the selected currency is no longer held by any wallet (for example after
/// deleting its last wallet or changing a wallet's currency), the default
/// switches to another available wallet currency so the summary card and
/// currencies dialog never keep showing a removed currency.
class WalletCurrencySync extends StatefulWidget {
  const WalletCurrencySync({super.key, required this.child});

  final Widget child;

  @override
  State<WalletCurrencySync> createState() => _WalletCurrencySyncState();
}

class _WalletCurrencySyncState extends State<WalletCurrencySync> {
  WalletCubit? _walletCubit;
  CurrencyCubit? _currencyCubit;
  StreamSubscription<WalletState>? _subscription;
  bool _bound = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bound) return;
    try {
      _walletCubit = context.read<WalletCubit>();
      _currencyCubit = context.read<CurrencyCubit>();
    } catch (_) {
      // Some lightweight screens/tests provide only one of the cubits.
      return;
    }
    _bound = true;
    _subscription = _walletCubit!.stream.listen(_reconcile);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reconcile(_walletCubit!.state);
    });
  }

  void _reconcile(WalletState state) {
    if (!mounted || state is! WalletLoaded) return;
    final currencyCubit = _currencyCubit;
    final selected = currencyCubit?.state;
    if (currencyCubit == null || selected == null) return;
    final fallback = walletCurrencyFallback(
      selected: selected,
      summary: state.summary,
      wallets: state.wallets,
    );
    if (fallback != null) currencyCubit.setCurrency(fallback);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
