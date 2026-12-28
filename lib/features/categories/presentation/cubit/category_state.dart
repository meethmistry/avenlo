import '../../data/models/category_model.dart';
import '../../data/models/category_query.dart';

sealed class CategoryState {
  const CategoryState();
}

final class CategoryInitial extends CategoryState {
  const CategoryInitial();
}

final class CategoryLoading extends CategoryState {
  const CategoryLoading();
}

final class CategoryLoaded extends CategoryState {
  const CategoryLoaded(
    this.categories, {
    this.filter = const CategoryFilter(),
    this.usedCategoryIds = const <String>{},
  });

  final List<Category> categories;
  final CategoryFilter filter;
  final Set<String> usedCategoryIds;

  List<CategoryTree> get visibleTrees => filter.applyTree(categories);

  bool isUsed(String id) => usedCategoryIds.contains(id);

  Category? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  List<Category> childrenOf(String parentId) => categories
      .where((category) => category.parentId == parentId)
      .toList(growable: false);

  CategoryLoaded copyWith({
    List<Category>? categories,
    CategoryFilter? filter,
    Set<String>? usedCategoryIds,
  }) => CategoryLoaded(
    categories ?? this.categories,
    filter: filter ?? this.filter,
    usedCategoryIds: usedCategoryIds ?? this.usedCategoryIds,
  );
}

final class CategoryError extends CategoryState {
  const CategoryError(this.message);

  final String message;
}
