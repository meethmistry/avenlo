import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_list_tile_content.dart';

import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

import '../../data/models/category_model.dart';
import '../../data/models/category_query.dart';
import '../constants/category_strings.dart';
import 'category_actions_menu.dart';

/// Card for one main category on the Categories page.
///
/// Subcategories are managed from the category details screen and are not
/// shown inside this card.
class CategoryListTile extends StatelessWidget {
  const CategoryListTile({
    super.key,
    required this.tree,
    required this.onTap,
    required this.onAction,
    required this.canDelete,
  });

  final CategoryTree tree;
  final ValueChanged<Category> onTap;
  final void Function(Category category, CategoryTileAction action) onAction;
  final bool Function(Category category) canDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final main = tree.main;

    return AppCard(
      key: ValueKey('category-card-${main.id}'),
      padding: EdgeInsets.zero,
      color: c.walletCard,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      boxShadow: c.walletCardShadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('category-row-${main.id}'),
        onTap: () => onTap(main),
        child: Padding(
          padding: AppInsets.allM,
          child: _CategoryRowContent(
            category: main,
            meta: CategoryStrings.categoryMeta(
              tree.totalSubcategoryCount,
              isDefault: main.isDefault,
            ),
            actions: _actionsFor(main),
            onAction: (action) => onAction(main, action),
          ),
        ),
      ),
    );
  }

  List<CategoryTileAction> _actionsFor(Category category) => [
    CategoryTileAction.edit,
    if (category.parentId == null && category.isActive)
      CategoryTileAction.addSubcategory,
    CategoryTileAction.toggleActive,
    if (canDelete(category)) CategoryTileAction.delete,
  ];
}

class _CategoryRowContent extends StatelessWidget {
  const _CategoryRowContent({
    required this.category,
    this.meta,
    required this.actions,
    required this.onAction,
  });

  final Category category;
  final String? meta;
  final List<CategoryTileAction> actions;
  final ValueChanged<CategoryTileAction> onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isInactive = !category.isActive;
    final color = isInactive
        ? c.walletInactiveIcon
        : categoryColorFor(category, isDark: c.isDark);
    final background = isInactive
        ? c.walletInactiveTile
        : c.walletIconTint(color);
    final nameColor = isInactive ? c.walletInactiveTextPrimary : c.textPrimary;

    return AppListTileContent(
      leading: AppIconBadge(
        icon: categoryIconFor(category),
        color: color,
        background: background,
        size: AppDim.cardIconSize,
        borderRadius: AppDim.rM,
      ),
      title: category.name,
      titleStyle: AppTextStyle.s.copyWith(
        fontWeight: AppTextStyle.weightMedium,
        height: AppTextStyle.lineHeightSnug,
        color: nameColor,
      ),
      subtitle: meta != null
          ? _MetaLine(meta: meta!, isInactive: isInactive)
          : isInactive
          ? const _InactivePill()
          : null,
      trailing: actions.isEmpty
          ? null
          : CategoryActionsMenu(
              category: category,
              actions: actions,
              onSelected: onAction,
              dense: true,
            ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.meta, required this.isInactive});

  final String meta;
  final bool isInactive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final metaStyle = AppTextStyle.xxs.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightCompact,
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(meta, maxLines: 1, style: metaStyle),
          AppGap.hS,
          if (isInactive)
            const _InactivePill()
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppDim.xs15,
                  height: AppDim.xs15,
                  decoration: BoxDecoration(
                    color: c.success,
                    shape: BoxShape.circle,
                  ),
                ),
                AppGap.hXS,
                Text(
                  FinanceStrings.active,
                  maxLines: 1,
                  style: AppTextStyle.xxs.copyWith(
                    color: c.success,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _InactivePill extends StatelessWidget {
  const _InactivePill();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDim.xs15,
        vertical: AppDim.xxs,
      ),
      decoration: BoxDecoration(
        color: c.walletInactivePillBackground,
        borderRadius: BorderRadius.circular(AppDim.rFull),
      ),
      child: Text(
        FinanceStrings.inactive,
        maxLines: 1,
        style: AppTextStyle.xxs.copyWith(
          color: c.walletInactivePillText,
          fontWeight: AppTextStyle.weightSemiBold,
          height: AppTextStyle.lineHeightTight,
        ),
      ),
    );
  }
}
