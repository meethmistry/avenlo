import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';

class CategoryValidationException implements Exception {
  const CategoryValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CategoryNotFoundException implements Exception {
  const CategoryNotFoundException(this.categoryId);

  final String categoryId;

  String get message => CategoryStrings.categoryNotFound;

  @override
  String toString() => message;
}

enum CategoryDeletionBlockReason { defaultCategory, hasChildren, inUse }

class CategoryUsageInfo {
  const CategoryUsageInfo({
    required this.transactionCount,
    required this.recurringCount,
    required this.budgetCount,
    required this.childCount,
  });

  /// Includes soft-deleted transactions so restorable history is never lost.
  final int transactionCount;
  final int recurringCount;
  final int budgetCount;
  final int childCount;

  bool get isUsed =>
      transactionCount > 0 || recurringCount > 0 || budgetCount > 0;
}

class CategoryDeletionNotAllowedException implements Exception {
  const CategoryDeletionNotAllowedException({
    required this.reason,
    required this.usage,
    this.categoryName,
  });

  final CategoryDeletionBlockReason reason;
  final CategoryUsageInfo usage;
  final String? categoryName;

  String get message => switch (reason) {
    CategoryDeletionBlockReason.defaultCategory =>
      CategoryStrings.cannotDeleteDefault,
    CategoryDeletionBlockReason.hasChildren =>
      CategoryStrings.cannotDeleteWithChildren,
    CategoryDeletionBlockReason.inUse => CategoryStrings.cannotDeleteUsed,
  };

  @override
  String toString() => message;
}
