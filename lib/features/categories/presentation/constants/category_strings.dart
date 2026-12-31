import 'package:avenlo/core/constants/app_strings.dart';

/// Copy specific to category management, selection and validation.
abstract class CategoryStrings {
  static const selectCategory = 'Select category';

  static const subcategory = 'Subcategory';

  static const selectSubcategory = 'Select subcategory';

  static const selectCategoryFirst = 'Select category first';

  static const noCategoriesForType = 'No categories available for this type.';

  static const noSubcategoriesForCategory =
      'No subcategories available for this category.';

  static const categoryRequired = 'Please select a category';

  static const category = 'Category';

  // Pages
  static const categories = 'Categories';

  static const categoryDetails = 'Category details';

  static const addCategory = 'Add category';

  static const editCategory = 'Edit category';

  static const addExpenseCategory = 'Add expense category';

  static const addIncomeCategory = 'Add income category';

  static const editExpenseCategory = 'Edit expense category';

  static const editIncomeCategory = 'Edit income category';

  static const categoryActions = 'Category actions';

  static const searchCategoriesHint = 'Search categories';

  static const filters = 'Filters';

  static const reset = 'Reset';

  static const statusFilter = 'Status';

  static const sourceFilter = 'Source';

  static const filterDefault = 'Default';

  static const filterCustom = 'Custom';

  static const noCategoriesFound = 'No categories found';

  static const clearSearch = 'Clear search';

  static const clearFilters = 'Clear filters';

  static const noMatchingCategories = 'No categories match your filters';

  static const noCustomCategories = 'No custom categories yet';

  static const noSubcategories = 'No subcategories yet';

  static const categoryName = 'Category name';

  static const categoryNameHint = 'e.g. Pet care';

  static const parentCategory = 'Parent category';

  static const parentNone = 'None (main category)';

  static const parentLockedWithChildren =
      'Parent cannot be changed while this category has subcategories.';

  static const categoryDescriptionHint = 'Notes about this category';

  static const icon = 'Icon';

  static const color = 'Color';

  static const selectIcon = 'Select icon';

  static const selectColor = 'Select color';

  static const defaultOption = 'Default';

  static const defaultCategoryIconHelp =
      'Default uses a generic category icon.';

  static const addSubcategory = 'Add subcategory';

  static const editSubcategory = 'Edit subcategory';

  static const activateCategory = 'Activate category';

  static const activate = 'Activate';

  static const deactivate = 'Deactivate';

  static const subcategories = 'Subcategories';

  static const parentIsInactive = 'Parent is inactive';

  static String sourceLabel(bool isDefault) =>
      isDefault ? filterDefault : filterCustom;

  static String typeTabLabel(String label, int count) =>
      '$label${AppStrings.metaSeparator}$count';

  static String categoryMeta(int subcategoryCount, {required bool isDefault}) {
    final source = sourceLabel(isDefault);
    if (subcategoryCount == 0) {
      return 'Main category${AppStrings.metaSeparator}$source';
    }
    final label = subcategoryCount == 1 ? 'subcategory' : 'subcategories';
    return '$subcategoryCount $label${AppStrings.metaSeparator}$source';
  }

  static String usedInTransactions(int count) =>
      'Used in $count ${count == 1 ? 'transaction' : 'transactions'}';

  // Dialogs
  static String deleteCategoryTitle(String name) => 'Delete “$name”?';

  static const deleteCategoryBody = 'This can’t be undone.';

  static String deactivateCategoryTitle(String name) => 'Deactivate “$name”?';

  static const deactivateCategoryBody =
      'It won’t show for new transactions. Old records stay the same.';

  static const deactivateCategoryParentBody =
      'Its subcategories will be hidden too.';

  static String activateCategoryTitle(String name) => 'Activate “$name”?';

  static const activateCategoryBody =
      'It will show again for new transactions.';

  // Success feedback
  static String categoryActivated(String name) => '$name activated';

  static String categoryDeactivated(String name) => '$name deactivated';

  static String categoryDeleted(String name) => '$name deleted';

  // Errors
  static const genericError = 'Something went wrong. Please try again.';

  static const categoryNotFound = 'Category not found.';

  static const nameRequired = 'Category name is required.';

  static const nameTooLong = 'Category name cannot exceed 40 characters.';

  static const descriptionTooLong = 'Description cannot exceed 60 characters.';

  static const couldNotSaveCategory = 'Could not save category.';

  static const couldNotDeleteCategory = 'Could not delete category.';

  static const couldNotUpdateCategoryStatus =
      'Could not update category status.';

  static const duplicateName =
      'A category with this name already exists at this level.';

  static const parentNotFound =
      'The selected parent category no longer exists.';

  static const selfParent = 'A category cannot be its own parent.';

  static const parentMustBeMain =
      'A subcategory must belong to a main category.';

  static const maxTwoLevels = 'Categories can only have two levels.';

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
