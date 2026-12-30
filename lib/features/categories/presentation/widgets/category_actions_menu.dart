import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';

import '../../data/models/category_model.dart';
import '../constants/category_strings.dart';

enum CategoryTileAction { edit, addSubcategory, toggleActive, delete }

/// Overflow menu with the actions available for a [Category].
///
/// Reused by category list cards, category details app bars and subcategory
/// rows. Callers pass only the actions currently allowed for that category.
class CategoryActionsMenu extends StatelessWidget {
  const CategoryActionsMenu({
    super.key,
    required this.category,
    required this.actions,
    required this.onSelected,
    this.dense = false,
  });

  final Category category;
  final List<CategoryTileAction> actions;
  final ValueChanged<CategoryTileAction> onSelected;

  /// Compact trigger used inside category list cards.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppTooltip(
      message: CategoryStrings.categoryActions,
      child: PopupMenuButton<CategoryTileAction>(
        // PopupMenuButton's own Material tooltip is disabled so the shared
        // AppTooltip controls the styling and placement.
        tooltip: '',
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_vert_rounded,
          size: dense ? AppDim.smallIconSize : AppDim.mediumIconSize,
          color: c.iconPrimary,
        ),
        style: dense
            ? IconButton.styleFrom(
                minimumSize: Size.square(AppDim.mediumIconButtonSize),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              )
            : null,
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem<CategoryTileAction>(
              key: ValueKey('category-action-${action.name}'),
              value: action,
              child: Text(_labelFor(action)),
            ),
        ],
      ),
    );
  }

  String _labelFor(CategoryTileAction action) => switch (action) {
    CategoryTileAction.edit => AppStrings.edit,
    CategoryTileAction.addSubcategory => CategoryStrings.addSubcategory,
    CategoryTileAction.toggleActive =>
      category.isActive ? CategoryStrings.deactivate : CategoryStrings.activate,
    CategoryTileAction.delete => AppStrings.delete,
  };
}
