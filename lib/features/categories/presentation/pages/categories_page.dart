import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_field_action_button.dart';
import 'package:avenlo/core/widgets/app_overlay.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';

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
import '../widgets/category_type_chips.dart';

/// Category management list. Opens full screen with its own [CategoryCubit]
/// so list filters never touch the transaction form's category list.
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key, this.initialType});

  final CategoryType? initialType;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  late final CategoryCubit _cubit;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cubit = CategoryCubit(
      context.read<CategoryRepository>(),
      initialFilter: CategoryFilter(
        type: widget.initialType ?? CategoryType.expense,
      ),
    );
    _cubit.load(includeInactive: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cubit.close();
    super.dispose();
  }

  CategoryType get _selectedType =>
      _cubit.filter.type ?? widget.initialType ?? CategoryType.expense;

  Future<void> _openAddCategory({Category? parent}) async {
    final query = parent != null
        ? 'type=${parent.type.dbValue}&parentId=${parent.id}&lockType=true'
        : 'type=${_selectedType.dbValue}';
    await context.push<String>('${AppRoutes.categoryNew}?$query');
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
    _cubit.applyFilter(CategoryFilter(type: _selectedType));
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
        appBar: AppBar(title: const Text(CategoryStrings.categories)),
        bottomNavigationBar: SafeArea(
          minimum: EdgeInsets.fromLTRB(
            AppDim.m,
            AppDim.xs,
            AppDim.m,
            AppDim.m,
          ),
          child: AppButton.filled(
            key: const ValueKey('category-add-button'),
            label: CategoryStrings.addCategory,
            icon: Icons.add_rounded,
            onPressed: _openAddCategory,
          ),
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
            final loaded = state as CategoryLoaded;
            return RefreshIndicator(
              onRefresh: _cubit.refresh,
              child: _buildLoaded(context, loaded),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, CategoryLoaded state) {
    final filter = state.filter;
    final trees = state.visibleTrees;
    final query = filter.query.trim();
    final hasCustom = state.categories.any(
      (category) =>
          category.type == _selectedType && !category.isDefault,
    );

    return ListView(
      clipBehavior: Clip.none,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: AppInsets.allM,
      children: [
        CategoryTypeChips(
          keyPrefix: 'category-list-type',
          selected: _selectedType,
          onChanged: (type) {
            _cubit.setTypeFilter(type);
            setState(() {});
          },
        ),
        AppGap.vM,
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: AppTextField(
                controller: _searchController,
                hintText: CategoryStrings.searchCategoriesHint,
                prefixIcon: Icons.search_rounded,
                border: AppTextField.borderless,
                focusedBorder: AppTextField.focusBorder(context),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : Icons.close_rounded,
                onSuffixTap: _clearSearch,
                onChanged: (value) {
                  _cubit.setSearchQuery(value);
                  setState(() {});
                },
              ),
            ),
            AppGap.hS,
            AppFieldActionButton(
              key: const ValueKey('category-filter-button'),
              icon: Icons.tune_rounded,
              tooltip: CategoryStrings.filters,
              badgeCount: _refinedFilterCount(filter),
              onPressed: _openFilters,
            ),
          ],
        ),
        AppGap.vM,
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
                    key: const ValueKey('category-clear-search'),
                    label: CategoryStrings.clearSearch,
                    fullWidth: false,
                    onPressed: _clearSearch,
                  )
                else if (filter.hasRefinedFilters)
                  AppButton.outlined(
                    key: const ValueKey('category-clear-filters'),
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
                key: const ValueKey('category-no-custom'),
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
