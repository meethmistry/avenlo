import 'package:flutter/foundation.dart' show immutable;

import 'category_model.dart';

enum CategoryStatusFilter { all, active, inactive }

enum CategorySourceFilter { all, defaultOnly, custom }

/// A main category together with its total subcategory count.
/// [totalSubcategoryCount] always reflects all subcategories of the main
/// category, even when some are hidden by filters or search.
@immutable
class CategoryTree {
  const CategoryTree({required this.main, required this.totalSubcategoryCount});

  final Category main;
  final int totalSubcategoryCount;
}

/// Pure category search/filter rules for the Categories page.
@immutable
class CategoryFilter {
  const CategoryFilter({
    this.query = '',
    this.status = CategoryStatusFilter.all,
    this.source = CategorySourceFilter.all,
    this.type,
  });

  final String query;
  final CategoryStatusFilter status;
  final CategorySourceFilter source;
  final CategoryType? type;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      status != CategoryStatusFilter.all ||
      source != CategorySourceFilter.all;

  bool get hasRefinedFilters =>
      status != CategoryStatusFilter.all || source != CategorySourceFilter.all;

  bool _matchesStatus(Category category) {
    return switch (status) {
      CategoryStatusFilter.all => true,
      CategoryStatusFilter.active => category.isActive,
      CategoryStatusFilter.inactive => !category.isActive,
    };
  }

  bool _matchesSource(Category category) {
    return switch (source) {
      CategorySourceFilter.all => true,
      CategorySourceFilter.defaultOnly => category.isDefault,
      CategorySourceFilter.custom => !category.isDefault,
    };
  }

  bool _matchesRow(Category category) =>
      _matchesSource(category) && _matchesStatus(category);

  /// Applies search, status, source and type filters to main categories only.
  ///
  /// Subcategories are not listed on the Categories page, so they are never
  /// searched or returned. [CategoryTree.totalSubcategoryCount] still includes
  /// every subcategory belonging to the main category.
  List<CategoryTree> applyTree(List<Category> all) {
    final childCountByParent = <String, int>{};
    for (final category in all) {
      final parentId = category.parentId;
      if (parentId != null) {
        childCountByParent[parentId] = (childCountByParent[parentId] ?? 0) + 1;
      }
    }

    final q = query.trim().toLowerCase();
    final hasQuery = q.isNotEmpty;
    final result = <CategoryTree>[];

    for (final category in all) {
      if (category.parentId != null) continue;
      if (type != null && category.type != type) continue;
      if (!_matchesRow(category)) continue;
      if (hasQuery && !category.name.toLowerCase().contains(q)) continue;
      result.add(
        CategoryTree(
          main: category,
          totalSubcategoryCount: childCountByParent[category.id] ?? 0,
        ),
      );
    }

    return List<CategoryTree>.unmodifiable(result);
  }

  CategoryFilter copyWith({
    String? query,
    CategoryStatusFilter? status,
    CategorySourceFilter? source,
    CategoryType? type,
  }) => CategoryFilter(
    query: query ?? this.query,
    status: status ?? this.status,
    source: source ?? this.source,
    type: type ?? this.type,
  );
}
