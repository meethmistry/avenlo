import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_overlay.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';

/// Shared activity filters used by the Transactions tab and wallet history.
///
/// Shows the month-period navigator with a separate filter button beside it.
/// The filter dialog supports multi-select activity types and an advanced
/// category picker with main categories and subcategories.
class WalletActivityFiltersBar extends StatelessWidget {
  const WalletActivityFiltersBar({
    super.key,
    required this.selection,
    required this.onSelectionChanged,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onPickDateRange,
    this.fromDate,
    this.toDate,
    this.filterCounts = const {},
    this.activities = const [],
    this.categories = const [],
  });

  final WalletActivityFilterSelection selection;
  final ValueChanged<WalletActivityFilterSelection> onSelectionChanged;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onPickDateRange;
  final int? fromDate;
  final int? toDate;

  /// Transaction count shown on each filter option for the current period.
  final Map<WalletActivityFilter, int> filterCounts;

  /// Activities in the selected period, used for category counts.
  final List<WalletActivity> activities;

  /// Categories available for the advanced category filter.
  final List<Category> categories;

  ({String title, String subtitle}) _periodLabels() {
    final start = fromDate == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(fromDate!);
    final end = toDate == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(toDate!);

    if (start == null && end == null) {
      return (
        title: FinanceStrings.allTime,
        subtitle: FinanceStrings.allTransactions,
      );
    }

    if (start != null &&
        end != null &&
        start.year == end.year &&
        start.month == end.month) {
      final monthTitle = AppDateFormats.monthYear(start);
      final lastDay = DateTime(start.year, start.month + 1, 0).day;
      if (start.day == 1 && end.day == lastDay) {
        return (
          title: monthTitle,
          subtitle:
              '1${AppStrings.rangeSeparator}${AppDateFormats.dayMonth(end)}',
        );
      }
      return (
        title: monthTitle,
        subtitle:
            '${start.day}${AppStrings.rangeSeparator}'
            '${AppDateFormats.dayMonth(end)}',
      );
    }

    if (start != null && end != null) {
      return (
        title: FinanceStrings.customRange,
        subtitle:
            '${AppDateFormats.shortDate(start)}'
            '${AppStrings.rangeSeparator}'
            '${AppDateFormats.shortDate(end)}',
      );
    }

    final startLabel = start == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(start);
    final endLabel = end == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(end);
    return (
      title: FinanceStrings.dateRange,
      subtitle: '$startLabel${AppStrings.rangeSeparator}$endLabel',
    );
  }

  Future<void> _openFilterOverlay(BuildContext context) async {
    final result = await showAppOverlay<WalletActivityFilterSelection>(
      context,
      builder: (overlayContext, close) => _ActivityFilterOverlay(
        selection: selection,
        counts: filterCounts,
        activities: activities,
        categories: categories,
        onClose: () => close(),
        onApply: close,
      ),
    );
    if (result == null) return;
    if (setEquals(result.filters, selection.filters) &&
        setEquals(result.categoryIds, selection.categoryIds)) {
      return;
    }
    onSelectionChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final labels = _periodLabels();
    final radius = BorderRadius.circular(AppDim.rL);
    final rowHeight = AppDim.largeButtonHeight + AppDim.m;

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: AppDim.textScaleCompactMin,
      maxScaleFactor: AppDim.textScaleCompactMax,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              height: rowHeight,
              decoration: BoxDecoration(
                color: c.walletCard,
                borderRadius: radius,
                boxShadow: c.walletCardShadow,
              ),
              child: Row(
                children: [
                  _PeriodArrowButton(
                    key: const ValueKey('activity-period-previous'),
                    tooltip: FinanceStrings.previousMonth,
                    icon: Icons.chevron_left_rounded,
                    onPressed: onPreviousMonth,
                  ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label:
                          '${labels.title}${AppStrings.metaSeparator}${labels.subtitle}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: const ValueKey('activity-period-button'),
                          onTap: onPickDateRange,
                          borderRadius: BorderRadius.circular(AppDim.rM),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDim.xs,
                              vertical: AppDim.xs,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: AppDim.smallIconSize,
                                      color: c.iconPrimary,
                                    ),
                                    AppGap.hS,
                                    Flexible(
                                      child: Text(
                                        labels.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.bodyStrong.copyWith(
                                          color: c.textPrimary,
                                          fontWeight: AppTextStyle.weightBold,
                                          height:
                                              AppTextStyle.lineHeightCompact,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                AppGap.vXXS,
                                Text(
                                  labels.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: context.text.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                    height: AppTextStyle.lineHeightCompact,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _PeriodArrowButton(
                    key: const ValueKey('activity-period-next'),
                    tooltip: FinanceStrings.nextMonth,
                    icon: Icons.chevron_right_rounded,
                    onPressed: onNextMonth,
                  ),
                ],
              ),
            ),
          ),
          AppGap.hS,
          _ActivityFilterButton(
            key: const ValueKey('activity-filter-button'),
            height: rowHeight,
            tooltip: FinanceStrings.filterTransactions,
            onPressed: () => _openFilterOverlay(context),
          ),
        ],
      ),
    );
  }
}

class _ActivityFilterOverlay extends StatefulWidget {
  const _ActivityFilterOverlay({
    required this.selection,
    required this.counts,
    required this.activities,
    required this.categories,
    required this.onClose,
    required this.onApply,
  });

  final WalletActivityFilterSelection selection;
  final Map<WalletActivityFilter, int> counts;
  final List<WalletActivity> activities;
  final List<Category> categories;
  final VoidCallback onClose;
  final ValueChanged<WalletActivityFilterSelection> onApply;

  @override
  State<_ActivityFilterOverlay> createState() => _ActivityFilterOverlayState();
}

class _ActivityFilterOverlayState extends State<_ActivityFilterOverlay> {
  late Set<WalletActivityFilter> _filters;
  late Set<String> _categoryIds;

  Map<String, CategoryType> get _categoryTypes => {
    for (final category in widget.categories) category.id: category.type,
  };

  @override
  void initState() {
    super.initState();
    _filters = widget.selection.isAll
        ? {WalletActivityFilter.all}
        : {...widget.selection.filters};
    _categoryIds = {...widget.selection.categoryIds};
    _pruneCategoryIds();
  }

  bool _isSelected(WalletActivityFilter filter) {
    if (filter == WalletActivityFilter.categories) {
      return _filters.contains(WalletActivityFilter.categories) ||
          _categoryIds.isNotEmpty;
    }
    return _filters.contains(filter);
  }

  /// Drops selected categories that no longer match the active activity types.
  /// This keeps switching from Income to Expense from silently hiding rows by
  /// leaving stale income category ids behind.
  void _pruneCategoryIds() {
    if (_categoryIds.isEmpty) return;
    if (_filters.contains(WalletActivityFilter.all) || _filters.isEmpty) {
      _categoryIds.clear();
      return;
    }
    final hasIncome = _filters.contains(WalletActivityFilter.income);
    final hasExpense = _filters.contains(WalletActivityFilter.expense);
    if (hasIncome == hasExpense) return; // both or neither: keep all selected
    final keepType = hasIncome ? CategoryType.income : CategoryType.expense;
    final types = _categoryTypes;
    _categoryIds.removeWhere((id) {
      final type = types[id];
      return type != null && type != keepType;
    });
    if (_categoryIds.isEmpty) {
      _filters.remove(WalletActivityFilter.categories);
    }
  }

  void _toggleFilter(WalletActivityFilter filter) {
    setState(() {
      if (filter == WalletActivityFilter.all) {
        _filters = {WalletActivityFilter.all};
        _categoryIds.clear();
        return;
      }
      _filters.remove(WalletActivityFilter.all);
      if (_filters.contains(filter)) {
        _filters.remove(filter);
      } else {
        _filters.add(filter);
      }
      _pruneCategoryIds();
      if (_filters.isEmpty) {
        _filters.add(WalletActivityFilter.all);
        _categoryIds.clear();
      }
    });
  }

  Future<void> _openCategoryPicker(BuildContext context) async {
    final hasIncome = _filters.contains(WalletActivityFilter.income);
    final hasExpense = _filters.contains(WalletActivityFilter.expense);
    final includeBoth = !hasIncome && !hasExpense;
    final includeIncome = includeBoth || hasIncome;
    final includeExpense = includeBoth || hasExpense;

    final result = await showAppOverlay<Set<String>>(
      context,
      builder: (overlayContext, close) => _ActivityCategoryOverlay(
        categories: widget.categories,
        activities: widget.activities,
        includeIncome: includeIncome,
        includeExpense: includeExpense,
        selectedCategoryIds: _categoryIds,
        onClose: () => close(),
        onApply: close,
      ),
    );
    if (!mounted || result == null) return;

    final updatedFilters = {..._filters};
    if (result.isEmpty) {
      updatedFilters.remove(WalletActivityFilter.categories);
      if (updatedFilters.isEmpty) updatedFilters.add(WalletActivityFilter.all);
    } else {
      updatedFilters.remove(WalletActivityFilter.all);
      updatedFilters.add(WalletActivityFilter.categories);
    }
    setState(() {
      _filters = updatedFilters;
      _categoryIds = {...result};
    });
    widget.onApply(
      WalletActivityFilterSelection(
        filters: Set.unmodifiable(updatedFilters),
        categoryIds: Set.unmodifiable(result),
      ),
    );
  }

  int _countFor(WalletActivityFilter filter) {
    final provided = widget.counts[filter];
    if (provided != null) return provided;
    return widget.activities
        .where((activity) => activity.matches(filter))
        .length;
  }

  void _reset() {
    setState(() {
      _filters = {WalletActivityFilter.all};
      _categoryIds.clear();
    });
  }

  void _apply() {
    widget.onApply(
      WalletActivityFilterSelection(
        filters: Set.unmodifiable(_filters),
        categoryIds: Set.unmodifiable(_categoryIds),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: AppDim.textScaleCompactMin,
      maxScaleFactor: AppDim.textScaleCompactMax,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDim.maxContentWidth),
        child: SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: AppSize.hp(AppDim.dialogHeightPercent),
            ),
            child: AppCard(
              key: const ValueKey('activity-filter-card'),
              boxShadow: AppCard.floatingShadow(context),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: context.colors.transparent,
                child: Padding(
                  padding: AppInsets.allM,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      AppGap.vM,
                      Flexible(
                        child: SingleChildScrollView(
                          child: _buildOptions(context),
                        ),
                      ),
                      AppGap.vM,
                      _buildActions(context),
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

  Widget _buildHeader(BuildContext context) {
    final titleStyle = context.text.titleLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            FinanceStrings.filter,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        ),
        AppIconBadge(
          key: const ValueKey('activity-filter-close'),
          icon: Icons.close_rounded,
          size: AppDim.smallIconButtonSize,
          iconSize: AppDim.smallIconSize,
          circle: true,
          tooltip: AppStrings.close,
          onTap: widget.onClose,
        ),
      ],
    );
  }

  Widget _buildOptions(BuildContext context) {
    final options = <_ActivityFilterOption>[
      const _ActivityFilterOption(
        filter: WalletActivityFilter.all,
        icon: Icons.grid_view_rounded,
        label: FinanceStrings.all,
      ),
      const _ActivityFilterOption(
        filter: WalletActivityFilter.income,
        icon: Icons.south_west_rounded,
        label: AppStrings.income,
      ),
      const _ActivityFilterOption(
        filter: WalletActivityFilter.expense,
        icon: Icons.north_east_rounded,
        label: AppStrings.expense,
      ),
      const _ActivityFilterOption(
        filter: WalletActivityFilter.transfers,
        icon: Icons.swap_horiz_rounded,
        label: AppStrings.transfer,
      ),
      const _ActivityFilterOption(
        filter: WalletActivityFilter.categories,
        icon: Icons.category_rounded,
        label: FinanceStrings.categories,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = AppDim.s;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final option in options)
              SizedBox(
                width: width,
                child: _ActivityFilterOptionTile(
                  option: option,
                  count: _countFor(option.filter),
                  selectedCount:
                      option.filter == WalletActivityFilter.categories
                      ? _categoryIds.length
                      : 0,
                  selected: _isSelected(option.filter),
                  onTap: option.filter == WalletActivityFilter.categories
                      ? () => _openCategoryPicker(context)
                      : () => _toggleFilter(option.filter),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outlined(
            key: const ValueKey('activity-filter-reset'),
            label: AppStrings.reset,
            variant: AppButtonVariant.secondary,
            radius: AppDim.rM,
            onPressed: _reset,
          ),
        ),
        AppGap.hS,
        Expanded(
          child: AppButton.filled(
            key: const ValueKey('activity-filter-apply'),
            label: AppStrings.apply,
            radius: AppDim.rM,
            onPressed: _apply,
          ),
        ),
      ],
    );
  }
}

class _ActivityFilterOption {
  const _ActivityFilterOption({
    required this.filter,
    required this.icon,
    required this.label,
  });

  final WalletActivityFilter filter;
  final IconData icon;
  final String label;
}

class _ActivityFilterOptionTile extends StatelessWidget {
  const _ActivityFilterOptionTile({
    required this.option,
    required this.count,
    required this.selected,
    required this.onTap,
    this.selectedCount = 0,
  });

  final _ActivityFilterOption option;
  final int count;
  final int selectedCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = selected ? c.onGradient : c.textPrimary;
    final subtitleColor = selected
        ? c.onGradient.withValues(alpha: AppPalette.alphaOnGradientMuted)
        : c.textSecondary;

    return Material(
      color: c.transparent,
      borderRadius: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? null : c.surfaceVariant,
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.gradientStart, c.gradientEnd],
                )
              : null,
          borderRadius: BorderRadius.circular(AppDim.rM),
        ),
        child: InkWell(
          key: ValueKey('activity-filter-${option.filter.name}'),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(AppDim.spacing12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: AppDim.mediumIconButtonSize,
                      height: AppDim.mediumIconButtonSize,
                      decoration: BoxDecoration(
                        color: selected
                            ? c.onGradient.withValues(
                                alpha: AppPalette.alphaWalletHeaderTile,
                              )
                            : c.primaryContainer,
                        borderRadius: BorderRadius.circular(AppDim.rS),
                      ),
                      child: Icon(
                        option.icon,
                        size: AppDim.smallIconSize,
                        color: selected ? c.onGradient : c.iconBrand,
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: AppDim.smallIconSize,
                        color: c.onGradient,
                      )
                    else if (option.filter == WalletActivityFilter.categories)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: AppDim.smallIconSize,
                        color: c.iconSecondary,
                      ),
                  ],
                ),
                AppGap.vS,
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: foreground,
                    fontWeight: AppTextStyle.weightBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
                AppGap.vXXS,
                Text(
                  selectedCount > 0
                      ? FinanceStrings.selectedCount(selectedCount)
                      : FinanceStrings.transactionCount(count),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.xxs.copyWith(
                    color: subtitleColor,
                    fontWeight: AppTextStyle.weightMedium,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityCategoryOverlay extends StatefulWidget {
  const _ActivityCategoryOverlay({
    required this.categories,
    required this.activities,
    required this.includeIncome,
    required this.includeExpense,
    required this.selectedCategoryIds,
    required this.onClose,
    required this.onApply,
  });

  final List<Category> categories;
  final List<WalletActivity> activities;
  final bool includeIncome;
  final bool includeExpense;
  final Set<String> selectedCategoryIds;
  final VoidCallback onClose;
  final ValueChanged<Set<String>> onApply;

  @override
  State<_ActivityCategoryOverlay> createState() =>
      _ActivityCategoryOverlayState();
}

class _ActivityCategoryOverlayState extends State<_ActivityCategoryOverlay> {
  final _searchController = TextEditingController();
  String _query = '';
  late Set<String> _selected;
  String? _activeMainId;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.selectedCategoryIds};
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  bool _typeAllowed(CategoryType type) => type == CategoryType.income
      ? widget.includeIncome
      : widget.includeExpense;

  void _toggleCategory(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _removeCategory(String id) {
    setState(() => _selected.remove(id));
  }

  int _compareCategories(Category a, Category b) {
    final typeOrder = a.type.index.compareTo(b.type.index);
    if (typeOrder != 0 && widget.includeIncome && widget.includeExpense) {
      return typeOrder;
    }
    final order = a.sortOrder.compareTo(b.sortOrder);
    if (order != 0) return order;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  Map<String, int> _categoryCounts() {
    final counts = <String, int>{};
    for (final activity in widget.activities) {
      if (activity.type.isTransfer) continue;
      final type = activity.type == WalletActivityType.income
          ? CategoryType.income
          : CategoryType.expense;
      if (!_typeAllowed(type)) continue;
      final categoryId = activity.categoryId;
      if (categoryId == null) continue;
      counts[categoryId] = (counts[categoryId] ?? 0) + 1;
      final parentId = activity.categoryParentId;
      if (parentId != null) {
        counts[parentId] = (counts[parentId] ?? 0) + 1;
      }
    }
    return counts;
  }

  bool _groupHasSelection(Category main, List<Category> children) {
    if (_selected.contains(main.id)) return true;
    return children.any((child) => _selected.contains(child.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final q = _query.trim().toLowerCase();

    final allowed = widget.categories
        .where((category) => _typeAllowed(category.type))
        .toList();
    final mainIds = allowed
        .where((category) => category.parentId == null)
        .map((category) => category.id)
        .toSet();
    final mains =
        allowed.where((category) => category.parentId == null).toList()
          ..sort(_compareCategories);
    final childrenByParent = <String, List<Category>>{};
    for (final category in allowed) {
      final parentId = category.parentId;
      if (parentId == null || !mainIds.contains(parentId)) continue;
      childrenByParent.putIfAbsent(parentId, () => <Category>[]).add(category);
    }
    for (final children in childrenByParent.values) {
      children.sort(_compareCategories);
    }

    final filteredMains = mains.where((main) {
      if (q.isEmpty) return true;
      if (main.name.toLowerCase().contains(q)) return true;
      return (childrenByParent[main.id] ?? const <Category>[]).any(
        (child) => child.name.toLowerCase().contains(q),
      );
    }).toList();

    final activeMainId =
        _activeMainId != null &&
            filteredMains.any((main) => main.id == _activeMainId)
        ? _activeMainId
        : null;
    final counts = _categoryCounts();

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: AppDim.textScaleCompactMin,
      maxScaleFactor: AppDim.textScaleCompactMax,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDim.maxContentWidth),
        child: SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: AppSize.hp(AppDim.dialogHeightPercent),
            ),
            child: AppCard(
              key: const ValueKey('activity-category-card'),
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
                      _buildHeader(context),
                      if (_selected.isNotEmpty) ...[
                        AppGap.vS,
                        _buildSelectedStrip(context),
                      ],
                      AppGap.vM,
                      AppTextField(
                        key: const ValueKey('activity-category-search'),
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        hintText: CategoryStrings.searchCategoriesHint,
                        prefixIcon: Icons.search_rounded,
                        border: AppTextField.borderless,
                        focusedBorder: AppTextField.focusBorder(context),
                        suffixIcon: _query.isEmpty ? null : Icons.close_rounded,
                        onSuffixTap: _clearSearch,
                      ),
                      AppGap.vM,
                      Flexible(
                        child: SizedBox(
                          height: AppSize.hp(46),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: AppDim.extraLargeBadgeSize * 1.9,
                                child: _buildRail(
                                  context,
                                  filteredMains: filteredMains,
                                  childrenByParent: childrenByParent,
                                  activeMainId: activeMainId,
                                ),
                              ),
                              AppGap.hS,
                              Expanded(
                                child: _buildCategoryPanel(
                                  context,
                                  filteredMains: filteredMains,
                                  childrenByParent: childrenByParent,
                                  activeMainId: activeMainId,
                                  counts: counts,
                                  query: q,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AppGap.vM,
                      _buildActions(context),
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

  Widget _buildHeader(BuildContext context) {
    final c = context.colors;
    final titleStyle = context.text.titleLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            FinanceStrings.categories,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        ),
        if (_selected.isNotEmpty) ...[
          Container(
            key: const ValueKey('activity-category-selected-count'),
            padding: EdgeInsets.symmetric(
              horizontal: AppDim.s,
              vertical: AppDim.xs,
            ),
            decoration: BoxDecoration(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(AppDim.rFull),
            ),
            child: Text(
              FinanceStrings.selectedCount(_selected.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.xxs.copyWith(
                color: c.onPrimaryContainer,
                fontWeight: AppTextStyle.weightBold,
                height: AppTextStyle.lineHeightCompact,
              ),
            ),
          ),
          AppGap.hS,
        ],
        AppIconBadge(
          key: const ValueKey('activity-category-close'),
          icon: Icons.close_rounded,
          size: AppDim.smallIconButtonSize,
          iconSize: AppDim.smallIconSize,
          circle: true,
          tooltip: AppStrings.close,
          onTap: widget.onClose,
        ),
      ],
    );
  }

  Widget _buildSelectedStrip(BuildContext context) {
    final categoriesById = {
      for (final category in widget.categories) category.id: category,
    };
    final selectedCategories = <Category>[];
    for (final id in _selected) {
      final category = categoriesById[id];
      if (category != null) selectedCategories.add(category);
    }
    if (selectedCategories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: AppDim.chipHeight,
      child: ListView.separated(
        key: const ValueKey('activity-category-selected-list'),
        scrollDirection: Axis.horizontal,
        itemCount: selectedCategories.length,
        separatorBuilder: (_, _) => AppGap.hS,
        itemBuilder: (context, index) {
          final category = selectedCategories[index];
          return _SelectedCategoryChip(
            key: ValueKey('activity-category-selected-${category.id}'),
            category: category,
            onRemove: () => _removeCategory(category.id),
          );
        },
      ),
    );
  }

  Widget _buildRail(
    BuildContext context, {
    required List<Category> filteredMains,
    required Map<String, List<Category>> childrenByParent,
    required String? activeMainId,
  }) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _CategoryRailItem(
          key: const ValueKey('activity-category-rail-all'),
          icon: Icons.grid_view_rounded,
          label: FinanceStrings.all,
          active: activeMainId == null,
          selected: _selected.isNotEmpty,
          onTap: () => setState(() => _activeMainId = null),
        ),
        for (final main in filteredMains)
          _CategoryRailItem(
            key: ValueKey('activity-category-rail-${main.id}'),
            icon: categoryIconFor(main),
            label: main.name,
            active: activeMainId == main.id,
            selected: _groupHasSelection(
              main,
              childrenByParent[main.id] ?? const <Category>[],
            ),
            onTap: () => setState(() => _activeMainId = main.id),
          ),
      ],
    );
  }

  Widget _buildCategoryPanel(
    BuildContext context, {
    required List<Category> filteredMains,
    required Map<String, List<Category>> childrenByParent,
    required String? activeMainId,
    required Map<String, int> counts,
    required String query,
  }) {
    final c = context.colors;
    final rows = <Widget>[];

    void addSectionHeader(String label) {
      if (rows.isNotEmpty) rows.add(AppGap.vM);
      rows.add(
        Text(
          label,
          style: AppTextStyle.captionLabel.copyWith(color: c.textSecondary),
        ),
      );
      rows.add(AppGap.vXS);
    }

    void addCategoryRow(
      Category category, {
      required String label,
      required int count,
    }) {
      rows.add(
        _CategoryOptionRow(
          category: category,
          label: label,
          count: count,
          selected: _selected.contains(category.id),
          onTap: () => _toggleCategory(category.id),
        ),
      );
    }

    if (activeMainId == null) {
      final includesBoth = widget.includeIncome && widget.includeExpense;
      for (final type in const [CategoryType.income, CategoryType.expense]) {
        if (!_typeAllowed(type)) continue;
        final typeMains = filteredMains
            .where((main) => main.type == type)
            .toList();
        if (typeMains.isEmpty) continue;
        if (includesBoth) {
          addSectionHeader(
            type == CategoryType.income
                ? FinanceStrings.incomeCategories
                : FinanceStrings.expenseCategories,
          );
        }
        for (final main in typeMains) {
          final children = childrenByParent[main.id] ?? const <Category>[];
          final mainMatches =
              query.isEmpty || main.name.toLowerCase().contains(query);
          if (mainMatches) {
            addCategoryRow(main, label: main.name, count: counts[main.id] ?? 0);
          }
          if (query.isNotEmpty) {
            for (final child in children) {
              if (!child.name.toLowerCase().contains(query)) continue;
              addCategoryRow(
                child,
                label: child.name,
                count: counts[child.id] ?? 0,
              );
            }
          }
        }
      }
      if (rows.isEmpty) {
        rows.add(
          Padding(
            padding: AppInsets.vXL,
            child: Center(
              child: Text(
                CategoryStrings.noCategoriesFound,
                style: context.text.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ),
          ),
        );
      }
      return ListView(padding: EdgeInsets.zero, children: rows);
    }

    final main = filteredMains.firstWhere((item) => item.id == activeMainId);
    final children = childrenByParent[main.id] ?? const <Category>[];
    final includesBoth = widget.includeIncome && widget.includeExpense;
    final childrenToShow =
        query.isEmpty || main.name.toLowerCase().contains(query)
        ? children
        : children
              .where((child) => child.name.toLowerCase().contains(query))
              .toList();

    if (includesBoth) {
      rows.add(
        Text(
          main.type == CategoryType.income
              ? FinanceStrings.incomeCategories
              : FinanceStrings.expenseCategories,
          style: AppTextStyle.captionLabel.copyWith(color: c.textSecondary),
        ),
      );
      rows.add(AppGap.vXS);
    }
    rows.add(
      Text(
        main.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.bodyMedium?.copyWith(
          color: c.textPrimary,
          fontWeight: AppTextStyle.weightBold,
          height: AppTextStyle.lineHeightCompact,
        ),
      ),
    );
    rows.add(AppGap.vS);
    addCategoryRow(
      main,
      label: '${FinanceStrings.all} ${main.name}',
      count: counts[main.id] ?? 0,
    );
    for (final child in childrenToShow) {
      addCategoryRow(child, label: child.name, count: counts[child.id] ?? 0);
    }
    return ListView(padding: EdgeInsets.zero, children: rows);
  }

  Widget _buildActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outlined(
            key: const ValueKey('activity-category-reset'),
            label: AppStrings.reset,
            variant: AppButtonVariant.secondary,
            radius: AppDim.rM,
            onPressed: () => setState(_selected.clear),
          ),
        ),
        AppGap.hS,
        Expanded(
          child: AppButton.filled(
            key: const ValueKey('activity-category-apply'),
            label: AppStrings.apply,
            radius: AppDim.rM,
            onPressed: () => widget.onApply(Set.unmodifiable(_selected)),
          ),
        ),
      ],
    );
  }
}

class _CategoryRailItem extends StatelessWidget {
  const _CategoryRailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppDim.rM);
    final foreground = active ? c.onGradient : c.textPrimary;
    return Padding(
      padding: EdgeInsets.only(bottom: AppDim.xs),
      child: Material(
        color: c.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: active ? null : c.surfaceVariant,
            gradient: active
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.gradientStart, c.gradientEnd],
                  )
                : null,
            borderRadius: radius,
            border: selected && !active
                ? Border.all(color: c.primary, width: AppDim.borderWidth)
                : null,
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppDim.xs,
                vertical: AppDim.s,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: AppDim.mediumIconButtonSize,
                    height: AppDim.mediumIconButtonSize,
                    decoration: BoxDecoration(
                      color: active
                          ? c.onGradient.withValues(
                              alpha: AppPalette.alphaWalletHeaderTile,
                            )
                          : c.primaryContainer,
                      borderRadius: BorderRadius.circular(AppDim.rS),
                    ),
                    child: Icon(
                      icon,
                      size: AppDim.smallIconSize,
                      color: active ? c.onGradient : c.iconBrand,
                    ),
                  ),
                  AppGap.vXXS,
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.xxs.copyWith(
                      color: foreground,
                      fontWeight: active
                          ? AppTextStyle.weightBold
                          : AppTextStyle.weightMedium,
                      height: AppTextStyle.lineHeightCompact,
                    ),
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

class _SelectedCategoryChip extends StatelessWidget {
  const _SelectedCategoryChip({
    super.key,
    required this.category,
    required this.onRemove,
  });

  final Category category;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = categoryColorFor(category, isDark: c.isDark);
    final radius = BorderRadius.circular(AppDim.rM);
    return SizedBox(
      height: AppDim.chipHeight,
      child: Material(
        color: c.primaryContainer,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          borderRadius: radius,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDim.spacing10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  categoryIconFor(category),
                  size: AppDim.smallIconSize,
                  color: color,
                ),
                AppGap.hXS,
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: AppDim.compactLabelMaxWidth * 1.5,
                  ),
                  child: Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: c.onPrimaryContainer,
                      fontWeight: AppTextStyle.weightSemiBold,
                      height: AppTextStyle.lineHeightCompact,
                    ),
                  ),
                ),
                AppGap.hXS,
                Icon(
                  Icons.close_rounded,
                  size: AppDim.smallIconSize,
                  color: c.onPrimaryContainer.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryOptionRow extends StatelessWidget {
  const _CategoryOptionRow({
    required this.category,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = categoryColorFor(category, isDark: c.isDark);
    final icon = categoryIconFor(category);
    final radius = BorderRadius.circular(AppDim.rM);
    return Padding(
      padding: EdgeInsets.only(bottom: AppDim.s),
      child: Material(
        color: c.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? c.primaryContainer : c.surfaceVariant,
            borderRadius: radius,
            border: selected
                ? Border.all(color: c.primary, width: AppDim.borderWidth)
                : null,
          ),
          child: InkWell(
            key: ValueKey('activity-category-${category.id}'),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(AppDim.spacing10),
              child: Row(
                children: [
                  Container(
                    width: AppDim.mediumIconButtonSize,
                    height: AppDim.mediumIconButtonSize,
                    decoration: BoxDecoration(
                      color: c.tint(color),
                      borderRadius: BorderRadius.circular(AppDim.rS),
                    ),
                    child: Icon(icon, size: AppDim.smallIconSize, color: color),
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
                          style: context.text.bodySmall?.copyWith(
                            color: selected
                                ? c.onPrimaryContainer
                                : c.textPrimary,
                            fontWeight: AppTextStyle.weightSemiBold,
                            height: AppTextStyle.lineHeightCompact,
                          ),
                        ),
                        AppGap.vXXS,
                        Text(
                          FinanceStrings.transactionCount(count),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.xxs.copyWith(
                            color: selected
                                ? c.onPrimaryContainer.withValues(alpha: 0.8)
                                : c.textSecondary,
                            fontWeight: AppTextStyle.weightMedium,
                            height: AppTextStyle.lineHeightCompact,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppGap.hS,
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: AppDim.compactIconSize,
                    color: selected ? c.primary : c.iconSecondary,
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

class _ActivityFilterButton extends StatelessWidget {
  const _ActivityFilterButton({
    super.key,
    required this.height,
    required this.tooltip,
    required this.onPressed,
  });

  final double height;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppDim.rL);
    return AppTooltip(
      message: tooltip,
      child: Container(
        width: height,
        height: height,
        decoration: BoxDecoration(
          color: c.walletCard,
          borderRadius: radius,
          boxShadow: c.walletCardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: Icon(
              Icons.filter_list_rounded,
              size: AppDim.mediumIconSize,
              color: c.iconPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PeriodArrowButton extends StatelessWidget {
  const _PeriodArrowButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: AppDim.mediumIconSize,
      color: c.iconPrimary,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: AppDim.largeButtonHeight,
        height: AppDim.largeButtonHeight,
      ),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: c.iconPrimary,
        overlayColor: c.primary,
      ),
    );
  }
}
