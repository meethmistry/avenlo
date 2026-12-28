import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_filter_pills.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';

import '../../data/models/wallet_model.dart';
import '../../data/models/wallet_query.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Centered overlay panel holding every wallet filter as titled chip groups.
/// Passes the updated [WalletFilter] to [onApply] on Apply, and to [onReset]
/// immediately when Reset is tapped while keeping the overlay open.
class WalletFiltersSheet extends StatefulWidget {
  const WalletFiltersSheet({
    super.key,
    required this.initial,
    required this.onClose,
    required this.onApply,
    required this.onReset,
  });

  final WalletFilter initial;
  final VoidCallback onClose;
  final ValueChanged<WalletFilter> onApply;
  final ValueChanged<WalletFilter> onReset;

  @override
  State<WalletFiltersSheet> createState() => _WalletFiltersSheetState();
}

class _WalletFiltersSheetState extends State<WalletFiltersSheet> {
  WalletType? _type;
  late WalletStatusFilter _status;
  late WalletInclusionFilter _inclusion;
  late WalletSortOrder _sort;

  @override
  void initState() {
    super.initState();
    _type = widget.initial.type;
    _status = widget.initial.status;
    _inclusion = widget.initial.inclusion;
    _sort = widget.initial.sort;
  }

  void _reset() {
    setState(() {
      _type = null;
      _status = WalletStatusFilter.all;
      _inclusion = WalletInclusionFilter.all;
      _sort = WalletSortOrder.nameAsc;
    });
    widget.onReset(WalletFilter(query: widget.initial.query));
  }

  void _apply() {
    widget.onApply(
      WalletFilter(
        query: widget.initial.query,
        type: _type,
        status: _status,
        inclusion: _inclusion,
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: AppSize.wp(AppDim.overlayWidthPercent),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: AppSize.hp(AppDim.sheetHeightPercent),
        ),
        child: AppCard(
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: c.transparent,
            child: Padding(
              padding: AppInsets.allM,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          WalletStrings.filters,
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: AppTextStyle.weightBold,
                          ),
                        ),
                      ),
                      AppIconBadge(
                        key: const ValueKey('wallet-filter-close'),
                        icon: Icons.close_rounded,
                        size: AppDim.smallIconButtonSize,
                        iconSize: AppDim.mediumIconSize,
                        circle: true,
                        tooltip: AppStrings.close,
                        onTap: widget.onClose,
                      ),
                    ],
                  ),
                  AppGap.vXS,
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Wallet type ──────────────────────────────
                          AppFilterChipGroup<WalletType?>(
                            title: WalletStrings.walletTypeFilter,
                            selected: _type,
                            onSelected: (type) => setState(() => _type = type),
                            options: [
                              const AppFilterOption<WalletType?>(
                                value: null,
                                label: FinanceStrings.all,
                                icon: Icons.grid_view_rounded,
                                pillKey: ValueKey('wallet-type-filter-all'),
                              ),
                              for (final type in WalletType.values)
                                AppFilterOption<WalletType?>(
                                  value: type,
                                  label: type.label,
                                  icon: type.icon,
                                  pillKey: ValueKey(
                                    'wallet-type-filter-${type.dbValue}',
                                  ),
                                ),
                            ],
                          ),
                          AppGap.vM,

                          // ── Status ───────────────────────────────────
                          AppFilterChipGroup<WalletStatusFilter>(
                            title: WalletStrings.statusFilter,
                            selected: _status,
                            onSelected: (status) =>
                                setState(() => _status = status),
                            options: const [
                              AppFilterOption<WalletStatusFilter>(
                                value: WalletStatusFilter.all,
                                label: FinanceStrings.all,
                                icon: Icons.select_all_rounded,
                                pillKey: ValueKey('wallet-status-filter-all'),
                              ),
                              AppFilterOption<WalletStatusFilter>(
                                value: WalletStatusFilter.active,
                                label: FinanceStrings.active,
                                icon: Icons.check_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'wallet-status-filter-active',
                                ),
                              ),
                              AppFilterOption<WalletStatusFilter>(
                                value: WalletStatusFilter.inactive,
                                label: FinanceStrings.inactive,
                                icon: Icons.pause_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'wallet-status-filter-inactive',
                                ),
                              ),
                            ],
                          ),
                          AppGap.vM,

                          // ── Included in total balance ────────────────
                          AppFilterChipGroup<WalletInclusionFilter>(
                            title: AppStrings.totalBalance,
                            selected: _inclusion,
                            onSelected: (inclusion) =>
                                setState(() => _inclusion = inclusion),
                            options: const [
                              AppFilterOption<WalletInclusionFilter>(
                                value: WalletInclusionFilter.all,
                                label: FinanceStrings.all,
                                icon: Icons.select_all_rounded,
                                pillKey: ValueKey(
                                  'wallet-inclusion-filter-all',
                                ),
                              ),
                              AppFilterOption<WalletInclusionFilter>(
                                value: WalletInclusionFilter.included,
                                label: FinanceStrings.filterIncluded,
                                icon: Icons.add_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'wallet-inclusion-filter-included',
                                ),
                              ),
                              AppFilterOption<WalletInclusionFilter>(
                                value: WalletInclusionFilter.excluded,
                                label: FinanceStrings.filterExcluded,
                                icon: Icons.remove_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'wallet-inclusion-filter-excluded',
                                ),
                              ),
                            ],
                          ),
                          AppGap.vM,

                          // ── Sort order ───────────────────────────────
                          AppFilterChipGroup<WalletSortOrder>(
                            title: WalletStrings.sortByBalance,
                            selected: _sort,
                            onSelected: (sort) => setState(() => _sort = sort),
                            options: const [
                              AppFilterOption<WalletSortOrder>(
                                value: WalletSortOrder.balanceHigh,
                                label: WalletStrings.sortBalanceHigh,
                                icon: Icons.trending_up_rounded,
                                pillKey: ValueKey(
                                  'wallet-sort-filter-balanceHigh',
                                ),
                              ),
                              AppFilterOption<WalletSortOrder>(
                                value: WalletSortOrder.balanceLow,
                                label: WalletStrings.sortBalanceLow,
                                icon: Icons.trending_down_rounded,
                                pillKey: ValueKey(
                                  'wallet-sort-filter-balanceLow',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppGap.vM,
                  Row(
                    children: [
                      Expanded(
                        child: AppButton.outlined(
                          key: const ValueKey('wallet-filter-reset'),
                          label: WalletStrings.reset,
                          variant: AppButtonVariant.secondary,
                          onPressed: _reset,
                        ),
                      ),
                      AppGap.hS,
                      Expanded(
                        child: AppButton.filled(
                          key: const ValueKey('wallet-filter-apply'),
                          label: AppStrings.apply,
                          onPressed: _apply,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
