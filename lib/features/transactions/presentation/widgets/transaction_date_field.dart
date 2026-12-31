import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';

/// Date field for the transaction form.
class TransactionDateField extends StatelessWidget {
  const TransactionDateField({
    super.key,
    required this.date,
    required this.onPickDate,
  });

  final DateTime date;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppSelectField(
      label: AppStrings.date,
      onTap: onPickDate,
      trailing: Icon(
        Icons.calendar_today_outlined,
        size: AppDim.smallIconSize,
        color: c.textSecondary,
      ),
      child: Text(AppDateFormats.date(date), style: context.text.bodyMedium),
    );
  }
}
