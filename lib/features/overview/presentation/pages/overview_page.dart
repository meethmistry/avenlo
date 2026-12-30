import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_currencies_dialog.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_currency_sync.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Overview (Home) tab. Makes sure a currency is selected before the rest of
/// the app can be used, and shows the wallet summary.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key, this.onOpenWalletTab});

  /// Switches the shell to the Wallet tab when the summary card is tapped.
  final VoidCallback? onOpenWalletTab;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  bool _currencyDialogOpen = false;
  WalletCubit? _walletCubit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureCurrencySelected();
      _attachWalletCubit();
    });
  }

  void _attachWalletCubit() {
    if (!mounted) return;
    WalletCubit? cubit;
    try {
      cubit = context.read<WalletCubit>();
    } catch (_) {
      cubit = null;
    }
    if (cubit == null) {
      if (mounted) setState(() {});
      return;
    }
    _walletCubit = cubit;
    if (cubit.state is WalletInitial || cubit.state is WalletError) {
      cubit.load();
    } else if (cubit.state is WalletLoaded) {
      cubit.refresh();
    }
    if (mounted) setState(() {});
  }

  /// Opens a non-dismissible currency picker when no currency is stored yet.
  Future<void> _ensureCurrencySelected() async {
    if (_currencyDialogOpen || !mounted) return;
    if (context.read<CurrencyCubit>().state != null) return;

    _currencyDialogOpen = true;
    try {
      await showCurrencyDialog(context, mandatory: true);
    } finally {
      _currencyDialogOpen = false;
    }

    if (!mounted) return;
    if (context.read<CurrencyCubit>().state == null) {
      await _ensureCurrencySelected();
    }
  }

  Future<void> _refreshWallets() async {
    final cubit = _walletCubit;
    if (cubit != null && mounted) {
      await cubit.refresh();
    }
  }

  Future<void> _openAddWallet() async {
    await context.push<String>(AppRoutes.walletNew);
    await _refreshWallets();
  }

  Future<void> _openTransaction(TransactionLaunchType type) async {
    final query = type == TransactionLaunchType.income ? 'income' : 'expense';
    await context.push<Object?>('${AppRoutes.transactionNew}?type=$query');
    await _refreshWallets();
  }

  Future<void> _openTransfer() async {
    await context.push<Object?>(AppRoutes.transferNew);
    await _refreshWallets();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocListener<CurrencyCubit, Currency?>(
      listenWhen: (_, current) => current == null,
      listener: (_, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _ensureCurrencySelected();
        });
      },
      child: WalletCurrencySync(
        child: Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                pinned: true,
                expandedHeight: AppDim.expandedAppBarHeight,
                toolbarHeight: AppDim.appBarHeight,
                automaticallyImplyLeading: false,
                flexibleSpace: LayoutBuilder(
                  builder: (context, constraints) {
                    final topInset = MediaQuery.paddingOf(context).top;
                    final collapsedHeight = AppDim.appBarHeight;
                    final expandedHeight = AppDim.expandedAppBarHeight;
                    final collapse =
                        ((constraints.maxHeight - topInset - collapsedHeight) /
                                (expandedHeight - collapsedHeight))
                            .clamp(0.0, 1.0);

                    return Padding(
                      padding: EdgeInsets.only(top: topInset),
                      child: Padding(
                        padding: AppInsets.hM,
                        child: Row(
                          children: [
                            Container(
                              width: AppDim.smallLogoSize,
                              height: AppDim.smallLogoSize,
                              padding: AppInsets.allXS,
                              decoration: BoxDecoration(
                                color: c.primaryContainer,
                                borderRadius: BorderRadius.circular(AppDim.rM),
                              ),
                              child: Image.asset(
                                AppAssets.logo,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            ),
                            AppGap.hS,
                            Expanded(
                              child: MediaQuery.withClampedTextScaling(
                                minScaleFactor: AppDim.textScaleMin,
                                maxScaleFactor: AppDim.textScaleMax,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.appName.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyle.headerStrong.copyWith(
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    if (collapse > 0)
                                      ClipRect(
                                        child: Align(
                                          alignment: Alignment.topLeft,
                                          heightFactor: collapse,
                                          child: Opacity(
                                            opacity: collapse,
                                            child: Text(
                                              AppStrings.allWalletsOnePlace,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyle.xxs.copyWith(
                                                color: c.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            AppGap.hXS,
                            AppButton.iconOnly(
                              tooltip: AppStrings.notifications,
                              icon: Icons.notifications_none_rounded,
                              type: AppButtonType.text,
                              size: AppButtonSize.small,
                              foregroundColor: c.iconPrimary,
                              onPressed: () =>
                                  context.push(AppRoutes.notifications),
                            ),
                            AppButton.iconOnly(
                              tooltip: AppStrings.settings,
                              icon: Icons.settings_outlined,
                              type: AppButtonType.text,
                              size: AppButtonSize.small,
                              foregroundColor: c.iconPrimary,
                              onPressed: () => context.push(AppRoutes.settings),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            body: ListView(
              clipBehavior: Clip.none,
              padding: AppInsets.page(
                context,
                bottom: AppInsets.bottomNavSafe(context),
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppButton.filled(
                        label: AppStrings.addExpense,
                        icon: Icons.north_east_rounded,
                        size: AppButtonSize.small,
                        onPressed: () =>
                            _openTransaction(TransactionLaunchType.expense),
                      ),
                    ),
                    AppGap.hS,
                    Expanded(
                      child: AppButton.filled(
                        label: AppStrings.addIncome,
                        icon: Icons.south_west_rounded,
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                        onPressed: () =>
                            _openTransaction(TransactionLaunchType.income),
                      ),
                    ),
                  ],
                ),
                AppGap.vL,
                _OverviewWalletSection(
                  cubit: _walletCubit,
                  onAddWallet: _openAddWallet,
                  onOpenWalletTab: widget.onOpenWalletTab,
                  onTransfer: _openTransfer,
                ),
                if (_walletCubit == null) ...[
                  AppGap.vL,
                  Center(
                    child: Text(
                      AppStrings.comingSoon(AppStrings.overview),
                      style: context.text.bodySmall?.copyWith(
                        color: c.textDisabled,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum TransactionLaunchType { income, expense }

class _OverviewWalletSection extends StatelessWidget {
  const _OverviewWalletSection({
    required this.cubit,
    required this.onAddWallet,
    required this.onOpenWalletTab,
    required this.onTransfer,
  });

  final WalletCubit? cubit;
  final VoidCallback onAddWallet;
  final VoidCallback? onOpenWalletTab;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final walletCubit = cubit;
    if (walletCubit == null) return const SizedBox.shrink();

    final selectedCurrency = context.watch<CurrencyCubit>().state;
    return BlocBuilder<WalletCubit, WalletState>(
      bloc: walletCubit,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              FinanceStrings.myWallet,
              style: context.text.titleMedium?.copyWith(
                fontWeight: AppTextStyle.weightBold,
              ),
            ),
            AppGap.vS,
            if (state is WalletInitial || state is WalletLoading)
              Padding(
                padding: AppInsets.allL,
                child: const AppStateView(type: AppStateViewType.loading),
              )
            else if (state is WalletError)
              AppCard(
                padding: AppInsets.allM,
                child: AppStateView(
                  type: AppStateViewType.error,
                  compact: true,
                  description: state.message,
                  descriptionStyle: context.text.bodySmall?.copyWith(
                    color: c.error,
                  ),
                  onRetry: () => walletCubit.refresh(),
                  retrySize: AppButtonSize.small,
                ),
              )
            else if (state is WalletLoaded) ...[
              WalletSummaryCard(
                summary: state.summary,
                selectedCurrency: selectedCurrency,
                wallets: state.wallets,
                balances: state.balances,
                onTap: onOpenWalletTab,
                onCurrencyTap: () => showWalletCurrenciesDialog(
                  context,
                  summary: state.summary,
                  wallets: state.wallets,
                  balances: state.balances,
                ),
                onTransfer: onTransfer,
              ),
              if (state.activeWallets.isEmpty) ...[
                AppGap.vM,
                AppCard(
                  padding: AppInsets.allM,
                  child: AppStateView(
                    type: AppStateViewType.empty,
                    compact: true,
                    actionSpacing: AppDim.m,
                    icon: Icons.account_balance_wallet_outlined,
                    title: FinanceStrings.noWalletsTitle,
                    titleStyle: AppTextStyle.bodyStrong.copyWith(
                      color: c.textPrimary,
                    ),
                    description: FinanceStrings.noWalletsMessage,
                    descriptionStyle: context.text.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                    actions: [
                      AppButton.filled(
                        label: FinanceStrings.addWallet,
                        icon: Icons.add_rounded,
                        size: AppButtonSize.small,
                        onPressed: onAddWallet,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
