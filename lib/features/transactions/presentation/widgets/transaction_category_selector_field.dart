import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';

/// Transaction form category selector that opens the category picker sheet.
class TransactionCategorySelectorField extends StatelessWidget {
  const TransactionCategorySelectorField({
    super.key,
    required this.category,
    required this.error,
    required this.onTap,
  });

  final Category? category;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final category = this.category;
    final color = category == null
        ? null
        : categoryColorFor(category, isDark: c.isDark);
    return AppSelectField(
      key: const ValueKey('transaction-category-selector'),
      label: CategoryStrings.category,
      errorText: error,
      onTap: onTap,
      trailing: Icon(
        Icons.expand_more_rounded,
        color: c.textSecondary,
        size: AppDim.smallIconSize,
      ),
      child: category == null
          ? Row(
              children: [
                Icon(
                  Icons.category_outlined,
                  color: c.textDisabled,
                  size: AppDim.smallIconSize,
                ),
                AppGap.hS,
                Expanded(
                  child: Text(
                    CategoryStrings.selectCategory,
                    style: context.text.bodyMedium?.copyWith(
                      color: c.textDisabled,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                AppIconBadge(
                  icon: categoryIconFor(category),
                  color: color!,
                  background: c.badgeTint(color),
                  size: AppDim.largeIconSize,
                  borderRadius: AppDim.rM,
                ),
                AppGap.hS,
                Expanded(
                  child: Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.bodyStrong.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
