import '../data/models/recurring_model.dart';

/// Calendar-aware recurrence date arithmetic.
///
/// Monthly/yearly schedules stay anchored to the original start day. For
/// example, starting on Jan 31 gives Feb 28/29, then Mar 31 again.
class RecurrenceCalculator {
  const RecurrenceCalculator._();

  static int nextOccurrenceMs({
    required int startDate,
    required RecurringFrequency frequency,
    required int interval,
    required int currentOccurrence,
  }) {
    final start = DateTime.fromMillisecondsSinceEpoch(startDate, isUtc: true);
    final current = DateTime.fromMillisecondsSinceEpoch(
      currentOccurrence,
      isUtc: true,
    );

    final DateTime next;
    switch (frequency) {
      case RecurringFrequency.daily:
        next = current.add(Duration(days: interval));
      case RecurringFrequency.weekly:
        next = current.add(Duration(days: 7 * interval));
      case RecurringFrequency.monthly:
        next = _addMonthsAnchored(start, current, interval);
      case RecurringFrequency.yearly:
        next = _addYearsAnchored(start, current, interval);
    }
    return next.millisecondsSinceEpoch;
  }

  static DateTime _addMonthsAnchored(
    DateTime anchor,
    DateTime current,
    int interval,
  ) {
    final monthsDiff =
        (current.year - anchor.year) * 12 + (current.month - anchor.month);
    final nextIndex = monthsDiff + interval;
    return _shiftMonthsClamped(
      anchor,
      nextIndex < interval ? interval : nextIndex,
    );
  }

  static DateTime _addYearsAnchored(
    DateTime anchor,
    DateTime current,
    int interval,
  ) {
    final yearsDiff = current.year - anchor.year;
    final nextIndex = yearsDiff + interval;
    return _shiftMonthsClamped(
      anchor,
      (nextIndex < interval ? interval : nextIndex) * 12,
    );
  }

  static DateTime _shiftMonthsClamped(DateTime anchor, int monthsToAdd) {
    final totalMonths = anchor.year * 12 + (anchor.month - 1) + monthsToAdd;
    final year = totalMonths ~/ 12;
    final month = totalMonths % 12 + 1;
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    final day = anchor.day <= lastDay ? anchor.day : lastDay;
    return DateTime.utc(
      year,
      month,
      day,
      anchor.hour,
      anchor.minute,
      anchor.second,
      anchor.millisecond,
    );
  }
}
