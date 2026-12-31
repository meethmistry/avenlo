import 'package:flutter/material.dart';

import 'package:avenlo/core/utils/app_date_bounds.dart';

/// Calendar-month helpers for the shared transaction history period filter.
abstract class WalletActivityPeriod {
  const WalletActivityPeriod._();

  /// Full calendar month containing [anchor].
  static DateTimeRange monthRange(DateTime anchor) => DateTimeRange(
    start: DateTime(anchor.year, anchor.month, 1),
    end: DateTime(anchor.year, anchor.month + 1, 0),
  );

  /// Inclusive epoch-millisecond bounds for the month containing [anchor].
  static ({int fromDate, int toDate}) monthBounds(DateTime anchor) {
    final range = monthRange(anchor);
    return (
      fromDate: AppDateBounds.startOfDayMillis(range.start),
      toDate: AppDateBounds.endOfDayMillis(range.end),
    );
  }

  /// Inclusive epoch-millisecond bounds for the current calendar month.
  static ({int fromDate, int toDate}) currentMonthBounds({DateTime? now}) =>
      monthBounds(now ?? DateTime.now());

  /// Moves [anchor] by [delta] calendar months, clamped to the first day.
  static DateTime shiftMonth(DateTime anchor, int delta) =>
      DateTime(anchor.year, anchor.month + delta, 1);

  /// Month anchor for an existing activity date range.
  static DateTime anchorFor({int? fromDate, int? toDate, DateTime? now}) {
    if (fromDate != null) {
      return DateTime.fromMillisecondsSinceEpoch(fromDate);
    }
    if (toDate != null) {
      return DateTime.fromMillisecondsSinceEpoch(toDate);
    }
    return now ?? DateTime.now();
  }
}
