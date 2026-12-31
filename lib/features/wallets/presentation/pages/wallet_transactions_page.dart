import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';

import 'package:avenlo/shared/finance/activity_details_launcher.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import '../../data/repositories/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_details_cubit.dart';
import '../cubit/wallet_details_state.dart';
import '../cubit/wallet_state.dart';
import 'package:avenlo/shared/finance/wallet_activity_filters.dart';
import 'package:avenlo/shared/finance/wallet_activity_list.dart';
import 'package:avenlo/shared/finance/wallet_activity_period.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

class WalletTransactionsPage extends StatelessWidget {
  const WalletTransactionsPage({super.key, required this.walletId});

  final String walletId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          WalletDetailsCubit(context.read<WalletRepository>())..load(walletId),
      child: BlocListener<WalletCubit, WalletState>(
        listenWhen: (previous, current) =>
            current is WalletLoaded && previous != current,
        listener: (context, _) {
          context.read<WalletDetailsCubit>().refresh();
        },
        child: _WalletTransactionsView(walletId: walletId),
      ),
    );
  }
}

class _WalletTransactionsView extends StatefulWidget {
  const _WalletTransactionsView({required this.walletId});

  final String walletId;

  @override
  State<_WalletTransactionsView> createState() =>
      _WalletTransactionsViewState();
}

class _WalletTransactionsViewState extends State<_WalletTransactionsView> {
  ({int fromDate, int toDate})? _selectedPeriod =
      WalletActivityPeriod.currentMonthBounds();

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

  Future<void> _openActivity(WalletActivity activity, Color accent) async {
    final detailsCubit = context.read<WalletDetailsCubit>();
    final walletCubit = context.read<WalletCubit>();
    await openActivityDetailsDialog(
      context,
      activity: activity,
      accent: accent,
    );
    if (!mounted) return;
    await detailsCubit.refresh();
    if (walletCubit.state is WalletLoaded) {
      await walletCubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<WalletDetailsCubit, WalletDetailsState>(
          builder: (context, state) => Text(
            state is WalletDetailsLoaded
                ? WalletStrings.walletTransactionsTitle(state.wallet.name)
                : AppStrings.transactions,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      body: BlocBuilder<WalletDetailsCubit, WalletDetailsState>(
        builder: (context, state) {
          if (state is WalletDetailsInitial || state is WalletDetailsLoading) {
            return const AppStateView(type: AppStateViewType.loading);
          }
          if (state is WalletDetailsNotFound) {
            return Center(
              child: AppStateView(
                type: AppStateViewType.notFound,
                description: WalletStrings.walletNotFound,
              ),
            );
          }
          if (state is WalletDetailsError) {
            return Center(
              child: Padding(
                padding: AppInsets.allL,
                child: AppStateView(
                  type: AppStateViewType.error,
                  description: state.message,
                  descriptionStyle: context.text.bodyMedium?.copyWith(
                    color: c.error,
                  ),
                ),
              ),
            );
          }
          final loaded = state as WalletDetailsLoaded;
          final period = _selectedPeriod;
          final activities = period == null
              ? loaded.visibleActivities
              : loaded.visibleActivities
                    .where(
                      (activity) =>
                          activity.date >= period.fromDate &&
                          activity.date <= period.toDate,
                    )
                    .toList();
          return RefreshIndicator(
            onRefresh: () => context.read<WalletDetailsCubit>().refresh(),
            child: ListView(
              clipBehavior: Clip.none,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppInsets.page(context),
              children: [
                WalletActivityFiltersBar(
                  filter: loaded.filter,
                  fromDate: period?.fromDate,
                  toDate: period?.toDate,
                  onFilterChanged: (filter) =>
                      context.read<WalletDetailsCubit>().setFilter(filter),
                  onPreviousMonth: () => _shiftMonth(period, -1),
                  onNextMonth: () => _shiftMonth(period, 1),
                  onPickDateRange: () => _pickDateRange(period),
                ),
                AppGap.vM,
                WalletActivityList(
                  activities: activities,
                  onTap: (activity) => _openActivity(
                    activity,
                    walletColorFor(loaded.wallet, isDark: c.isDark),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
