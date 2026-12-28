import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';

import '../../data/models/wallet_activity.dart';
import '../../data/repositories/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_details_cubit.dart';
import '../cubit/wallet_details_state.dart';
import '../cubit/wallet_state.dart';
import '../widgets/wallet_activity_filters.dart';
import '../widgets/wallet_activity_list.dart';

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
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: initialRange,
    );
    if (range == null || !context.mounted) return;
    final from = DateTime(
      range.start.year,
      range.start.month,
      range.start.day,
    ).millisecondsSinceEpoch;
    final to = DateTime(
      range.end.year,
      range.end.month,
      range.end.day,
      23,
      59,
      59,
      999,
    ).millisecondsSinceEpoch;
    await context.read<WalletDetailsCubit>().setDateRange(
      fromDate: from,
      toDate: to,
    );
  }

  Future<void> _openActivity(
    BuildContext context,
    WalletActivity activity,
  ) async {
    final route = activity.type.isTransfer
        ? AppRoutes.transferDetails(activity.id)
        : AppRoutes.transactionDetails(activity.id);
    final detailsCubit = context.read<WalletDetailsCubit>();
    final walletCubit = context.read<WalletCubit>();
    await context.push<Object?>(route);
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
                ? AppStrings.walletTransactionsTitle(state.wallet.name)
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
                description: AppStrings.walletNotFound,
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
              padding: EdgeInsets.fromLTRB(
                AppDim.m,
                AppDim.s,
                AppDim.m,
                AppDim.l + MediaQuery.viewPaddingOf(context).bottom,
              ),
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
                  onTap: (activity) => _openActivity(context, activity),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
