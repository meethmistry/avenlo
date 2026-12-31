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

import '../../data/models/category_exceptions.dart';
import '../../data/models/category_model.dart';
import '../constants/category_strings.dart';
import 'category_actions_menu.dart';

/// Inline card for one subcategory shown on its main category details screen.
///
/// Mirrors the main category card: icon, title, meta/status subtitle and an
/// overflow actions menu. Tapping the card opens the edit dialog; only actions
/// currently allowed for the subcategory are exposed in the menu.
class CategorySubcategoryCard extends StatelessWidget {
  const CategorySubcategoryCard({
    super.key,
    required this.category,
    required this.parentInactive,
    required this.canDelete,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
    this.usage,
  });

  final Category category;
  final bool parentInactive;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;
  final CategoryUsageInfo? usage;

  List<CategoryTileAction> get _actions => [
    CategoryTileAction.edit,
    if (!parentInactive) CategoryTileAction.toggleActive,
    if (canDelete) CategoryTileAction.delete,
  ];

  void _handleAction(CategoryTileAction action) {
    switch (action) {
      case CategoryTileAction.edit:
        onEdit();
      case CategoryTileAction.toggleActive:
        onToggleActive();
      case CategoryTileAction.delete:
        onDelete();
      case CategoryTileAction.addSubcategory:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isInactive = !category.isActive || parentInactive;
    final color = isInactive
        ? c.walletInactiveIcon
        : categoryColorFor(category, isDark: c.isDark);
    final background = isInactive
        ? c.walletInactiveTile
        : c.walletIconTint(color);
    final nameColor = isInactive ? c.walletInactiveTextPrimary : c.textPrimary;

    return AppCard(
      key: ValueKey('category-subcategory-card-${category.id}'),
      padding: EdgeInsets.zero,
      color: c.walletCard,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      boxShadow: c.walletCardShadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('category-subcategory-row-${category.id}'),
        onTap: onEdit,
        child: Padding(
          padding: AppInsets.allM,
          child: AppListTileContent(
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
            subtitle: _SubcategoryMetaLine(
              category: category,
              isInactive: isInactive,
              parentInactive: parentInactive,
              usage: usage,
            ),
            trailing: CategoryActionsMenu(
              key: ValueKey('category-subcategory-menu-${category.id}'),
              category: category,
              actions: _actions,
              onSelected: _handleAction,
              dense: true,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubcategoryMetaLine extends StatelessWidget {
  const _SubcategoryMetaLine({
    required this.category,
    required this.isInactive,
    required this.parentInactive,
    this.usage,
  });

  final Category category;
  final bool isInactive;
  final bool parentInactive;
  final CategoryUsageInfo? usage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final metaStyle = AppTextStyle.xxs.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightCompact,
    );
    final hasUsage = usage != null && usage!.transactionCount > 0;

    return Wrap(
      spacing: AppDim.s,
      runSpacing: AppDim.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CategoryStrings.sourceLabel(category.isDefault),
              maxLines: 1,
              style: metaStyle,
            ),
            AppGap.hS,
            _StatusIndicator(isInactive: isInactive),
          ],
        ),
        if (hasUsage)
          Text(
            CategoryStrings.usedInTransactions(usage!.transactionCount),
            maxLines: 1,
            style: metaStyle,
          ),
        if (parentInactive)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: AppDim.miniIconSize,
                color: c.warning,
              ),
              AppGap.hXS,
              Text(
                CategoryStrings.parentIsInactive,
                maxLines: 1,
                style: metaStyle.copyWith(
                  color: c.warning,
                  fontWeight: AppTextStyle.weightSemiBold,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.isInactive});

  final bool isInactive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (isInactive) {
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

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppDim.xs15,
          height: AppDim.xs15,
          decoration: BoxDecoration(color: c.success, shape: BoxShape.circle),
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
    );
  }
}
