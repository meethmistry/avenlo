import 'dart:math' as math;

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
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_field_action_button.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

import '../../data/models/category_model.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';

const String _addCategorySentinel = '__avenlo_add_category__';

/// Opens the existing Add Category screen and refreshes the shared category
/// list. Returns the newly created category id, if any.
Future<String?> openNewCategoryPage(
  BuildContext context, {
  required CategoryType type,
}) async {
  final location = Uri(
    path: AppRoutes.categoryNew,
    queryParameters: {'type': type.dbValue},
  ).toString();
  final createdId = await context.push<String>(location);
  if (createdId == null || !context.mounted) return null;
  await context.read<CategoryCubit>().refresh();
  return createdId;
}

/// Opens a category selector bottom sheet with search and quick-add.
///
/// Returns the chosen or newly created category id. When [activeOnly] is true,
/// inactive categories (and subcategories of inactive parents) are hidden
/// unless they are the currently selected category.
Future<String?> pickCategory(
  BuildContext context, {
  required String title,
  required CategoryType type,
  String? selectedCategoryId,
  bool mainOnly = false,
  bool activeOnly = true,
  bool allowAdd = true,
  String? addButtonLabel,
}) async {
  final result = await showAppBottomSheet<String>(
    context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
    ),
    builder: (_) => _CategoryPickerSheet(
      title: title,
      type: type,
      selectedCategoryId: selectedCategoryId,
      mainOnly: mainOnly,
      activeOnly: activeOnly,
      allowAdd: allowAdd,
      addButtonLabel: addButtonLabel,
    ),
  );
  if (result != _addCategorySentinel) return result;
  if (!context.mounted) return null;
  return openNewCategoryPage(context, type: type);
}

class _CategoryPickerSheet extends StatefulWidget {
  const _CategoryPickerSheet({
    required this.title,
    required this.type,
    required this.selectedCategoryId,
    required this.mainOnly,
    required this.activeOnly,
    required this.allowAdd,
    required this.addButtonLabel,
  });

  final String title;
  final CategoryType type;
  final String? selectedCategoryId;
  final bool mainOnly;
  final bool activeOnly;
  final bool allowAdd;
  final String? addButtonLabel;

  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final availableHeight =
        media.size.height - keyboardInset - media.viewPadding.top;
    final maxHeight = math.max(
      0.0,
      math.min(AppSize.hp(AppDim.pickerHeightPercent), availableHeight),
    );
    final addLabel =
        widget.addButtonLabel ??
        (widget.type == CategoryType.income
            ? CategoryStrings.addIncomeCategory
            : CategoryStrings.addExpenseCategory);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: AppInsets.bottomM,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: AppInsets.sheetHeader,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.start,
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: AppInsets.hM,
                  child: Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          key: const ValueKey('category-picker-search'),
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          textInputAction: TextInputAction.search,
                          hintText: CategoryStrings.searchCategoriesHint,
                          prefixIcon: Icons.search_rounded,
                          border: AppTextField.borderless,
                          focusedBorder: AppTextField.focusBorder(context),
                          suffixIcon: _query.isEmpty
                              ? null
                              : Icons.close_rounded,
                          onSuffixTap: _clearSearch,
                        ),
                      ),
                      if (widget.allowAdd) ...[
                        AppGap.hS,
                        AppFieldActionButton(
                          key: const ValueKey('category-picker-add-button'),
                          icon: Icons.add_rounded,
                          tooltip: addLabel,
                          onPressed: () =>
                              Navigator.of(context).pop(_addCategorySentinel),
                        ),
                      ],
                    ],
                  ),
                ),
                AppGap.vS,
                Flexible(
                  child: BlocBuilder<CategoryCubit, CategoryState>(
                    builder: (context, state) {
                      if (state is CategoryLoading ||
                          state is CategoryInitial) {
                        return Padding(
                          padding: AppInsets.allL,
                          child: const AppStateView(
                            type: AppStateViewType.loading,
                            centered: false,
                          ),
                        );
                      }
                      if (state is CategoryError) {
                        return Padding(
                          padding: AppInsets.allL,
                          child: AppStateView(
                            type: AppStateViewType.error,
                            description: state.message,
                            descriptionStyle: context.text.bodyMedium?.copyWith(
                              color: c.error,
                            ),
                            descriptionTextAlign: TextAlign.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                          ),
                        );
                      }
                      final loaded = state as CategoryLoaded;
                      final byId = <String, Category>{
                        for (final category in loaded.categories)
                          category.id: category,
                      };
                      final query = _query.trim().toLowerCase();
                      final categories = loaded.categories
                          .where((category) {
                            if (category.type != widget.type) return false;
                            if (widget.mainOnly && category.parentId != null) {
                              return false;
                            }
                            final parent = category.parentId == null
                                ? null
                                : byId[category.parentId];
                            final active =
                                category.isActive &&
                                (category.parentId == null ||
                                    (parent?.isActive ?? false));
                            if (widget.activeOnly &&
                                !active &&
                                category.id != widget.selectedCategoryId) {
                              return false;
                            }
                            if (query.isNotEmpty &&
                                !category.name.toLowerCase().contains(query)) {
                              return false;
                            }
                            return true;
                          })
                          .toList(growable: false);

                      if (categories.isEmpty) {
                        return ListView(
                          shrinkWrap: true,
                          clipBehavior: Clip.hardEdge,
                          padding: AppInsets.hM,
                          children: [
                            Padding(
                              padding: AppInsets.vL,
                              child: AppStateView(
                                type: AppStateViewType.empty,
                                description: query.isNotEmpty
                                    ? CategoryStrings.noCategoriesFound
                                    : CategoryStrings.noCategoriesForType,
                              ),
                            ),
                          ],
                        );
                      }

                      return ListView(
                        shrinkWrap: true,
                        clipBehavior: Clip.hardEdge,
                        padding: AppInsets.hM,
                        children: [
                          for (final category in categories)
                            Padding(
                              padding: AppInsets.bottomS,
                              child: _CategoryOptionTile(
                                key: ValueKey(
                                  'category-picker-option-${category.id}',
                                ),
                                category: category,
                                subtitle: _subtitleFor(category, byId),
                                selected:
                                    category.id == widget.selectedCategoryId,
                                onTap: () =>
                                    Navigator.of(context).pop(category.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _subtitleFor(Category category, Map<String, Category> byId) {
    final parent = category.parentId == null ? null : byId[category.parentId];
    final parts = <String>[
      if (parent != null) parent.name,
      if (!category.isActive) FinanceStrings.inactive,
    ];
    if (parts.isEmpty) return null;
    return parts.join(AppStrings.metaSeparator);
  }
}

class _CategoryOptionTile extends StatelessWidget {
  const _CategoryOptionTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final Category category;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = categoryColorFor(category, isDark: c.isDark);
    final titleStyle = context.text.bodyLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
      height: AppTextStyle.lineHeightLabel,
    );
    final subtitleStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightLabel,
    );
    return AppCard(
      color: selected ? c.surface : c.surfaceVariant,
      border: Border.all(
        color: selected ? c.primaryText : c.border,
        width: selected ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
      ),
      boxShadow: selected && !c.isDark
          ? [
              BoxShadow(
                color: c.primary.withValues(alpha: AppPalette.alphaTintDark),
                blurRadius: AppDim.m,
                offset: Offset(0, AppDim.xs),
              ),
            ]
          : const [],
      onTap: onTap,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppDim.m,
          vertical: AppDim.spacing12,
        ),
        child: Row(
          children: [
            AppIconBadge(
              icon: categoryIconFor(category),
              color: color,
              background: c.badgeTint(color),
              size: AppDim.largeIconSize,
              borderRadius: AppDim.rL,
            ),
            AppGap.hS,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                ],
              ),
            ),
            if (selected) ...[
              AppGap.hS,
              Icon(
                Icons.check_circle_rounded,
                color: c.primaryText,
                size: AppDim.smallIconSize,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
