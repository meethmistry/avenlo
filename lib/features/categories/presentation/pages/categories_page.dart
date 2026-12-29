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
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_overlay.dart';
import 'package:avenlo/core/widgets/app_search_filter_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';

import '../../data/models/category_model.dart';
import '../../data/models/category_query.dart';
import '../../data/repositories/category_repository.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';
import '../widgets/category_actions_menu.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/category_filters_sheet.dart';
import '../widgets/category_list_tile.dart';

/// Category management list. Opens full screen with its own [CategoryCubit]
/// so list filters never touch the transaction form's category list.
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key, this.initialType});

  final CategoryType? initialType;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage>
    with SingleTickerProviderStateMixin {
  static const _tabs = <CategoryType>[
    CategoryType.expense,
    CategoryType.income,
  ];

  late final TabController _tabController;
  late final CategoryCubit _cubit;
  final _searchController = TextEditingController();
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialType == CategoryType.income ? 1 : 0;
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: _tabIndex,
    );
    _tabController.addListener(_handleTabChanged);
    _cubit = CategoryCubit(context.read<CategoryRepository>());
    _cubit.load(includeInactive: true);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_handleTabChanged)
      ..dispose();
    _searchController.dispose();
    _cubit.close();
    super.dispose();
  }

  void _handleTabChanged() {
    if (_tabIndex == _tabController.index || !mounted) return;
    setState(() => _tabIndex = _tabController.index);
  }

  CategoryType get _selectedType => _tabs[_tabIndex];

  Future<void> _openAddCategory({Category? parent}) async {
    final query = parent != null
        ? <String, String>{
            'type': parent.type.dbValue,
            'parentId': parent.id,
          }
        : <String, String>{'type': _selectedType.dbValue};
    final location = Uri(
      path: AppRoutes.categoryNew,
      queryParameters: query,
    ).toString();
    await context.push<String>(location);
    if (!mounted) return;
    await _cubit.refresh();
  }

  Future<void> _openDetails(Category category) async {
    await context.push<Object?>(AppRoutes.categoryDetails(category.id));
    if (!mounted) return;
    await _cubit.refresh();
  }

  Future<void> _openEdit(Category category) async {
    await context.push<String>(
      AppRoutes.categoryEdit(category.id),
      extra: category,
    );
    if (!mounted) return;
    await _cubit.refresh();
  }

  Future<void> _onAction(Category category, CategoryTileAction action) async {
    switch (action) {
      case CategoryTileAction.edit:
        await _openEdit(category);
      case CategoryTileAction.addSubcategory:
        await _openAddCategory(parent: category);
      case CategoryTileAction.toggleActive:
        final loaded = _cubit.state;
        final hasChildren =
            loaded is CategoryLoaded &&
            loaded.childrenOf(category.id).isNotEmpty;
        await confirmAndSetCategoryActive(
          context,
          category,
          cubit: _cubit,
          isActive: !category.isActive,
          hasChildren: hasChildren,
        );
      case CategoryTileAction.delete:
        await confirmAndDeleteCategory(context, category, cubit: _cubit);
    }
    if (!mounted) return;
    await _cubit.refresh();
  }

  Future<void> _openFilters() async {
    final result = await showAppOverlay<CategoryFilter>(
      context,
      builder: (_, close) => CategoryFiltersSheet(
        initial: _cubit.filter,
        onClose: () => close(),
        onApply: (filter) => close(filter),
        onReset: _cubit.applyFilter,
      ),
    );
    if (!mounted || result == null) return;
    _cubit.applyFilter(result);
  }

  void _clearSearch() {
    _searchController.clear();
    _cubit.setSearchQuery('');
    setState(() {});
  }

  void _clearFilters() {
    _searchController.clear();
    _cubit.applyFilter(const CategoryFilter());
    setState(() {});
  }

  int _refinedFilterCount(CategoryFilter filter) {
    var count = 0;
    if (filter.status != CategoryStatusFilter.all) count++;
    if (filter.source != CategorySourceFilter.all) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CategoryCubit>.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(CategoryStrings.categories),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: AppDim.m),
              child: Center(
                child: _AddCategoryButton(
                  key: const ValueKey('category-add-button'),
                  onPressed: _openAddCategory,
                ),
              ),
            ),
          ],
        ),
        body: BlocBuilder<CategoryCubit, CategoryState>(
          builder: (context, state) {
            if (state is CategoryInitial || state is CategoryLoading) {
              return const AppStateView(type: AppStateViewType.loading);
            }
            if (state is CategoryError) {
              return Center(
                child: Padding(
                  padding: AppInsets.allL,
                  child: AppStateView(
                    type: AppStateViewType.error,
                    icon: Icons.error_outline_rounded,
                    description: state.message,
                    onRetry: () => _cubit.load(includeInactive: true),
                  ),
                ),
              );
            }
            return _buildLoaded(context, state as CategoryLoaded);
          },
        ),
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, CategoryLoaded state) {
    final filter = state.filter;
    final tabCounts = <CategoryType, int>{
      for (final type in _tabs)
        type: state.categories
            .where((category) => category.type == type)
            .length,
    };
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(AppDim.m, AppDim.s, AppDim.m, 0),
          child: _CategoryTypeTabBar(
            controller: _tabController,
            counts: tabCounts,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppDim.m,
            AppDim.cardGap,
            AppDim.m,
            AppDim.cardGap,
          ),
          child: AppSearchFilterBar(
            controller: _searchController,
            hintText: CategoryStrings.searchCategoriesHint,
            onChanged: (value) {
              _cubit.setSearchQuery(value);
              setState(() {});
            },
            filterButtonKey: const ValueKey('category-filter-button'),
            filterTooltip: CategoryStrings.filters,
            filterBadgeCount: _refinedFilterCount(filter),
            onFilterPressed: _openFilters,
          ),
        ),
        Expanded(
          child: TabBarView(
            key: const ValueKey('category-type-tab-view'),
            controller: _tabController,
            children: [
              for (final type in _tabs)
                RefreshIndicator(
                  onRefresh: _cubit.refresh,
                  child: _buildTypeList(context, state, type),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTypeList(
    BuildContext context,
    CategoryLoaded state,
    CategoryType type,
  ) {
    final filter = state.filter;
    final tabFilter = CategoryFilter(
      query: filter.query,
      status: filter.status,
      source: filter.source,
      type: type,
    );
    final trees = tabFilter.applyTree(state.categories);
    final query = filter.query.trim();
    final hasCustom = state.categories.any(
      (category) => category.type == type && !category.isDefault,
    );
    final keySuffix = type.dbValue;

    return ListView(
      key: ValueKey('category-list-$keySuffix'),
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppDim.m,
        0,
        AppDim.m,
        AppInsets.bottomSafe(context),
      ),
      children: [
        if (trees.isEmpty)
          Padding(
            padding: AppInsets.vXL,
            child: AppStateView(
              type: AppStateViewType.empty,
              compact: true,
              icon: Icons.search_off_rounded,
              iconSize: AppDim.extraLargeIconSize,
              title: query.isNotEmpty
                  ? CategoryStrings.noCategoriesFound
                  : CategoryStrings.noMatchingCategories,
              actions: [
                if (query.isNotEmpty)
                  AppButton.outlined(
                    key: ValueKey('category-clear-search-$keySuffix'),
                    label: CategoryStrings.clearSearch,
                    fullWidth: false,
                    onPressed: _clearSearch,
                  )
                else if (filter.hasRefinedFilters)
                  AppButton.outlined(
                    key: ValueKey('category-clear-filters-$keySuffix'),
                    label: CategoryStrings.clearFilters,
                    fullWidth: false,
                    onPressed: _clearFilters,
                  ),
              ],
            ),
          )
        else
          for (var i = 0; i < trees.length; i++) ...[
            if (i > 0) SizedBox(height: AppDim.cardGap),
            CategoryListTile(
              tree: trees[i],
              onTap: _openDetails,
              onAction: _onAction,
              canDelete: (category) =>
                  !category.isDefault &&
                  state.childrenOf(category.id).isEmpty &&
                  !state.isUsed(category.id),
            ),
          ],
        if (!hasCustom)
          Padding(
            padding: EdgeInsets.only(top: AppDim.l),
            child: Center(
              child: Text(
                CategoryStrings.noCustomCategories,
                key: ValueKey('category-no-custom-$keySuffix'),
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryTypeTabBar extends StatelessWidget {
  const _CategoryTypeTabBar({required this.controller, required this.counts});

  final TabController controller;
  final Map<CategoryType, int> counts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selectedLabelStyle = AppTextStyle.fieldLabel;
    final unselectedLabelStyle = AppTextStyle.fieldLabel.copyWith(
      fontWeight: AppTextStyle.weightMedium,
    );
    return SizedBox(
      width: double.infinity,
      height: AppDim.smallButtonHeight + AppDim.xs * 2,
      child: AppCard(
        color: c.surface,
        boxShadow: c.walletCardShadow,
        padding: EdgeInsets.all(AppDim.xs),
        child: TabBar(
          key: const ValueKey('category-type-tab-bar'),
          controller: controller,
          dividerColor: c.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.gradientStart, c.gradientEnd],
            ),
            borderRadius: BorderRadius.circular(AppDim.rS),
          ),
          labelColor: c.onPrimary,
          unselectedLabelColor: c.textSecondary,
          labelStyle: selectedLabelStyle,
          unselectedLabelStyle: unselectedLabelStyle,
          labelPadding: EdgeInsets.zero,
          splashBorderRadius: BorderRadius.circular(AppDim.rS),
          tabs: [
            for (final type in const [
              CategoryType.expense,
              CategoryType.income,
            ])
              Tab(
                key: ValueKey('category-type-tab-${type.dbValue}'),
                height: AppDim.smallButtonHeight,
                child: _CategoryTabContent(
                  icon: type == CategoryType.expense
                      ? Icons.north_east_rounded
                      : Icons.south_west_rounded,
                  label: CategoryStrings.typeTabLabel(
                    type == CategoryType.expense
                        ? AppStrings.expense
                        : AppStrings.income,
                    counts[type] ?? 0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTabContent extends StatelessWidget {
  const _CategoryTabContent({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDim.smallIconSize),
          AppGap.hXS15,
          Text(label, maxLines: 1, softWrap: false),
        ],
      ),
    );
  }
}

class _AddCategoryButton extends StatelessWidget {
  const _AddCategoryButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppDim.rM);
    return Tooltip(
      message: CategoryStrings.addCategory,
      child: SizedBox(
        width: AppDim.mediumButtonHeight,
        height: AppDim.mediumButtonHeight,
        child: Material(
          color: c.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.gradientStart, c.gradientEnd],
              ),
            ),
            child: InkWell(
              onTap: onPressed,
              child: Icon(
                Icons.add_rounded,
                color: c.iconOnPrimary,
                size: AppDim.mediumIconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
