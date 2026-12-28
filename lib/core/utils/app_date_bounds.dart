/// Shared date-picker limits and day-boundary conversions.
///
/// The fixed [fixedLatest] upper bound and the rolling [rollingLatest] upper
/// bound are intentionally separate and must not be merged.
abstract class AppDateBounds {
  const AppDateBounds._();

  /// Earliest selectable calendar date in app pickers.
  static DateTime get earliest => DateTime(2000);

  /// Fixed upper bound for transaction and transfer date pickers.
  static DateTime get fixedLatest => DateTime(2100);

  /// Rolling upper bound (five years ahead) for activity date-range filters.
  static DateTime rollingLatest({DateTime? now}) {
    final current = now ?? DateTime.now();
    return DateTime(current.year + 5, 12, 31);
  }

  /// Local midnight at the start of [date]'s calendar day.
  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Last millisecond of [date]'s calendar day.
  static DateTime endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

  /// Epoch milliseconds for the first instant of [date]'s day.
  static int startOfDayMillis(DateTime date) =>
      startOfDay(date).millisecondsSinceEpoch;

  /// Epoch milliseconds for the last instant of [date]'s day.
  static int endOfDayMillis(DateTime date) =>
      endOfDay(date).millisecondsSinceEpoch;
}
