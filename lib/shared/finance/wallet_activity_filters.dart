import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_button.dart';

import 'wallet_activity.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class WalletActivityFiltersBar extends StatelessWidget {
  const WalletActivityFiltersBar({
    super.key,
    required this.filter,
    required this.onFilterChanged,
    required this.onPickDateRange,
    required this.onClearDateRange,
    this.fromDate,
    this.toDate,
  });

  final WalletActivityFilter filter;
  final ValueChanged<WalletActivityFilter> onFilterChanged;
  final VoidCallback onPickDateRange;
  final VoidCallback onClearDateRange;
  final int? fromDate;
  final int? toDate;

  String get _dateLabel {
    if (fromDate == null && toDate == null) return FinanceStrings.dateRange;
    final start = fromDate == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(
            DateTime.fromMillisecondsSinceEpoch(fromDate!),
          );
    final end = toDate == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(
            DateTime.fromMillisecondsSinceEpoch(toDate!),
          );
    return '$start${AppStrings.rangeSeparator}$end';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasDateRange = fromDate != null || toDate != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final item in WalletActivityFilter.values) ...[
                Padding(
                  padding: AppInsets.rightXS,
                  child: ChoiceChip(
                    label: Text(switch (item) {
                      WalletActivityFilter.all => FinanceStrings.all,
                      WalletActivityFilter.income => AppStrings.income,
                      WalletActivityFilter.expense => AppStrings.expense,
                      WalletActivityFilter.transfers =>
                        FinanceStrings.transfers,
                    }),
                    selected: filter == item,
                    onSelected: (_) => onFilterChanged(item),
                  ),
                ),
              ],
            ],
          ),
        ),
        AppGap.vS,
        Row(
          children: [
            Expanded(
              child: AppButton.outlined(
                onPressed: onPickDateRange,
                icon: Icons.date_range_outlined,
                label: _dateLabel,
                height: AppDim.smallButtonHeight,
                foregroundColor: hasDateRange ? c.info : c.textSecondary,
              ),
            ),
            if (hasDateRange) ...[
              AppGap.hS,
              AppButton.iconOnly(
                tooltip: FinanceStrings.clear,
                onPressed: onClearDateRange,
                icon: Icons.close_rounded,
                type: AppButtonType.text,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
