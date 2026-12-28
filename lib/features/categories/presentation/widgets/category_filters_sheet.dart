import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_filter_pills.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';

import '../../data/models/category_query.dart';
import '../constants/category_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Centered overlay panel holding the category list filters as titled chip
/// groups. Mirrors the wallet filters sheet pattern.
class CategoryFiltersSheet extends StatefulWidget {
  const CategoryFiltersSheet({
    super.key,
    required this.initial,
    required this.onClose,
    required this.onApply,
    required this.onReset,
  });

  final CategoryFilter initial;
  final VoidCallback onClose;
  final ValueChanged<CategoryFilter> onApply;
  final ValueChanged<CategoryFilter> onReset;

  @override
  State<CategoryFiltersSheet> createState() => _CategoryFiltersSheetState();
}

class _CategoryFiltersSheetState extends State<CategoryFiltersSheet> {
  late CategoryStatusFilter _status;
  late CategorySourceFilter _source;

  @override
  void initState() {
    super.initState();
    _status = widget.initial.status;
    _source = widget.initial.source;
  }

  void _reset() {
    setState(() {
      _status = CategoryStatusFilter.all;
      _source = CategorySourceFilter.all;
    });
    widget.onReset(
      CategoryFilter(query: widget.initial.query, type: widget.initial.type),
    );
  }

  void _apply() {
    widget.onApply(
      CategoryFilter(
        query: widget.initial.query,
        status: _status,
        source: _source,
        type: widget.initial.type,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: AppSize.wp(AppDim.overlayWidthPercent),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: AppSize.hp(AppDim.sheetHeightPercent),
        ),
        child: AppCard(
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: c.transparent,
            child: Padding(
              padding: AppInsets.allM,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          CategoryStrings.filters,
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: AppTextStyle.weightBold,
                          ),
                        ),
                      ),
                      AppIconBadge(
                        key: const ValueKey('category-filter-close'),
                        icon: Icons.close_rounded,
                        size: AppDim.smallIconButtonSize,
                        iconSize: AppDim.mediumIconSize,
                        circle: true,
                        tooltip: AppStrings.close,
                        onTap: widget.onClose,
                      ),
                    ],
                  ),
                  AppGap.vXS,
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppFilterChipGroup<CategoryStatusFilter>(
                            title: CategoryStrings.statusFilter,
                            selected: _status,
                            onSelected: (status) =>
                                setState(() => _status = status),
                            options: const [
                              AppFilterOption<CategoryStatusFilter>(
                                value: CategoryStatusFilter.all,
                                label: FinanceStrings.all,
                                icon: Icons.select_all_rounded,
                                pillKey: ValueKey(
                                  'category-status-filter-all',
                                ),
                              ),
                              AppFilterOption<CategoryStatusFilter>(
                                value: CategoryStatusFilter.active,
                                label: FinanceStrings.active,
                                icon: Icons.check_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'category-status-filter-active',
                                ),
                              ),
                              AppFilterOption<CategoryStatusFilter>(
                                value: CategoryStatusFilter.inactive,
                                label: FinanceStrings.inactive,
                                icon: Icons.pause_circle_outline_rounded,
                                pillKey: ValueKey(
                                  'category-status-filter-inactive',
                                ),
                              ),
                            ],
                          ),
                          AppGap.vM,
                          AppFilterChipGroup<CategorySourceFilter>(
                            title: CategoryStrings.sourceFilter,
                            selected: _source,
                            onSelected: (source) =>
                                setState(() => _source = source),
                            options: const [
                              AppFilterOption<CategorySourceFilter>(
                                value: CategorySourceFilter.all,
                                label: FinanceStrings.all,
                                icon: Icons.select_all_rounded,
                                pillKey: ValueKey(
                                  'category-source-filter-all',
                                ),
                              ),
                              AppFilterOption<CategorySourceFilter>(
                                value: CategorySourceFilter.defaultOnly,
                                label: CategoryStrings.filterDefault,
                                icon: Icons.star_outline_rounded,
                                pillKey: ValueKey(
                                  'category-source-filter-default',
                                ),
                              ),
                              AppFilterOption<CategorySourceFilter>(
                                value: CategorySourceFilter.custom,
                                label: CategoryStrings.filterCustom,
                                icon: Icons.person_outline_rounded,
                                pillKey: ValueKey(
                                  'category-source-filter-custom',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppGap.vM,
                  Row(
                    children: [
                      Expanded(
                        child: AppButton.outlined(
                          key: const ValueKey('category-filter-reset'),
                          label: CategoryStrings.reset,
                          variant: AppButtonVariant.secondary,
                          onPressed: _reset,
                        ),
                      ),
                      AppGap.hS,
                      Expanded(
                        child: AppButton.filled(
                          key: const ValueKey('category-filter-apply'),
                          label: AppStrings.apply,
                          onPressed: _apply,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
