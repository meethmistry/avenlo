import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';

import 'package:avenlo/shared/finance/activity_details_launcher.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import '../../data/models/wallet_model.dart';
import '../../data/repositories/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_details_cubit.dart';
import '../cubit/wallet_details_state.dart';
import '../cubit/wallet_state.dart';
import '../widgets/wallet_actions_menu.dart';
import 'package:avenlo/shared/finance/wallet_activity_list.dart';
import '../widgets/wallet_dialogs.dart';
import '../widgets/wallet_info_card.dart';
import '../widgets/wallet_quick_actions.dart';
import '../widgets/financial_summary_card.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

class WalletDetailsPage extends StatelessWidget {
  const WalletDetailsPage({super.key, required this.walletId});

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
        child: _WalletDetailsView(walletId: walletId),
      ),
    );
  }
}

class _WalletDetailsView extends StatelessWidget {
  const _WalletDetailsView({required this.walletId});

  final String walletId;

  Future<void> _refreshBoth(BuildContext context) async {
    await context.read<WalletDetailsCubit>().refresh();
    if (!context.mounted) return;
    final walletCubit = context.read<WalletCubit>();
    if (walletCubit.state is WalletLoaded) {
      await walletCubit.refresh();
    }
  }

  Future<void> _openNewTransaction(
    BuildContext context,
    Wallet wallet,
    TransactionType type,
  ) async {
    await context.push<Object?>(
      '${AppRoutes.transactionNew}?type=${type.dbValue}'
      '&walletId=${wallet.id}&lockWallet=true&lockType=true',
    );
    if (!context.mounted) return;
    await _refreshBoth(context);
  }

  Future<void> _openNewTransfer(
    BuildContext context,
    Wallet wallet, {
    required bool incoming,
  }) async {
    final query = incoming
        ? 'toWalletId=${wallet.id}&lockToWallet=true'
        : 'fromWalletId=${wallet.id}&lockFromWallet=true';
    await context.push<Object?>('${AppRoutes.transferNew}?$query');
    if (!context.mounted) return;
    await _refreshBoth(context);
  }

  Future<void> _onQuickAction(
    BuildContext context,
    Wallet wallet,
    WalletQuickAction action,
  ) async {
    switch (action) {
      case WalletQuickAction.income:
        await _openNewTransaction(context, wallet, TransactionType.income);
      case WalletQuickAction.expense:
        await _openNewTransaction(context, wallet, TransactionType.expense);
      case WalletQuickAction.transferIn:
        await _openNewTransfer(context, wallet, incoming: true);
      case WalletQuickAction.transferOut:
        await _openNewTransfer(context, wallet, incoming: false);
      case WalletQuickAction.payBill:
        await _openNewTransfer(context, wallet, incoming: true);
    }
  }

  Future<void> _editWallet(BuildContext context, Wallet wallet) async {
    await context.push<String>(AppRoutes.walletEdit(wallet.id), extra: wallet);
    if (!context.mounted) return;
    await _refreshBoth(context);
  }

  Future<void> _toggleActive(BuildContext context, Wallet wallet) async {
    final success = await confirmAndSetWalletActive(
      context,
      wallet,
      isActive: !wallet.isActive,
    );
    if (success && context.mounted) {
      await context.read<WalletDetailsCubit>().refresh();
    }
  }

  Future<void> _toggleIncluded(BuildContext context, Wallet wallet) async {
    final success = await setWalletIncludedInTotal(
      context,
      wallet,
      includeInTotal: !wallet.includeInTotal,
    );
    if (success && context.mounted) {
      await context.read<WalletDetailsCubit>().refresh();
    }
  }

  Future<void> _deleteWallet(BuildContext context, Wallet wallet) async {
    final outcome = await confirmAndDeleteWallet(context, wallet);
    if (!context.mounted) return;
    if (outcome == WalletDeleteOutcome.deleted) {
      context.pop(true);
    } else if (outcome == WalletDeleteOutcome.deactivated) {
      await context.read<WalletDetailsCubit>().refresh();
    }
  }

  Future<void> _onWalletAction(
    BuildContext context,
    Wallet wallet,
    WalletTileAction action,
  ) async {
    switch (action) {
      case WalletTileAction.edit:
        await _editWallet(context, wallet);
      case WalletTileAction.toggleIncluded:
        await _toggleIncluded(context, wallet);
      case WalletTileAction.toggleActive:
        await _toggleActive(context, wallet);
      case WalletTileAction.delete:
        await _deleteWallet(context, wallet);
    }
  }

  Future<void> _openActivity(
    BuildContext context,
    WalletActivity activity,
    Color accent,
  ) async {
    await openActivityDetailsDialog(
      context,
      activity: activity,
      accent: accent,
    );
    if (!context.mounted) return;
    await _refreshBoth(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletDetailsCubit, WalletDetailsState>(
      builder: (context, state) {
        final wallet = state is WalletDetailsLoaded ? state.wallet : null;
        return Scaffold(
          appBar: AppBar(
            title: const Text(WalletStrings.walletDetails),
            actions: [
              if (wallet != null) ...[
                AppTooltip(
                  message: WalletStrings.editWallet,
                  child: IconButton(
                    key: const ValueKey('wallet-edit-button'),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editWallet(context, wallet),
                  ),
                ),
                WalletActionsMenu(
                  key: const ValueKey('wallet-actions-menu'),
                  wallet: wallet,
                  actions: WalletActionsMenu.detailsActions,
                  onSelected: (action) =>
                      _onWalletAction(context, wallet, action),
                ),
              ],
            ],
          ),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, WalletDetailsState state) {
    final c = context.colors;
    if (state is WalletDetailsInitial || state is WalletDetailsLoading) {
      return const AppStateView(type: AppStateViewType.loading);
    }
    if (state is WalletDetailsNotFound) {
      return Center(
        child: Padding(
          padding: AppInsets.allL,
          child: AppStateView(
            type: AppStateViewType.notFound,
            icon: Icons.search_off_rounded,
            iconSize: AppDim.extraLargeIconSize,
            title: WalletStrings.walletNotFound,
            actions: [
              AppButton.outlined(
                label: AppStrings.back,
                fullWidth: false,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
      );
    }
    if (state is WalletDetailsError) {
      return Center(
        child: Padding(
          padding: AppInsets.allL,
          child: AppStateView(
            type: AppStateViewType.error,
            icon: Icons.error_outline_rounded,
            description: state.message,
            onRetry: () => context.read<WalletDetailsCubit>().refresh(),
          ),
        ),
      );
    }

    final loaded = state as WalletDetailsLoaded;
    final wallet = loaded.wallet;
    final balance = loaded.balance;
    final summary = loaded.financialSummary;
    final recentActivities =
        (List<WalletActivity>.from(loaded.activities)..sort((a, b) {
              final byDate = b.date.compareTo(a.date);
              return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
            }))
            .take(3)
            .toList(growable: false);

    final String? transferHint;
    if (!loaded.hasOtherActiveWallet) {
      transferHint = WalletStrings.onlyOneWalletTransferHint;
    } else if (!loaded.hasSameCurrencyActiveWallet) {
      transferHint = WalletStrings.uniqueCurrencyTransferHint(
        wallet.currencyCode,
      );
    } else if (!loaded.hasTransferSource && !loaded.hasTransferDestination) {
      transferHint = WalletStrings.noEligibleTransferHint(wallet.currencyCode);
    } else if (!loaded.hasTransferSource) {
      transferHint = WalletStrings.noTransferSourceHint(wallet.currencyCode);
    } else {
      transferHint = null;
    }

    return RefreshIndicator(
      onRefresh: () => _refreshBoth(context),
      child: ListView(
        clipBehavior: Clip.none,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppInsets.page(context),
        children: [
          WalletInfoCard(
            wallet: wallet,
            balance: balance,
            canPayBill: balance.balance > 0,
            canTransferIn: loaded.hasTransferSource,
            canTransferOut: loaded.hasTransferDestination,
            transferHint: transferHint,
            onActivate: () => _toggleActive(context, wallet),
            onAction: (action) => _onQuickAction(context, wallet, action),
          ),
          AppGap.vM,
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: AppDim.l),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                WalletStrings.financialSummary,
                key: const ValueKey('financial-summary-heading'),
                style: AppTextStyle.sectionLabel.copyWith(
                  color: c.textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
          AppGap.vS,
          FinancialSummaryCard(wallet: wallet, summary: summary),
          AppGap.vM,
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: AppDim.l),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    WalletStrings.transactionHistory,
                    key: const ValueKey('transactions-heading'),
                    style: AppTextStyle.sectionLabel.copyWith(
                      color: c.textSecondary,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('wallet-view-all-transactions'),
                  onPressed: () async {
                    await context.push<Object?>(
                      AppRoutes.walletTransactions(walletId),
                    );
                    if (context.mounted) await _refreshBoth(context);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: c.primaryText,
                    textStyle: AppTextStyle.bodyStrong,
                    minimumSize: Size.zero,
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.standard,
                  ),
                  child: const Text(WalletStrings.viewAll),
                ),
              ],
            ),
          ),
          AppGap.vS,
          WalletActivityList(
            activities: recentActivities,
            showDateHeaders: false,
            onTap: (activity) => _openActivity(
              context,
              activity,
              walletColorFor(wallet, isDark: c.isDark),
            ),
          ),
        ],
      ),
    );
  }
}
