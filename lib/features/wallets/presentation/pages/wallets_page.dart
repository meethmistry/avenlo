import 'package:avenlo/core/widgets/app_page_app_bar.dart';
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
import 'package:avenlo/core/widgets/app_field_action_button.dart';
import 'package:avenlo/core/widgets/app_overlay.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';
import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_query.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';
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
    if (filter.sort != WalletSortOrder.nameAsc) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageAppBar(
        title: FinanceStrings.myWallet,
        icon: Icons.account_balance_wallet_rounded,
        actions: [const _WalletCurrencyTrigger()],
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
        ),
        AppGap.vM,
        Row(
          children: [
            Expanded(
              child: AppButton.filled(
                key: const ValueKey('wallet-transfer-button'),
                label: AppStrings.transfer,
                icon: Icons.swap_horiz_rounded,
                onPressed: _openTransfer,
              ),
            ),
            AppGap.hS,
            Expanded(
              child: AppButton.filled(
                key: const ValueKey('wallet-add-button'),
                label: FinanceStrings.addWallet,
                icon: Icons.add_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: _openAddWallet,
              ),
            ),
          ],
        ),
        AppGap.vM,
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: AppTextField(
                controller: _searchController,
                hintText: FinanceStrings.searchWalletsHint,
                prefixIcon: Icons.search_rounded,
                border: AppTextField.borderless,
                focusedBorder: AppTextField.focusBorder(context),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : Icons.close_rounded,
                onSuffixTap: () {
                  _searchController.clear();
                  cubit.setSearchQuery('');
                  setState(() {});
                },
                onChanged: (value) {
                  cubit.setSearchQuery(value);
                  setState(() {});
                },
              ),
            ),
            AppGap.hS,
            AppFieldActionButton(
              key: const ValueKey('wallet-filter-button'),
              icon: Icons.tune_rounded,
              tooltip: WalletStrings.filters,
              badgeCount: _refinedFilterCount(filter),
              onPressed: _openFilters,
            ),
          ],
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

/// App bar trigger showing the default currency and its available balance.
///
/// Tapping opens the shared currency picker restricted to currencies held in
/// wallets, with each currency's available amount, and lets the user apply a
/// different default currency.
class _WalletCurrencyTrigger extends StatelessWidget {
  const _WalletCurrencyTrigger();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = context.watch<CurrencyCubit>().state;
    return BlocBuilder<WalletCubit, WalletState>(
      builder: (context, state) {
        final loaded = state is WalletLoaded ? state : null;
        final currency = selected ?? Currency.usd;
        final amount = loaded?.summary.currencyBalanceFor(currency.code) ?? 0;
        final formatted = formatMinorUnits(amount, currency);

        return Semantics(
          button: true,
          label: WalletStrings.walletCurrencySemantics(
            currency.name,
            formatted,
          ),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: AppDim.textScaleCompactMin,
            maxScaleFactor: AppDim.textScaleCompactMax,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const ValueKey('wallet-currencies-button'),
                onTap: loaded == null
                    ? null
                    : () {
                        final summary = loaded.summary;
                        final balances = <String, int>{
                          for (final code in summary.currenciesWithAmounts)
                            code: summary.currencyBalanceFor(code),
                        };
                        showCurrencyDialog(
                          context,
                          availableBalances: balances,
                        );
                      },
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
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                currency.symbol,
                                maxLines: 1,
                                style: AppTextStyle.captionStrong.copyWith(
                                  color: c.onPrimary,
                                ),
                              ),
                            ),
                          ),
                          AppGap.hS,
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: AppDim.compactLabelMaxWidth,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currency.code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyle.compactCaption.copyWith(
                                    color: c.onPrimaryContainer,
                                  ),
                                ),
                                AppGap.vXXS,
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    formatted,
                                    maxLines: 1,
                                    style: AppTextStyle.compactAmount.copyWith(
                                      color: c.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppGap.hXS,
                          Icon(
                            Icons.expand_more_rounded,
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
      },
    );
  }
}
