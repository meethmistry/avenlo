import 'package:avenlo/core/widgets/app_page_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_overlay.dart';
import 'package:avenlo/core/widgets/app_search_filter_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_query.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';
import '../widgets/wallet_currencies_dialog.dart';
import '../widgets/wallet_currency_sync.dart';
import '../widgets/wallet_dialogs.dart';
import '../widgets/wallet_filters_sheet.dart';
import '../widgets/wallet_list_tile.dart';
import '../widgets/wallet_summary_card.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class WalletListPage extends StatefulWidget {
  const WalletListPage({super.key, this.isTab = false, this.isActive = true});

  /// When true, reserves room for the floating bottom navigation bar.
  final bool isTab;

  /// Whether this page is the visible bottom-nav tab. Refreshes wallets when
  /// the tab becomes active again.
  final bool isActive;

  @override
  State<WalletListPage> createState() => _WalletListPageState();
}

class _WalletListPageState extends State<WalletListPage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<WalletCubit>();
      _searchController.text = cubit.filter.query;
      cubit.load(includeInactive: true);
    });
  }

  @override
  void didUpdateWidget(covariant WalletListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshWallets();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshWallets() async {
    if (!mounted) return;
    final cubit = context.read<WalletCubit>();
    if (cubit.state is WalletLoaded) {
      await cubit.refresh();
    } else {
      await cubit.load(includeInactive: true);
    }
  }

  Future<void> _openAddWallet() async {
    await context.push<String>(AppRoutes.walletNew);
    await _refreshWallets();
  }

  Future<void> _openTransfer() async {
    await context.push<Object?>(AppRoutes.transferNew);
    await _refreshWallets();
  }

  Future<void> _openDetails(Wallet wallet) async {
    await context.push<Object?>(AppRoutes.walletDetails(wallet.id));
    await _refreshWallets();
  }

  double _bottomContentPadding(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    if (!widget.isTab) return bottomInset + AppDim.m;
    // The bottom nav sits inside SafeArea with at least AppDim.s of inset.
    final navBottomInset = bottomInset < AppDim.s ? AppDim.s : bottomInset;
    return navBottomInset + AppDim.navBarHeight + AppDim.m;
  }

  Future<void> _onAction(Wallet wallet, WalletTileAction action) async {
    switch (action) {
      case WalletTileAction.edit:
        await context.push<String>(
          AppRoutes.walletEdit(wallet.id),
          extra: wallet,
        );
      case WalletTileAction.toggleIncluded:
        await setWalletIncludedInTotal(
          context,
          wallet,
          includeInTotal: !wallet.includeInTotal,
        );
      case WalletTileAction.toggleActive:
        await confirmAndSetWalletActive(
          context,
          wallet,
          isActive: !wallet.isActive,
        );
      case WalletTileAction.delete:
        await confirmAndDeleteWallet(context, wallet);
    }
    await _refreshWallets();
  }

  void _clearFilters() {
    _searchController.clear();
    context.read<WalletCubit>().clearFilters();
  }

  Future<void> _openFilters() async {
    final cubit = context.read<WalletCubit>();
    final result = await showAppOverlay<WalletFilter>(
      context,
      builder: (_, close) => WalletFiltersSheet(
        initial: cubit.filter,
        onClose: () => close(),
        onApply: (filter) => close(filter),
        onReset: cubit.applyFilter,
      ),
    );
    if (!mounted || result == null) return;
    cubit.applyFilter(result);
  }

  int _refinedFilterCount(WalletFilter filter) {
    var count = 0;
    if (filter.type != null) count++;
    if (filter.status != WalletStatusFilter.all) count++;
    if (filter.inclusion != WalletInclusionFilter.all) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return WalletCurrencySync(
      child: Scaffold(
        appBar: AppPageAppBar(
          title: FinanceStrings.myWallet,
          icon: Icons.account_balance_wallet_rounded,
        ),
        body: BlocBuilder<WalletCubit, WalletState>(
          builder: (context, state) {
            if (state is WalletInitial || state is WalletLoading) {
              return const AppStateView(type: AppStateViewType.loading);
            }
            if (state is WalletError) {
              return Center(
                child: Padding(
                  padding: AppInsets.allL,
                  child: AppStateView(
                    type: AppStateViewType.error,
                    icon: Icons.error_outline_rounded,
                    description: state.message,
                    onRetry: () =>
                        context.read<WalletCubit>().load(includeInactive: true),
                  ),
                ),
              );
            }
            final loaded = state as WalletLoaded;
            return RefreshIndicator(
              onRefresh: () => context.read<WalletCubit>().refresh(),
              child: _buildLoaded(context, loaded),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, WalletLoaded state) {
    final c = context.colors;
    final cubit = context.read<WalletCubit>();
    final filter = state.filter;
    final visible = state.visibleWallets;
    final selectedCurrency = context.watch<CurrencyCubit>().state;

    return ListView(
      clipBehavior: Clip.none,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppDim.m,
        AppDim.m,
        AppDim.m,
        _bottomContentPadding(context),
      ),
      children: [
        WalletSummaryCard(
          summary: state.summary,
          selectedCurrency: selectedCurrency,
          wallets: state.wallets,
          balances: state.balances,
          onCurrencyTap: () => showWalletCurrenciesDialog(
            context,
            summary: state.summary,
            wallets: state.wallets,
            balances: state.balances,
          ),
          onTransfer: _openTransfer,
        ),
        AppGap.vM,
        AppSearchFilterBar(
          controller: _searchController,
          hintText: FinanceStrings.searchWalletsHint,
          onChanged: (value) {
            cubit.setSearchQuery(value);
            setState(() {});
          },
          filterButtonKey: const ValueKey('wallet-filter-button'),
          filterTooltip: WalletStrings.filters,
          filterBadgeCount: _refinedFilterCount(filter),
          onFilterPressed: _openFilters,
          action: AppButton.filled(
            key: const ValueKey('wallet-add-button'),
            label: FinanceStrings.wallet,
            icon: Icons.add_rounded,
            fullWidth: false,
            size: AppButtonSize.small,
            height: AppDim.inputHeight,
            onPressed: _openAddWallet,
          ),
        ),
        AppGap.vM,
        if (state.wallets.isEmpty)
          WalletCard(
            borderless: true,
            color: c.walletCard,
            boxShadow: c.walletCardShadow,
            padding: AppInsets.allM,
            child: AppStateView(
              type: AppStateViewType.empty,
              icon: Icons.account_balance_wallet_outlined,
              iconSize: AppDim.extraLargeIconSize,
              title: FinanceStrings.noWalletsTitle,
              titleStyle: context.text.titleMedium?.copyWith(
                fontWeight: AppTextStyle.weightBold,
              ),
              description: FinanceStrings.noWalletsMessage,
              actions: [
                AppButton.filled(
                  label: WalletStrings.addFirstWallet,
                  icon: Icons.add_rounded,
                  onPressed: _openAddWallet,
                ),
              ],
            ),
          )
        else if (visible.isEmpty)
          Padding(
            padding: AppInsets.vXL,
            child: AppStateView(
              type: AppStateViewType.empty,
              compact: true,
              icon: Icons.search_off_rounded,
              iconSize: AppDim.extraLargeIconSize,
              description: WalletStrings.noMatchingWallets,
              actions: [
                AppButton.outlined(
                  label: WalletStrings.clearFilters,
                  fullWidth: false,
                  onPressed: _clearFilters,
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) SizedBox(height: AppDim.cardGap),
            WalletListTile(
              wallet: visible[i],
              balance: state.balanceFor(visible[i].id),
              onTap: () => _openDetails(visible[i]),
              onAction: (action) => _onAction(visible[i], action),
            ),
          ],
      ],
    );
  }
}
