import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';
import 'package:avenlo/features/transactions/presentation/cubit/transaction_state.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';

T? _readOrNull<T>(BuildContext context) {
  try {
    return context.read<T>();
  } catch (_) {
    return null;
  }
}

/// Refreshes every shared financial cubit so wallet balance widgets, the
/// overview, history lists and open detail screens all see the same persisted
/// rows. Cubits are captured before awaiting so the updates still complete if
/// the calling route is popped while they run.
Future<void> refreshFinancialState(
  BuildContext context, {
  bool wallets = true,
  bool transactions = true,
  bool transfers = true,
  bool skipUnloaded = true,
}) async {
  final walletCubit = _readOrNull<WalletCubit>(context);
  final transactionCubit = _readOrNull<TransactionCubit>(context);
  final transferCubit = _readOrNull<TransferCubit>(context);

  if (wallets && walletCubit != null && !walletCubit.isClosed) {
    await walletCubit.refresh();
  }
  if (transactions &&
      transactionCubit != null &&
      !transactionCubit.isClosed &&
      (!skipUnloaded || transactionCubit.state is! TransactionInitial)) {
    await transactionCubit.refresh();
  }
  if (transfers &&
      transferCubit != null &&
      !transferCubit.isClosed &&
      (!skipUnloaded || transferCubit.state is! TransferInitial)) {
    await transferCubit.refresh();
  }
}
