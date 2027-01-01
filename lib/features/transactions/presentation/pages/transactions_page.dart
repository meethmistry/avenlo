import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_page_app_bar.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';
import 'package:avenlo/shared/finance/activity_details_launcher.dart';
import 'package:avenlo/shared/finance/wallet_activity_filters.dart';
import 'package:avenlo/shared/finance/wallet_activity_list.dart';
import 'package:avenlo/shared/finance/wallet_activity_period.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import 'package:avenlo/features/transactions/presentation/constants/transaction_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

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
  WalletActivityFilterSelection _selection =
      const WalletActivityFilterSelection.all();
  ({int fromDate, int toDate})? _selectedPeriod =
      WalletActivityPeriod.currentMonthBounds();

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
    final categoryCubit = context.read<CategoryCubit>();
    final transactionCubit = context.read<TransactionCubit>();
    final transferCubit = context.read<TransferCubit>();
    if (walletCubit.state is! WalletLoaded || !walletCubit.includeInactive) {
      await walletCubit.load(includeInactive: true);
    }
    if (!mounted) return;
    await categoryCubit.load(includeInactive: true);
    if (!mounted) return;
    await transactionCubit.load();
    if (!mounted) return;
    await transferCubit.load();
  }

  Future<void> _refreshAll() async {
    if (!mounted) return;
    await refreshFinancialState(context, skipUnloaded: false);
    if (!mounted) return;
    await context.read<CategoryCubit>().refresh();
  }

  Future<void> _openCategories() async {
    await context.push(AppRoutes.categories);
    if (!mounted) return;
    await context.read<CategoryCubit>().refresh();
  }

  Future<void> _pickDateRange(({int fromDate, int toDate})? current) async {
    final now = DateTime.now();
    final initialRange = current == null
        ? null
        : DateTimeRange(
            start: DateTime.fromMillisecondsSinceEpoch(current.fromDate),
            end: DateTime.fromMillisecondsSinceEpoch(current.toDate),
          );
    final selection = await showAppDateRangePicker(
      context,
      firstDate: AppDateBounds.earliest,
      lastDate: AppDateBounds.rollingLatest(now: now),
      initialDateRange: initialRange,
      now: now,
    );
    if (selection == null || !mounted) return;
    setState(() {
      final range = selection.range;
      _selectedPeriod = range == null
          ? null
          : (
              fromDate: AppDateBounds.startOfDayMillis(range.start),
              toDate: AppDateBounds.endOfDayMillis(range.end),
            );
    });
  }

  void _shiftMonth(({int fromDate, int toDate})? current, int delta) {
    final anchor = current == null
        ? DateTime.now()
        : WalletActivityPeriod.anchorFor(
            fromDate: current.fromDate,
            toDate: current.toDate,
          );
    final month = WalletActivityPeriod.monthBounds(
      WalletActivityPeriod.shiftMonth(anchor, delta),
    );
    setState(() => _selectedPeriod = month);
  }

  Future<void> _openActivity(WalletActivity activity) async {
    final c = context.colors;
    final accent = switch (activity.type) {
      WalletActivityType.income => c.success,
      WalletActivityType.expense => c.error,
      WalletActivityType.transferIn ||
      WalletActivityType.transferOut ||
      WalletActivityType.transfer => c.info,
    };
    await openActivityDetailsDialog(
      context,
      activity: activity,
      accent: accent,
    );
    if (!mounted) return;
    await _refreshAll();
  }

  ({
    List<WalletActivity> activities,
    List<WalletActivity> periodActivities,
    ({int fromDate, int toDate})? period,
    Map<WalletActivityFilter, int> counts,
    bool hasAnyActivities,
  })
  _buildActivities({
    required WalletState walletState,
    required CategoryState categoryState,
    required TransactionState transactionState,
    required TransferState transferState,
  }) {
    final walletById = walletState is WalletLoaded
        ? {for (final wallet in walletState.wallets) wallet.id: wallet}
        : const <String, Wallet>{};
    final categoryById = categoryState is CategoryLoaded
        ? {
            for (final category in categoryState.categories)
              category.id: category,
          }
        : const <String, Category>{};
    final activities = <WalletActivity>[];

    if (transactionState is TransactionLoaded) {
      for (final tx in transactionState.transactions) {
        final wallet = walletById[tx.walletId];
        final category = categoryById[tx.categoryId];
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
            categoryId: tx.categoryId,
            categoryParentId: category?.parentId,
            categoryName: category?.name,
            categoryIcon: category?.icon,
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
                ? TransactionStrings.creditCardPaymentActivityTitle(
                    fromName,
                    toName,
                  )
                : TransactionStrings.transferActivityTitle(fromName, toName),
            note: transfer.note,
            fromWalletName: fromName,
            toWalletName: toName,
            isCreditCardPayment: isCardPayment,
            createdAt: transfer.createdAt,
          ),
        );
      }
    }

    final period = _selectedPeriod;
    final periodActivities = activities.where((activity) {
      if (period == null) return true;
      if (activity.date < period.fromDate || activity.date > period.toDate) {
        return false;
      }
      return true;
    }).toList();
    final counts = <WalletActivityFilter, int>{
      for (final option in WalletActivityFilter.values)
        option: periodActivities
            .where((activity) => activity.matches(option))
            .length,
    };
    final filtered = periodActivities.where(_selection.matches).toList();
    filtered.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });
    return (
      activities: filtered,
      periodActivities: periodActivities,
      period: period,
      counts: counts,
      hasAnyActivities: activities.isNotEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageAppBar(
        title: AppStrings.transactions,
        icon: Icons.receipt_long_rounded,
        actions: [_CategoriesTrigger(onTap: _openCategories)],
      ),
      body: BlocBuilder<WalletCubit, WalletState>(
        builder: (context, walletState) =>
            BlocBuilder<CategoryCubit, CategoryState>(
              builder: (context, categoryState) =>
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

                            final result = _buildActivities(
                              walletState: walletState,
                              categoryState: categoryState,
                              transactionState: transactionState,
                              transferState: transferState,
                            );
                            final activities = result.activities;
                            final period = result.period;
                            final categories = categoryState is CategoryLoaded
                                ? categoryState.categories
                                : const <Category>[];

                            return RefreshIndicator(
                              onRefresh: _refreshAll,
                              child: ListView(
                                clipBehavior: Clip.none,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: AppInsets.page(
                                  context,
                                  bottom: AppInsets.bottomNavSafe(context),
                                ),
                                children: [
                                  WalletActivityFiltersBar(
                                    selection: _selection,
                                    fromDate: period?.fromDate,
                                    toDate: period?.toDate,
                                    filterCounts: result.counts,
                                    activities: result.periodActivities,
                                    categories: categories,
                                    onSelectionChanged: (selection) =>
                                        setState(() => _selection = selection),
                                    onPreviousMonth: () =>
                                        _shiftMonth(period, -1),
                                    onNextMonth: () => _shiftMonth(period, 1),
                                    onPickDateRange: () =>
                                        _pickDateRange(period),
                                  ),
                                  AppGap.vS,
                                  if (activities.isEmpty)
                                    Padding(
                                      padding: AppInsets.vXL,
                                      child: Center(
                                        child: AppStateView(
                                          type: AppStateViewType.empty,
                                          description:
                                              _selection.hasActiveFilters ||
                                                  result.hasAnyActivities
                                              ? FinanceStrings
                                                    .noMatchingTransactions
                                              : FinanceStrings
                                                    .noTransactionsYet,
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
      ),
    );
  }
}

/// Soft app-bar button that opens the Categories management page. Mirrors the
/// wallets tab currency selector pill.
class _CategoriesTrigger extends StatelessWidget {
  const _CategoriesTrigger({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: CategoryStrings.categories,
      child: MediaQuery.withClampedTextScaling(
        minScaleFactor: AppDim.textScaleCompactMin,
        maxScaleFactor: AppDim.textScaleCompactMax,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('transactions-categories-button'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppDim.rM),
            child: Ink(
              decoration: BoxDecoration(
                color: c.primaryContainer,
                borderRadius: BorderRadius.circular(AppDim.rM),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: AppDim.mediumButtonHeight,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDim.s,
                    vertical: AppDim.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: AppDim.mediumIconSize,
                        height: AppDim.mediumIconSize,
                        padding: AppInsets.allXS,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.primary,
                          borderRadius: BorderRadius.circular(AppDim.rM),
                        ),
                        child: Icon(
                          Icons.category_rounded,
                          size: AppDim.smallIconSize,
                          color: c.onPrimary,
                        ),
                      ),
                      AppGap.hS,
                      Text(
                        CategoryStrings.categories,
                        maxLines: 1,
                        style: AppTextStyle.compactCaption.copyWith(
                          color: c.onPrimaryContainer,
                        ),
                      ),
                      AppGap.hXS,
                      Icon(
                        Icons.chevron_right_rounded,
                        size: AppDim.smallIconSize,
                        color: c.iconBrand,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
