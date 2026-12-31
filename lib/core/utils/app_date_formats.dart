import 'package:intl/intl.dart';

/// Shared UI date and time formatting.
///
/// Uses the existing `intl` default locale behavior without altering timezone
/// conversion; callers convert epoch timestamps to local [DateTime] values.
class AppDateFormats {
  const AppDateFormats._();

  /// Formats a date for display, e.g. `Sep 15, 2023`.
  static String date(DateTime date) => DateFormat.yMMMd().format(date);

  /// Formats a date and time for display, e.g. `Sep 15, 2023 4:30 PM`.
  static String dateTime(DateTime date) =>
      DateFormat.yMMMd().add_jm().format(date);

  /// Formats a short date, e.g. `Sep 15, 2023`.
  static String shortDate(DateTime date) => DateFormat('MMM d, y').format(date);

  /// Formats a date with its weekday, e.g. `Friday, Sep 15, 2023`.
  static String weekdayDate(DateTime date) =>
      DateFormat('EEEE, MMM d, y').format(date);

  /// Compact activity date header, e.g. `Wednesday, 30 Dec`.
  static String activityDate(DateTime date) =>
      DateFormat('EEEE, d MMM').format(date);

  /// Calendar month heading, e.g. `December 2026`.
  static String monthYear(DateTime date) =>
      DateFormat('MMMM yyyy').format(date);

  /// Day and short month, e.g. `31 Dec`.
  static String dayMonth(DateTime date) => DateFormat('d MMM').format(date);

  /// Day, short month and year, e.g. `10 Dec 2026`.
  static String dayMonthYear(DateTime date) =>
      DateFormat('d MMM yyyy').format(date);

  /// Formats a time for activity rows, e.g. `4:30 PM`.
  static String time(DateTime date) => DateFormat('h:mm a').format(date);
}
