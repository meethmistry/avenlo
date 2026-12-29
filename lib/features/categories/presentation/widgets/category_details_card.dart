import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

import '../../data/models/category_model.dart';
import '../constants/category_strings.dart';

/// Colored (or grey when inactive) header card for the category details page.
class CategoryDetailsCard extends StatelessWidget {
  const CategoryDetailsCard({
    super.key,
    required this.category,
    required this.parentInactive,
    required this.onActivate,
    required this.onAddSubcategory,
  });

  final Category category;
  final bool parentInactive;
  final VoidCallback onActivate;
  final VoidCallback onAddSubcategory;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    final muted = white.withValues(alpha: AppPalette.alphaOnGradientMuted);
    final gradient = categoryGradientFor(
      category,
      isDark: c.isDark,
      inactive: !category.isActive,
    );
    final isMain = category.parentId == null;

    return AppCard(
      key: const ValueKey('category-details-card'),
      padding: EdgeInsets.zero,
      color: c.walletCard,
      borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
      boxShadow: c.walletCardShadow,
      clipBehavior: Clip.antiAlias,
      child: Container(
        key: const ValueKey('category-details-header'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [gradient.start, gradient.end],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              top: -AppDim.walletHeaderCircleSize / 2,
              right: -AppDim.walletHeaderCircleSize / 2,
              child: IgnorePointer(
                child: Container(
                  width: AppDim.walletHeaderCircleSize,
                  height: AppDim.walletHeaderCircleSize,
                  decoration: BoxDecoration(
                    color: white.withValues(
                      alpha: AppPalette.alphaWalletHeaderCircle,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            Padding(
              padding: AppInsets.allM,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIconBadge(
                        icon: categoryIconFor(category),
                        color: white,
                        background: white.withValues(
                          alpha: AppPalette.alphaWalletHeaderTile,
                        ),
                        size: AppDim.extraLargeBadgeSize,
                        iconSize: AppDim.compactIconSize,
                        borderRadius: AppDim.rM,
                      ),
                      AppGap.hS,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              key: const ValueKey('category-header-name'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.s.copyWith(
                                color: white,
                                fontWeight: AppTextStyle.weightBold,
                                height: AppTextStyle.lineHeightSnug,
                              ),
                            ),
                            AppGap.vXXS,
                            Text(
                              category.type == CategoryType.income
                                  ? AppStrings.income
                                  : AppStrings.expense,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.xxs.copyWith(
                                color: muted,
                                height: AppTextStyle.lineHeightCompact,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppGap.vS,
                  Wrap(
                    spacing: AppDim.s,
                    runSpacing: AppDim.xs,
                    children: [
                      _CategoryHeaderPill(
                        icon: Icons.circle,
                        iconSize: AppDim.xs15,
                        label: category.isActive
                            ? FinanceStrings.active
                            : FinanceStrings.inactive,
                      ),
                      _CategoryHeaderPill(
                        icon: category.isDefault
                            ? Icons.star_rounded
                            : Icons.person_rounded,
                        iconSize: AppDim.miniIconSize,
                        label: CategoryStrings.sourceLabel(category.isDefault),
                      ),
                      if (parentInactive)
                        _CategoryHeaderPill(
                          icon: Icons.info_outline_rounded,
                          iconSize: AppDim.miniIconSize,
                          label: CategoryStrings.parentIsInactive,
                        ),
                    ],
                  ),
                  if (!category.isActive) ...[
                    SizedBox(height: AppDim.walletActionsTopGap),
                    _CardActionButton(
                      key: const ValueKey('category-activate-button'),
                      icon: Icons.power_settings_new_rounded,
                      label: CategoryStrings.activateCategory,
                      onPressed: onActivate,
                    ),
                  ] else if (isMain && !parentInactive) ...[
                    SizedBox(height: AppDim.walletActionsTopGap),
                    _CardActionButton(
                      key: const ValueKey('category-add-subcategory-button'),
                      icon: Icons.add_rounded,
                      label: CategoryStrings.addSubcategory,
                      onPressed: onAddSubcategory,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppButton.filled(
      label: label,
      icon: icon,
      height: AppDim.walletActionButtonHeight,
      radius: AppDim.rM,
      backgroundColor: c.gradientActionBackground,
      foregroundColor: c.walletActivateForeground,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onPressed: onPressed,
    );
  }
}

class _CategoryHeaderPill extends StatelessWidget {
  const _CategoryHeaderPill({
    required this.icon,
    required this.iconSize,
    required this.label,
  });

  final IconData icon;
  final double iconSize;
  final String label;

  @override
  Widget build(BuildContext context) {
    final white = context.colors.onGradient;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),
      decoration: BoxDecoration(
        color: white.withValues(alpha: AppPalette.alphaWalletHeaderPill),
        borderRadius: BorderRadius.circular(AppDim.rFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: white),
          AppGap.hXS,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.captionLabel.copyWith(
                color: white,
                height: AppTextStyle.lineHeightTight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
