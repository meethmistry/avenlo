import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_page_app_bar.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';
import 'package:avenlo/features/wallets/data/models/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_filters.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_list.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';

/// Unified transaction and transfer history across all wallets.
///
/// Transactions and transfers are composed from the shared [TransactionCubit]
/// and [TransferCubit] so the tab stays in sync after any mutation.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key, this.isActive = true});

  /// Whether this page is the visible bottom-nav tab. Becoming active reloads
  /// the shared history so a stale kept-alive tab never shows old rows.
  final bool isActive;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  WalletActivityFilter _filter = WalletActivityFilter.all;
  int? _fromDate;
  int? _toDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void didUpdateWidget(covariant TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshAll();
      });
    }
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final walletCubit = context.read<WalletCubit>();
    final transactionCubit = context.read<TransactionCubit>();
    final transferCubit = context.read<TransferCubit>();
    if (walletCubit.state is! WalletLoaded || !walletCubit.includeInactive) {
      await walletCubit.load(includeInactive: true);
    }
    if (!mounted) return;
    await transactionCubit.load();
    if (!mounted) return;
    await transferCubit.load();
  }

  Future<void> _refreshAll() async {
    if (!mounted) return;
    await refreshFinancialState(context, skipUnloaded: false);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initialRange = _fromDate != null && _toDate != null
        ? DateTimeRange(
            start: DateTime.fromMillisecondsSinceEpoch(_fromDate!),
            end: DateTime.fromMillisecondsSinceEpoch(_toDate!),
          )
        : null;
    final range = await showAppDateRangePicker(
      context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: initialRange,
    );
    if (range == null || !mounted) return;
    setState(() {
      _fromDate = DateTime(
        range.start.year,
        range.start.month,
        range.start.day,
      ).millisecondsSinceEpoch;
      _toDate = DateTime(
        range.end.year,
        range.end.month,
        range.end.day,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;
    });
  }

  void _clearDateRange() {
    setState(() {
      _fromDate = null;
      _toDate = null;
    });
  }

  Future<void> _openActivity(WalletActivity activity) async {
    final route = activity.type.isTransfer
        ? AppRoutes.transferDetails(activity.id)
        : AppRoutes.transactionDetails(activity.id);
    await context.push<Object?>(route);
    if (!mounted) return;
    await _refreshAll();
  }

  List<WalletActivity> _buildActivities({
    required WalletState walletState,
    required TransactionState transactionState,
    required TransferState transferState,
  }) {
    final walletById = walletState is WalletLoaded
        ? {for (final wallet in walletState.wallets) wallet.id: wallet}
        : const <String, Wallet>{};
    final activities = <WalletActivity>[];

    if (transactionState is TransactionLoaded) {
      for (final tx in transactionState.transactions) {
        final wallet = walletById[tx.walletId];
        activities.add(
          WalletActivity(
            id: tx.id,
            type: tx.type == TransactionType.income
                ? WalletActivityType.income
                : WalletActivityType.expense,
            date: tx.transactionDate,
            amount: tx.amount,
            currencyCode: tx.currencyCode,
            title: tx.title,
            walletId: tx.walletId,
            walletName: wallet?.name,
            description: tx.description,
            note: tx.notes,
            createdAt: tx.createdAt,
          ),
        );
      }
    }

    if (transferState is TransferLoaded) {
      for (final transfer in transferState.transfers) {
        final from = walletById[transfer.fromWalletId];
        final to = walletById[transfer.toWalletId];
        final isCardPayment = to?.type.isLiability ?? false;
        final fromName = from?.name ?? transfer.fromWalletId;
        final toName = to?.name ?? transfer.toWalletId;
        activities.add(
          WalletActivity(
            id: transfer.id,
            type: WalletActivityType.transfer,
            date: transfer.transferDate,
            amount: transfer.amount,
            currencyCode: transfer.currencyCode,
            title: isCardPayment
                ? AppStrings.creditCardPaymentActivityTitle(fromName, toName)
                : AppStrings.transferActivityTitle(fromName, toName),
            note: transfer.note,
            fromWalletName: fromName,
            toWalletName: toName,
            isCreditCardPayment: isCardPayment,
            createdAt: transfer.createdAt,
          ),
        );
      }
    }

    final filtered = activities.where((activity) {
      if (!activity.matches(_filter)) return false;
      if (_fromDate != null && activity.date < _fromDate!) return false;
      if (_toDate != null && activity.date > _toDate!) return false;
      return true;
    }).toList();
    filtered.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppPageAppBar(
        title: AppStrings.transactions,
        icon: Icons.receipt_long_rounded,
      ),
      body: BlocBuilder<WalletCubit, WalletState>(
        builder: (context, walletState) =>
            BlocBuilder<TransactionCubit, TransactionState>(
              builder: (context, transactionState) =>
                  BlocBuilder<TransferCubit, TransferState>(
                    builder: (context, transferState) {
                      final transactionLoading =
                          transactionState is TransactionInitial ||
                          transactionState is TransactionLoading;
                      final transferLoading =
                          transferState is TransferInitial ||
                          transferState is TransferLoading;
                      if (transactionLoading || transferLoading) {
                        return const AppStateView(
                          type: AppStateViewType.loading,
                        );
                      }

                      final transactionError =
                          transactionState is TransactionError
                          ? transactionState.message
                          : null;
                      final transferError = transferState is TransferError
                          ? transferState.message
                          : null;
                      final error = transactionError ?? transferError;
                      if (error != null) {
                        return Center(
                          child: Padding(
                            padding: AppInsets.allL,
                            child: AppCard(
                              padding: AppInsets.allM,
                              child: AppStateView(
                                type: AppStateViewType.error,
                                icon: Icons.error_outline_rounded,
                                description: error,
                                compact: true,
                                actionSpacing: AppDim.m,
                                onRetry: () => _refreshAll(),
                              ),
                            ),
                          ),
                        );
                      }

                      final activities = _buildActivities(
                        walletState: walletState,
                        transactionState: transactionState,
                        transferState: transferState,
                      );

                      return RefreshIndicator(
                        onRefresh: _refreshAll,
                        child: ListView(
                          clipBehavior: Clip.none,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            AppDim.m,
                            AppDim.s,
                            AppDim.m,
                            AppDim.l +
                                AppDim.navBarHeight +
                                MediaQuery.viewPaddingOf(context).bottom,
                          ),
                          children: [
                            WalletActivityFiltersBar(
                              filter: _filter,
                              fromDate: _fromDate,
                              toDate: _toDate,
                              onFilterChanged: (filter) =>
                                  setState(() => _filter = filter),
                              onPickDateRange: _pickDateRange,
                              onClearDateRange: _clearDateRange,
                            ),
                            AppGap.vS,
                            if (activities.isEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppDim.xl,
                                ),
                                child: Center(
                                  child: AppStateView(
                                    type: AppStateViewType.empty,
                                    description: AppStrings.noTransactionsYet,
                                  ),
                                ),
                              )
                            else
                              WalletActivityList(
                                activities: activities,
                                onTap: _openActivity,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
            ),
      ),
    );
  }
}
