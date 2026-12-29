import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import '../utils/app_date_formats.dart';
import 'app_select_field.dart';

/// Reusable form field that displays a time value and opens an app time picker.
///
/// Pair with `showAppTimePicker` so every feature shares the same time field
/// styling, icon, error treatment and picker behavior.
class AppTimePickerField extends StatelessWidget {
  const AppTimePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
    this.enabled = true,
    this.placeholder = AppStrings.noValue,
  });

  final String label;

  /// Date/time value whose time component is displayed in the field.
  final DateTime? value;

  final VoidCallback? onTap;
  final String? errorText;
  final bool enabled;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dateTime = value;
    return AppSelectField(
      label: label,
      onTap: onTap,
      errorText: errorText,
      enabled: enabled,
      trailing: Icon(
        Icons.access_time_rounded,
        size: AppDim.smallIconSize,
        color: c.textSecondary,
      ),
      child: Text(
        dateTime == null ? placeholder : AppDateFormats.time(dateTime),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.bodyMedium,
      ),
    );
  }
}
