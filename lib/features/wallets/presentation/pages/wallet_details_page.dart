import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';

import '../../data/models/wallet_activity.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_summary.dart';
import '../../data/repositories/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_details_cubit.dart';
import '../cubit/wallet_details_state.dart';
import '../cubit/wallet_state.dart';
import '../widgets/credit_utilization.dart';
import '../widgets/wallet_actions_menu.dart';
import '../widgets/wallet_activity_filters.dart';
import '../widgets/wallet_activity_list.dart';
import '../widgets/wallet_dialogs.dart';
import '../widgets/wallet_visuals.dart';

/// Quick actions shown on the wallet details gradient card.
enum _WalletQuickAction { income, expense, transferIn, transferOut, payBill }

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
    _WalletQuickAction action,
  ) async {
    switch (action) {
      case _WalletQuickAction.income:
        await _openNewTransaction(context, wallet, TransactionType.income);
      case _WalletQuickAction.expense:
        await _openNewTransaction(context, wallet, TransactionType.expense);
      case _WalletQuickAction.transferIn:
        await _openNewTransfer(context, wallet, incoming: true);
      case _WalletQuickAction.transferOut:
        await _openNewTransfer(context, wallet, incoming: false);
      case _WalletQuickAction.payBill:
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
    await context.push<Object?>(route);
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
            title: const Text(AppStrings.walletDetails),
            actions: [
              if (wallet != null) ...[
                IconButton(
                  key: const ValueKey('wallet-edit-button'),
                  tooltip: AppStrings.editWallet,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editWallet(context, wallet),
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
            title: AppStrings.walletNotFound,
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
    final visibleActivities = loaded.visibleActivities;

    return RefreshIndicator(
      onRefresh: () => _refreshBoth(context),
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
          _WalletInfoCard(
            wallet: wallet,
            balance: balance,
            canPayBill: balance.balance > 0,
            onActivate: () => _toggleActive(context, wallet),
            onAction: (action) => _onQuickAction(context, wallet, action),
          ),
          AppGap.vM,
          Text(
            AppStrings.financialSummary,
            key: const ValueKey('financial-summary-heading'),
            style: AppTextStyle.sectionLabel.copyWith(
              color: c.textSecondary,
              letterSpacing: 0,
            ),
          ),
          AppGap.vS,
          _FinancialSummaryCard(wallet: wallet, summary: summary),
          AppGap.vL,
          Row(
            children: [
              Expanded(child: AppSectionLabel(AppStrings.transactionHistory)),
              AppButton.text(
                label: AppStrings.viewAllTransactions,
                size: AppButtonSize.small,
                onPressed: () async {
                  await context.push<Object?>(
                    AppRoutes.walletTransactions(walletId),
                  );
                  if (context.mounted) await _refreshBoth(context);
                },
              ),
            ],
          ),
          AppGap.vS,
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
          AppGap.vS,
          WalletActivityList(
            activities: visibleActivities,
            onTap: (activity) => _openActivity(context, activity),
          ),
        ],
      ),
    );
  }
}

class _WalletInfoCard extends StatefulWidget {
  const _WalletInfoCard({
    required this.wallet,
    required this.balance,
    required this.canPayBill,
    required this.onActivate,
    required this.onAction,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool canPayBill;
  final VoidCallback onActivate;
  final ValueChanged<_WalletQuickAction> onAction;

  @override
  State<_WalletInfoCard> createState() => _WalletInfoCardState();
}

class _WalletInfoCardState extends State<_WalletInfoCard> {
  bool _descriptionExpanded = false;

  @override
  void didUpdateWidget(covariant _WalletInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wallet.id != widget.wallet.id ||
        oldWidget.wallet.description != widget.wallet.description) {
      _descriptionExpanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wallet = widget.wallet;
    final balance = widget.balance;
    final isLiability = wallet.type.isLiability;
    final description = wallet.description?.trim() ?? '';
    final hasDescription = description.isNotEmpty;
    final gradient = walletGradientFor(
      wallet,
      isDark: c.isDark,
      inactive: !wallet.isActive,
    );

    return WalletCard(
      key: const ValueKey('wallet-details-card'),
      borderless: true,
      color: c.walletCard,
      boxShadow: c.walletCardShadow,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('wallet-details-header'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [gradient.start, gradient.end],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  top: -AppDim.walletHeaderCircleSize / 2,
                  right: -AppDim.walletHeaderCircleSize / 2,
                  child: IgnorePointer(
                    child: Container(
                      key: const ValueKey('wallet-header-decor-circle'),
                      width: AppDim.walletHeaderCircleSize,
                      height: AppDim.walletHeaderCircleSize,
                      decoration: BoxDecoration(
                        color: c.gradientActionForeground.withValues(
                          alpha: AppPalette.alphaWalletHeaderCircle,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: AppInsets.allM,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _WalletHeader(
                        wallet: wallet,
                        balance: balance,
                        isLiability: isLiability,
                      ),
                      SizedBox(height: AppDim.walletActionsTopGap),
                      _WalletQuickActions(
                        wallet: wallet,
                        walletColor: gradient.start,
                        canPayBill: widget.canPayBill,
                        onActivate: widget.onActivate,
                        onAction: widget.onAction,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppInsets.allM,
            child: isLiability
                ? _CreditDetails(
                    wallet: wallet,
                    balance: balance,
                    inactive: !wallet.isActive,
                  )
                : _CashDetails(wallet: wallet),
          ),
          if (hasDescription)
            Padding(
              padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),
              child: Container(
                key: const ValueKey('wallet-description-box'),
                width: double.infinity,
                padding: EdgeInsets.all(AppDim.walletDescriptionPadding),
                decoration: BoxDecoration(
                  color: c.walletDescriptionBackground,
                  borderRadius: BorderRadius.circular(AppDim.rM),
                ),
                child: _WalletDescription(
                  description: description,
                  expanded: _descriptionExpanded,
                  onToggle: () => setState(
                    () => _descriptionExpanded = !_descriptionExpanded,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WalletHeader extends StatelessWidget {
  const _WalletHeader({
    required this.wallet,
    required this.balance,
    required this.isLiability,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool isLiability;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    final muted = white.withValues(alpha: AppPalette.alphaOnGradientMuted);
    final amountLabel = isLiability
        ? AppStrings.outstanding
        : AppStrings.balanceLabel;
    final amount = formatWalletDetailAmount(wallet, balance.balance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final maxAmountWidth =
                constraints.maxWidth * AppDim.primaryAmountMaxWidthRatio;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge(
                  icon: walletIconFor(wallet),
                  color: white,
                  background: white.withValues(
                    alpha: AppPalette.alphaWalletHeaderTile,
                  ),
                  size: AppDim.extraLargeBadgeSize,
                  iconSize: AppDim.compactIconSize,
                  borderRadius: AppDim.rM,
                ),
                AppGap.hS,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wallet.name,
                        key: const ValueKey('wallet-header-name'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.s.copyWith(
                          color: white,
                          fontWeight: AppTextStyle.weightBold,
                          height: AppTextStyle.lineHeightSnug,
                        ),
                      ),
                      AppGap.vXXS,
                      Text(
                        AppStrings.walletMeta(
                          wallet.type.label,
                          wallet.currencyCode,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.xxs.copyWith(
                          color: muted,
                          height: AppTextStyle.lineHeightCompact,
                        ),
                      ),
                    ],
                  ),
                ),
                AppGap.hS,
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxAmountWidth),
                  child: Column(
                    key: const ValueKey('wallet-header-amount'),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        amountLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTextStyle.xxs.copyWith(
                          color: muted,
                          fontWeight: AppTextStyle.weightSemiBold,
                          height: AppTextStyle.lineHeightCompact,
                        ),
                      ),
                      AppGap.vXXS,
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          amount,
                          maxLines: 1,
                          style: AppTextStyle.numericAmount.copyWith(
                            color: white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        AppGap.vS,
        Wrap(
          spacing: AppDim.s,
          runSpacing: AppDim.xs,
          children: [
            _HeaderPill(
              icon: Icons.circle,
              iconSize: AppDim.xs15,
              label: wallet.isActive ? AppStrings.active : AppStrings.inactive,
            ),
            _HeaderPill(
              icon: wallet.includeInTotal
                  ? Icons.check_rounded
                  : Icons.block_rounded,
              iconSize: AppDim.miniIconSize,
              label: wallet.includeInTotal
                  ? AppStrings.includedInTotalPill
                  : AppStrings.excludedFromTotalPill,
            ),
          ],
        ),
      ],
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({
    required this.icon,
    required this.iconSize,
    required this.label,
  });

  final IconData icon;
  final double iconSize;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),
      decoration: BoxDecoration(
        color: white.withValues(alpha: AppPalette.alphaWalletHeaderPill),
        borderRadius: BorderRadius.circular(AppDim.rFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: white),
          AppGap.hXS,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.captionLabel.copyWith(
                color: white,
                height: AppTextStyle.lineHeightTight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletQuickActions extends StatelessWidget {
  const _WalletQuickActions({
    required this.wallet,
    required this.walletColor,
    required this.canPayBill,
    required this.onActivate,
    required this.onAction,
  });

  final Wallet wallet;
  final Color walletColor;
  final bool canPayBill;
  final VoidCallback onActivate;
  final ValueChanged<_WalletQuickAction> onAction;

  Key _actionKey(_WalletQuickAction action) => switch (action) {
    _WalletQuickAction.payBill => const ValueKey('pay-credit-card-button'),
    _ => ValueKey('wallet-quick-action-${action.name}'),
  };

  @override
  Widget build(BuildContext context) {
    if (!wallet.isActive) {
      return _ActivateWalletButton(onPressed: onActivate);
    }
    return wallet.isCreditCard
        ? _buildCreditCardActions(context)
        : _buildStandardActions(context);
  }

  Widget _buildStandardActions(BuildContext context) {
    final c = context.colors;
    final items = <({_WalletQuickAction action, String label, IconData icon})>[
      (
        action: _WalletQuickAction.income,
        label: AppStrings.income,
        icon: Icons.south_west_rounded,
      ),
      (
        action: _WalletQuickAction.expense,
        label: AppStrings.expense,
        icon: Icons.north_east_rounded,
      ),
      (
        action: _WalletQuickAction.transferIn,
        label: AppStrings.transferIn,
        icon: Icons.download_rounded,
      ),
      (
        action: _WalletQuickAction.transferOut,
        label: AppStrings.transferOut,
        icon: Icons.upload_rounded,
      ),
    ];

    return Row(
      key: const ValueKey('wallet-quick-actions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in items)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton.iconOnly(
                  key: _actionKey(item.action),
                  icon: item.icon,
                  tooltip: item.label,
                  height: AppDim.walletActionCircleSize,
                  iconSize: AppDim.compactIconSize,
                  radius: AppDim.rFull,
                  backgroundColor: c.gradientActionBackground,
                  foregroundColor: walletColor,
                  disabledBackgroundColor: c.gradientActionMutedBackground,
                  disabledForegroundColor: c.gradientActionDisabledForeground,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onPressed: () => onAction(item.action),
                ),
                AppGap.vXS15,
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyle.xxs.copyWith(
                    fontSize: AppTextStyle.fontSizeMicro,
                    color: c.gradientActionForeground,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCreditCardActions(BuildContext context) {
    final c = context.colors;
    return Row(
      key: const ValueKey('wallet-quick-actions'),
      children: [
        Expanded(
          child: AppButton.filled(
            key: _actionKey(_WalletQuickAction.expense),
            label: AppStrings.expense,
            icon: Icons.north_east_rounded,
            height: AppDim.walletActionButtonHeight,
            radius: AppDim.rM,
            backgroundColor: c.gradientActionMutedBackground,
            foregroundColor: c.gradientActionForeground,
            disabledBackgroundColor: c.gradientActionMutedBackground,
            disabledForegroundColor: c.gradientActionDisabledForeground,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: () => onAction(_WalletQuickAction.expense),
          ),
        ),
        AppGap.hS,
        Expanded(
          child: AppButton.filled(
            key: _actionKey(_WalletQuickAction.payBill),
            label: AppStrings.payBill,
            icon: Icons.payments_outlined,
            height: AppDim.walletActionButtonHeight,
            radius: AppDim.rM,
            backgroundColor: c.gradientActionBackground,
            foregroundColor: walletColor,
            disabledBackgroundColor: c.gradientActionMutedBackground,
            disabledForegroundColor: c.gradientActionDisabledForeground,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: canPayBill
                ? () => onAction(_WalletQuickAction.payBill)
                : null,
          ),
        ),
      ],
    );
  }
}

class _ActivateWalletButton extends StatelessWidget {
  const _ActivateWalletButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppButton.filled(
      key: const ValueKey('wallet-activate-button'),
      label: AppStrings.activateWallet,
      icon: Icons.power_settings_new_rounded,
      height: AppDim.walletActionButtonHeight,
      radius: AppDim.rM,
      backgroundColor: c.gradientActionBackground,
      foregroundColor: c.walletActivateForeground,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: onPressed,
    );
  }
}

class _CreditDetails extends StatelessWidget {
  const _CreditDetails({
    required this.wallet,
    required this.balance,
    required this.inactive,
  });

  final Wallet wallet;
  final WalletBalance balance;
  final bool inactive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final percent = balance.creditUtilizationPercent;
    final isOverLimit = balance.isCreditOverLimit;
    final statusColor = inactive
        ? c.walletInactiveIcon
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationColor(context, percent);
    final barColor = inactive
        ? c.walletInactiveBar
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationBarColor(context, percent);
    final barValue = isOverLimit
        ? 1.0
        : (percent / creditUtilizationLimit).clamp(0.0, 1.0).toDouble();
    final statusLabel = isOverLimit
        ? AppStrings.overLimit
        : AppStrings.creditUsed(formatCreditUtilizationPercent(percent));
    final available = formatWalletDetailAmount(wallet, balance.availableCredit);
    final opening = formatWalletDetailAmount(wallet, wallet.openingBalance);
    final limit = formatWalletDetailAmount(wallet, balance.creditLimit);

    final labelStyle = AppTextStyle.xxs.copyWith(
      color: c.textSecondary,
      fontWeight: AppTextStyle.weightMedium,
      height: AppTextStyle.lineHeightCompact,
    );
    final valueStyle = AppTextStyle.amountSmall.copyWith(color: c.textPrimary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(AppStrings.available, maxLines: 1, style: labelStyle),
                    AppGap.hXS,
                    Text(available, maxLines: 1, style: valueStyle),
                  ],
                ),
              ),
            ),
            AppGap.hS,
            Flexible(
              child: Text(
                statusLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTextStyle.xs.copyWith(
                  color: statusColor,
                  fontWeight: AppTextStyle.weightBold,
                ),
              ),
            ),
          ],
        ),
        AppGap.vS,
        SizedBox(
          height: AppDim.walletDetailBarHeight,
          child: LinearProgressIndicator(
            value: barValue,
            minHeight: AppDim.walletDetailBarHeight,
            borderRadius: BorderRadius.circular(AppDim.rFull),
            backgroundColor: inactive ? c.walletInactiveTile : c.progressTrack,
            color: barColor,
          ),
        ),
        AppGap.vM,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: _WalletInlineStat(
                key: const ValueKey('wallet-opening-balance-stat'),
                label: AppStrings.openingBalance,
                value: opening,
                labelStyle: labelStyle,
                valueStyle: valueStyle,
              ),
            ),
            AppGap.hS,
            Flexible(
              child: _WalletInlineStat(
                key: const ValueKey('wallet-limit-stat'),
                label: AppStrings.limit,
                value: limit,
                labelStyle: labelStyle,
                valueStyle: valueStyle,
                alignEnd: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WalletInlineStat extends StatelessWidget {
  const _WalletInlineStat({
    super.key,
    required this.label,
    required this.value,
    required this.labelStyle,
    required this.valueStyle,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(label, maxLines: 1, style: labelStyle),
          AppGap.hXS,
          Text(value, maxLines: 1, style: valueStyle),
        ],
      ),
    );
  }
}

class _CashDetails extends StatelessWidget {
  const _CashDetails({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final opening = formatWalletDetailAmount(wallet, wallet.openingBalance);
    return _WalletInlineStat(
      key: const ValueKey('wallet-opening-balance-stat'),
      label: AppStrings.openingBalance,
      value: opening,
      labelStyle: AppTextStyle.xxs.copyWith(
        color: c.textSecondary,
        fontWeight: AppTextStyle.weightMedium,
        height: AppTextStyle.lineHeightCompact,
      ),
      valueStyle: AppTextStyle.amountSmall.copyWith(color: c.textPrimary),
    );
  }
}

class _WalletDescription extends StatelessWidget {
  const _WalletDescription({
    required this.description,
    required this.expanded,
    required this.onToggle,
  });

  final String description;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppTextStyle.bodyCompact.copyWith(color: c.textSecondary);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: description, style: style),
          maxLines: 2,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final exceedsTwoLines = painter.didExceedMaxLines;
        painter.dispose();

        if (!exceedsTwoLines && !expanded) {
          return Text(description, style: style);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              description,
              maxLines: expanded ? null : 2,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: style,
            ),
            InkWell(
              key: const ValueKey('wallet-description-toggle'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(AppDim.rS),
              child: Text(
                expanded ? AppStrings.showLess : AppStrings.readMore,
                style: AppTextStyle.xs.copyWith(
                  color: c.primaryText,
                  fontWeight: AppTextStyle.weightSemiBold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FinancialSummaryCard extends StatelessWidget {
  const _FinancialSummaryCard({required this.wallet, required this.summary});

  final Wallet wallet;
  final WalletFinancialSummary summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final moneyIn = summary.totalIncome + summary.totalIncomingTransfers;
    final moneyOut = summary.totalExpenses + summary.totalOutgoingTransfers;
    final hasActivity = moneyIn > 0 || moneyOut > 0;
    final incomeColor = c.success;
    final expenseColor = c.error;
    final transfersInColor = c.info;
    final transfersOutColor = c.summaryTransferOut;

    return WalletCard(
      key: const ValueKey('financial-summary-card'),
      borderless: true,
      color: c.walletCard,
      boxShadow: c.walletCardShadow,
      padding: AppInsets.allM,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryTotal(
                  label: AppStrings.moneyIn,
                  amount: formatWalletDetailAmount(wallet, moneyIn),
                  color: incomeColor,
                  alignEnd: false,
                ),
              ),
              AppGap.hM,
              Expanded(
                child: _SummaryTotal(
                  label: AppStrings.moneyOut,
                  amount: formatWalletDetailAmount(wallet, moneyOut),
                  color: expenseColor,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          AppGap.vS,
          _MoneySplitBar(
            moneyIn: moneyIn,
            moneyOut: moneyOut,
            incomeColor: incomeColor,
            expenseColor: expenseColor,
            trackColor: c.progressTrack,
          ),
          if (!hasActivity) ...[
            AppGap.vS,
            Text(
              AppStrings.noActivityYet,
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyCompact.copyWith(color: c.textSecondary),
            ),
          ],
          AppGap.vM,
          if (!wallet.isCreditCard) ...[
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-income'),
                    icon: Icons.south_west_rounded,
                    label: AppStrings.incomeTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncome,
                    ),
                    color: incomeColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-expenses'),
                    icon: Icons.north_east_rounded,
                    label: AppStrings.expensesTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalExpenses,
                    ),
                    color: expenseColor,
                  ),
                ),
              ],
            ),
            AppGap.vS,
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-transfers-in'),
                    icon: Icons.download_rounded,
                    label: AppStrings.transfersIn,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncomingTransfers,
                    ),
                    color: transfersInColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-transfers-out'),
                    icon: Icons.upload_rounded,
                    label: AppStrings.transfersOut,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalOutgoingTransfers,
                    ),
                    color: transfersOutColor,
                  ),
                ),
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-expenses'),
                    icon: Icons.north_east_rounded,
                    label: AppStrings.expensesTile,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalExpenses,
                    ),
                    color: expenseColor,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: _SummaryTile(
                    key: const ValueKey('financial-tile-transfers-in'),
                    icon: Icons.download_rounded,
                    label: AppStrings.transfersIn,
                    amount: formatWalletDetailAmount(
                      wallet,
                      summary.totalIncomingTransfers,
                    ),
                    color: transfersInColor,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SummaryTotal extends StatelessWidget {
  const _SummaryTotal({
    required this.label,
    required this.amount,
    required this.color,
    required this.alignEnd,
  });

  final String label;
  final String amount;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.bodyCompact.copyWith(
      color: color,
      fontWeight: AppTextStyle.weightBold,
    );
    return Row(
      mainAxisAlignment: alignEnd
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        AppGap.hXS,
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(amount, maxLines: 1, style: style),
          ),
        ),
      ],
    );
  }
}

class _MoneySplitBar extends StatelessWidget {
  const _MoneySplitBar({
    required this.moneyIn,
    required this.moneyOut,
    required this.incomeColor,
    required this.expenseColor,
    required this.trackColor,
  });

  final int moneyIn;
  final int moneyOut;
  final Color incomeColor;
  final Color expenseColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final hasActivity = moneyIn > 0 || moneyOut > 0;
    return SizedBox(
      height: AppDim.progressBarHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: hasActivity
            ? Row(
                children: [
                  if (moneyIn > 0)
                    Expanded(
                      flex: moneyIn,
                      child: Container(
                        key: const ValueKey('financial-money-in-bar'),
                        color: incomeColor,
                      ),
                    ),
                  if (moneyIn > 0 && moneyOut > 0)
                    SizedBox(
                      key: const ValueKey('financial-bar-gap'),
                      width: AppDim.summaryBarGap,
                    ),
                  if (moneyOut > 0)
                    Expanded(
                      flex: moneyOut,
                      child: Container(
                        key: const ValueKey('financial-money-out-bar'),
                        color: expenseColor,
                      ),
                    ),
                ],
              )
            : Container(
                key: const ValueKey('financial-empty-bar'),
                color: trackColor,
              ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.all(AppDim.summaryTilePadding),
      decoration: BoxDecoration(
        color: c.financialTileBackground(color),
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Row(
        children: [
          AppIconBadge(
            icon: icon,
            color: color,
            background: color.withValues(
              alpha: AppPalette.alphaFinancialTileIcon,
            ),
            size: AppDim.summaryTileIconSize,
            iconSize: AppDim.smallIconSize,
            circle: true,
          ),
          AppGap.hS,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.xxs.copyWith(
                    fontSize: AppTextStyle.fontSizeMicro,
                    color: c.textSecondary,
                    fontWeight: AppTextStyle.weightMedium,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
                AppGap.vXXS,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: AppTextStyle.amountSmall.copyWith(
                      fontSize: AppTextStyle.fontSizeMeta,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
