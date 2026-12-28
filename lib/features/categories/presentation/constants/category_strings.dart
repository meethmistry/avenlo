/// Copy specific to category selection and validation.
abstract class CategoryStrings {
  static const selectCategory = 'Select category';

  static const noCategoriesForType = 'No categories available for this type.';

  static const categoryRequired = 'Please select a category';

  static const category = 'Category';

  // Errors
  static const genericError = 'Something went wrong. Please try again.';

  static const categoryNotFound = 'Category not found.';

  static const nameRequired = 'Category name is required.';

  static const duplicateName =
      'A category with this name already exists at this level.';

  static const parentNotFound = 'The selected parent category no longer exists.';

  static const selfParent =
      'A category cannot be its own parent.';

  static const parentMustBeMain =
      'A subcategory must belong to a main category.';

  static const maxTwoLevels =
      'Categories can only have two levels.';

  static const categoryWithChildrenCannotMove =
      'A category with subcategories cannot be moved under another category.';

  static const parentTypeMismatch =
      'Parent and subcategory must have the same type.';

  static const cannotChangeTypeUsed =
      'Cannot change the category type while it is used by transactions, '
      'recurring transactions, or budgets.';

  static const cannotChangeTypeWithChildren =
      'Cannot change the category type while it has subcategories.';

  static const cannotDeleteDefault =
      'Default categories cannot be deleted. You can deactivate them instead.';

  static const cannotDeleteUsed =
      'This category is used by transactions, recurring transactions, or '
      'budgets. Deactivate it instead.';

  static const cannotDeleteWithChildren =
      'Delete or move its subcategories before deleting this category.';

  static String activeNameClash(String name) =>
      'An active category named "$name" already exists at this level.';
}
