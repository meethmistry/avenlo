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

class _WalletTransactionsView extends StatelessWidget {
  const _WalletTransactionsView({required this.walletId});

  final String walletId;

  Future<void> _pickDateRange(
    BuildContext context,
    WalletDetailsLoaded state,
  ) async {
    final now = DateTime.now();
    final initialRange = state.fromDate != null && state.toDate != null
        ? DateTimeRange(
            start: DateTime.fromMillisecondsSinceEpoch(state.fromDate!),
            end: DateTime.fromMillisecondsSinceEpoch(state.toDate!),
          )
        : null;
    final range = await showAppDateRangePicker(
      context,
      firstDate: AppDateBounds.earliest,
      lastDate: AppDateBounds.rollingLatest(now: now),
      initialDateRange: initialRange,
    );
    if (range == null || !context.mounted) return;
    final from = AppDateBounds.startOfDayMillis(range.start);
    final to = AppDateBounds.endOfDayMillis(range.end);
    await context.read<WalletDetailsCubit>().setDateRange(
      fromDate: from,
      toDate: to,
    );
  }

  Future<void> _openActivity(
    BuildContext context,
    WalletActivity activity,
    Color accent,
  ) async {
    final detailsCubit = context.read<WalletDetailsCubit>();
    final walletCubit = context.read<WalletCubit>();
    await openActivityDetailsDialog(
      context,
      activity: activity,
      accent: accent,
    );
    if (!context.mounted) return;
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
          return RefreshIndicator(
            onRefresh: () => context.read<WalletDetailsCubit>().refresh(),
            child: ListView(
              clipBehavior: Clip.none,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppInsets.page(context),
              children: [
                WalletActivityFiltersBar(
                  filter: loaded.filter,
                  fromDate: loaded.fromDate,
                  toDate: loaded.toDate,
                  onFilterChanged: (filter) =>
                      context.read<WalletDetailsCubit>().setFilter(filter),
                  onPickDateRange: () => _pickDateRange(context, loaded),
                  onClearDateRange: () =>
                      context.read<WalletDetailsCubit>().clearDateRange(),
                ),
                AppGap.vM,
                WalletActivityList(
                  activities: loaded.visibleActivities,
                  onTap: (activity) => _openActivity(
                    context,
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
