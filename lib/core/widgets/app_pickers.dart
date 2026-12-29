import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../utils/app_date_bounds.dart';

/// Opens a modal bottom sheet using the app's shared `bottomSheetTheme`.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  ShapeBorder? shape,
}) {
  final effectiveShape =
      shape ??
      Theme.of(context).bottomSheetTheme.shape ??
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rXL)),
      );
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    shape: effectiveShape,
    clipBehavior: Clip.antiAlias,
    builder: builder,
  );
}

/// Centralized Material date picker with the app's rounded dialog styling.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate ?? AppDateBounds.earliest,
    lastDate: lastDate ?? AppDateBounds.fixedLatest,
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        dialogTheme: Theme.of(context).dialogTheme.copyWith(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDim.rM),
          ),
        ),
      ),
      child: child!,
    ),
  );
}

/// Centralized Material time picker with the app's dialog styling.
Future<TimeOfDay?> showAppTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String? helpText,
  String? cancelText,
  String? confirmText,
  TimePickerEntryMode initialEntryMode = TimePickerEntryMode.dial,
}) {
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    helpText: helpText,
    cancelText: cancelText,
    confirmText: confirmText,
    initialEntryMode: initialEntryMode,
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        dialogTheme: Theme.of(context).dialogTheme.copyWith(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDim.rM),
          ),
        ),
      ),
      child: child!,
    ),
  );
}

/// Centralized Material date-range picker with the app's dialog styling.
Future<DateTimeRange?> showAppDateRangePicker(
  BuildContext context, {
  DateTimeRange? initialDateRange,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  return showDateRangePicker(
    context: context,
    firstDate: firstDate ?? AppDateBounds.earliest,
    lastDate: lastDate ?? AppDateBounds.fixedLatest,
    initialDateRange: initialDateRange,
    builder: (context, child) => Theme(
      data: Theme.of(context).copyWith(
        dialogTheme: Theme.of(context).dialogTheme.copyWith(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDim.rM),
          ),
        ),
      ),
      child: child!,
    ),
  );
}
