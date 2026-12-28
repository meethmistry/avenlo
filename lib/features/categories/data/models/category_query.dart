import 'package:flutter/foundation.dart' show immutable;

import 'category_model.dart';

enum CategoryStatusFilter { all, active, inactive }

enum CategorySourceFilter { all, defaultOnly, custom }

/// A main category together with the subcategories visible for the current
/// filter. [totalSubcategoryCount] always reflects all subcategories of the
/// main category, even when some are hidden by filters or search.
@immutable
class CategoryTree {
  const CategoryTree({
    required this.main,
    required this.children,
    required this.totalSubcategoryCount,
  });

  final Category main;
  final List<Category> children;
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

  bool _matchesStatus(Category category, {required bool effectiveActive}) {
    return switch (status) {
      CategoryStatusFilter.all => true,
      CategoryStatusFilter.active => effectiveActive,
      CategoryStatusFilter.inactive => !effectiveActive,
    };
  }

  bool _matchesSource(Category category) {
    return switch (source) {
      CategorySourceFilter.all => true,
      CategorySourceFilter.defaultOnly => category.isDefault,
      CategorySourceFilter.custom => !category.isDefault,
    };
  }

  bool _matchesRow(
    Category category, {
    required bool effectiveActive,
  }) {
    return _matchesSource(category) &&
        _matchesStatus(category, effectiveActive: effectiveActive);
  }

  /// Applies search, status and source filters while keeping the main category
  /// as the visual container for any matching subcategory.
  ///
  /// Search matches both main category and subcategory names. A subcategory
  /// under an inactive parent is treated as effectively inactive because it is
  /// hidden from pickers while its parent is inactive.
  List<CategoryTree> applyTree(List<Category> all) {
    final mains = <Category>[];
    final childrenByParent = <String, List<Category>>{};
    for (final category in all) {
      final parentId = category.parentId;
      if (parentId == null) {
        mains.add(category);
      } else {
        childrenByParent.putIfAbsent(parentId, () => []).add(category);
      }
    }

    final q = query.trim().toLowerCase();
    final hasQuery = q.isNotEmpty;
    final result = <CategoryTree>[];

    for (final main in mains) {
      if (type != null && main.type != type) continue;
      final allChildren = childrenByParent[main.id] ?? const <Category>[];
      final mainMatches = _matchesRow(main, effectiveActive: main.isActive);
      final mainNameMatches = !hasQuery || main.name.toLowerCase().contains(q);

      final filteredChildren = <Category>[];
      for (final child in allChildren) {
        final effectiveActive = child.isActive && main.isActive;
        if (!_matchesRow(child, effectiveActive: effectiveActive)) continue;
        filteredChildren.add(child);
      }

      final matchingChildren = !hasQuery
          ? filteredChildren
          : filteredChildren
                .where((child) => child.name.toLowerCase().contains(q))
                .toList(growable: false);

      if (!hasQuery) {
        if (!mainMatches && filteredChildren.isEmpty) continue;
        result.add(
          CategoryTree(
            main: main,
            children: filteredChildren,
            totalSubcategoryCount: allChildren.length,
          ),
        );
        continue;
      }

      if (mainMatches && mainNameMatches) {
        result.add(
          CategoryTree(
            main: main,
            children: filteredChildren,
            totalSubcategoryCount: allChildren.length,
          ),
        );
        continue;
      }

      if (matchingChildren.isNotEmpty) {
        result.add(
          CategoryTree(
            main: main,
            children: matchingChildren,
            totalSubcategoryCount: allChildren.length,
          ),
        );
      }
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
