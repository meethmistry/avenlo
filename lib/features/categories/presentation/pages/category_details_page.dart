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
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';

import '../../data/models/category_exceptions.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';
import '../widgets/category_actions_menu.dart';
import '../widgets/category_details_card.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/category_form_dialog.dart';
import '../widgets/category_subcategory_card.dart';

/// Full-screen main category details with its own [CategoryCubit].
///
/// Subcategories never open a separate details screen; they are rendered as
/// inline cards with their own edit, delete and active-state actions.
class CategoryDetailsPage extends StatefulWidget {
  const CategoryDetailsPage({super.key, required this.categoryId});

  final String categoryId;

  @override
  State<CategoryDetailsPage> createState() => _CategoryDetailsPageState();
}

class _CategoryDetailsPageState extends State<CategoryDetailsPage> {
  late final CategoryCubit _cubit;
  late String _categoryId;
  CategoryUsageInfo? _usage;
  Map<String, CategoryUsageInfo> _childUsage = const {};

  @override
  void initState() {
    super.initState();
    _categoryId = widget.categoryId;
    _cubit = CategoryCubit(context.read<CategoryRepository>());
    _loadInitial();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    await _cubit.load(includeInactive: true);
    if (!mounted) return;
    if (_resolveMainCategoryId()) {
      setState(() {});
    }
    await _loadUsage();
  }

  /// A subcategory route always resolves to its main category so the app never
  /// shows a dedicated full screen for a subcategory.
  bool _resolveMainCategoryId() {
    final state = _cubit.state;
    if (state is! CategoryLoaded) return false;
    final requested = state.categoryById(_categoryId);
    final parentId = requested?.parentId;
    if (parentId == null) return false;
    final parent = state.categoryById(parentId);
    if (parent == null || parent.id == _categoryId) return false;
    _categoryId = parent.id;
    return true;
  }

  Future<void> _loadUsage() async {
    try {
      final mainUsage = await _cubit.usageInfo(_categoryId);
      final state = _cubit.state;
      final children = state is CategoryLoaded
          ? state.childrenOf(_categoryId)
          : const <Category>[];
      final childUsages = <String, CategoryUsageInfo>{};
      for (final child in children) {
        try {
          childUsages[child.id] = await _cubit.usageInfo(child.id);
        } catch (_) {
          // Usage is only a display summary; repository rules still apply.
        }
      }
      if (!mounted) return;
      setState(() {
        _usage = mainUsage;
        _childUsage = childUsages;
      });
    } catch (_) {
      // Usage is only a display summary; repository still enforces the rules.
    }
  }

  Future<void> _refreshAll() async {
    await _cubit.refresh();
    if (!mounted) return;
    if (_resolveMainCategoryId()) {
      setState(() {});
    }
    await _loadUsage();
  }

  Future<void> _openEdit(Category category) async {
    final updatedId = await showCategoryFormDialog(
      context,
      type: category.type,
      category: category,
    );
    if (!mounted || updatedId == null) return;
    await _refreshAll();
  }

  Future<void> _openAddSubcategory(Category parent) async {
    final createdId = await showCategoryFormDialog(
      context,
      type: parent.type,
      parent: parent,
    );
    if (!mounted || createdId == null) return;
    await _refreshAll();
  }

  Future<void> _openEditSubcategory(
    Category parent,
    Category subcategory,
  ) async {
    final updatedId = await showCategoryFormDialog(
      context,
      type: parent.type,
      parent: parent,
      category: subcategory,
    );
    if (!mounted || updatedId == null) return;
    await _refreshAll();
  }

  Future<void> _toggleActive(
    Category category, {
    required bool hasChildren,
  }) async {
    await confirmAndSetCategoryActive(
      context,
      category,
      cubit: _cubit,
      isActive: !category.isActive,
      hasChildren: hasChildren,
    );
    if (!mounted) return;
    await _refreshAll();
  }

  Future<void> _deleteCategory(Category category) async {
    final outcome = await confirmAndDeleteCategory(
      context,
      category,
      cubit: _cubit,
    );
    if (!mounted) return;
    if (outcome == CategoryDeleteOutcome.deleted) {
      if (category.id == _categoryId) {
        context.pop(true);
        return;
      }
      await _refreshAll();
      return;
    }
    await _refreshAll();
  }

  Future<void> _onAction(
    Category category,
    CategoryLoaded loaded,
    CategoryTileAction action,
  ) async {
    switch (action) {
      case CategoryTileAction.edit:
        await _openEdit(category);
      case CategoryTileAction.addSubcategory:
        await _openAddSubcategory(category);
      case CategoryTileAction.toggleActive:
        await _toggleActive(
          category,
          hasChildren: loaded.childrenOf(category.id).isNotEmpty,
        );
      case CategoryTileAction.delete:
        await _deleteCategory(category);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CategoryCubit>.value(
      value: _cubit,
      child: BlocBuilder<CategoryCubit, CategoryState>(
        builder: (context, state) {
          final loaded = state is CategoryLoaded ? state : null;
          final category = loaded?.categoryById(_categoryId);
          final children = loaded == null
              ? const <Category>[]
              : loaded.childrenOf(_categoryId);
          final canDelete =
              loaded != null &&
              category != null &&
              !category.isDefault &&
              children.isEmpty &&
              !loaded.isUsed(category.id);

          return Scaffold(
            appBar: AppBar(
              title: const Text(CategoryStrings.categoryDetails),
              actions: [
                if (category != null) ...[
                  AppTooltip(
                    message: CategoryStrings.editCategory,
                    child: IconButton(
                      key: const ValueKey('category-edit-button'),
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openEdit(category),
                    ),
                  ),
                  ..._appBarActions(category, loaded, canDelete: canDelete),
                ],
              ],
            ),
            body: _buildBody(context, state, loaded, category, children),
          );
        },
      ),
    );
  }

  List<Widget> _appBarActions(
    Category category,
    CategoryLoaded? loaded, {
    required bool canDelete,
  }) {
    if (loaded == null) return const [];
    final actions = <CategoryTileAction>[
      if (category.isActive) CategoryTileAction.toggleActive,
      if (canDelete) CategoryTileAction.delete,
    ];
    if (actions.length == 1) {
      final action = actions.single;
      return [
        if (action == CategoryTileAction.toggleActive)
          AppTooltip(
            message: CategoryStrings.deactivate,
            child: IconButton(
              key: const ValueKey('category-deactivate-button'),
              icon: const Icon(Icons.power_settings_new_rounded),
              onPressed: () => _onAction(category, loaded, action),
            ),
          )
        else
          AppTooltip(
            message: AppStrings.delete,
            child: IconButton(
              key: const ValueKey('category-delete-button'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _onAction(category, loaded, action),
            ),
          ),
      ];
    }
    if (actions.length > 1) {
      return [
        CategoryActionsMenu(
          key: const ValueKey('category-actions-menu'),
          category: category,
          actions: actions,
          onSelected: (action) => _onAction(category, loaded, action),
        ),
      ];
    }
    return const [];
  }

  Widget _buildBody(
    BuildContext context,
    CategoryState state,
    CategoryLoaded? loaded,
    Category? category,
    List<Category> children,
  ) {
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
            onRetry: _loadInitial,
          ),
        ),
      );
    }
    if (category == null || loaded == null) {
      return Center(
        child: Padding(
          padding: AppInsets.allL,
          child: AppStateView(
            type: AppStateViewType.notFound,
            icon: Icons.search_off_rounded,
            iconSize: AppDim.extraLargeIconSize,
            title: CategoryStrings.categoryNotFound,
            actions: [
              AppButton.outlined(
                label: AppStrings.back,
                fullWidth: false,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.categories);
                  }
                },
              ),
            ],
          ),
        ),
      );
    }

    final c = context.colors;
    final isMain = category.parentId == null;
    final parent = category.parentId == null
        ? null
        : loaded.categoryById(category.parentId!);
    final parentInactive = parent != null && !parent.isActive;
    final description = category.description?.trim() ?? '';

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        clipBehavior: Clip.none,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppInsets.page(context),
        children: [
          CategoryDetailsCard(
            category: category,
            parentInactive: parentInactive,
            onActivate: () =>
                _toggleActive(category, hasChildren: children.isNotEmpty),
            onAddSubcategory: () => _openAddSubcategory(category),
          ),
          if (description.isNotEmpty) ...[
            AppGap.vM,
            AppCard(
              key: const ValueKey('category-description-box'),
              color: c.walletDescriptionBackground,
              borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
              padding: EdgeInsets.all(AppDim.walletDescriptionPadding),
              child: Text(
                description,
                style: AppTextStyle.bodyCompact.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          ],
          AppGap.vM,
          Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: AppDim.smallIconSize,
                color: c.iconSecondary,
              ),
              AppGap.hXS,
              Expanded(
                child: Text(
                  CategoryStrings.usedInTransactions(
                    _usage?.transactionCount ?? 0,
                  ),
                  key: const ValueKey('category-usage-count'),
                  style: AppTextStyle.bodyCompact.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (isMain) ...[
            AppGap.vL,
            const AppSectionLabel(CategoryStrings.subcategories),
            AppGap.vS,
            if (children.isEmpty)
              Text(
                CategoryStrings.noSubcategories,
                style: context.text.bodySmall?.copyWith(color: c.textSecondary),
              )
            else
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: AppDim.cardGap),
                Builder(
                  builder: (context) {
                    final child = children[i];
                    return CategorySubcategoryCard(
                      category: child,
                      parentInactive: !category.isActive,
                      usage: _childUsage[child.id],
                      canDelete:
                          !child.isDefault &&
                          loaded.childrenOf(child.id).isEmpty &&
                          !loaded.isUsed(child.id),
                      onEdit: () => _openEditSubcategory(category, child),
                      onToggleActive: () =>
                          _toggleActive(child, hasChildren: false),
                      onDelete: () => _deleteCategory(child),
                    );
                  },
                ),
              ],
          ],
        ],
      ),
    );
  }
}
