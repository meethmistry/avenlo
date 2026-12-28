import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';

import '../../data/models/category_model.dart';

/// Expense / Income choice chips shared by the Categories list and category
/// form pages.
class CategoryTypeChips extends StatelessWidget {
  const CategoryTypeChips({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.keyPrefix,
  });

  final CategoryType selected;
  final ValueChanged<CategoryType>? onChanged;
  final String keyPrefix;

  static const _order = <CategoryType>[
    CategoryType.expense,
    CategoryType.income,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppDim.s,
      runSpacing: AppDim.s,
      children: [
        for (final type in _order)
          ChoiceChip(
            key: ValueKey('$keyPrefix-${type.dbValue}'),
            label: Text(switch (type) {
              CategoryType.expense => AppStrings.expense,
              CategoryType.income => AppStrings.income,
            }),
            selected: selected == type,
            onSelected: onChanged == null ? null : (_) => onChanged!(type),
          ),
      ],
    );
  }
}
