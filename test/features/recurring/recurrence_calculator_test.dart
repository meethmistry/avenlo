import 'package:avenlo/features/recurring/data/models/recurring_model.dart';
import 'package:avenlo/features/recurring/domain/recurrence_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly recurrence stays anchored to the original day', () {
    final start = DateTime.utc(2024, 1, 31, 9).millisecondsSinceEpoch;
    final feb = RecurrenceCalculator.nextOccurrenceMs(
      startDate: start,
      frequency: RecurringFrequency.monthly,
      interval: 1,
      currentOccurrence: start,
    );
    expect(feb, DateTime.utc(2024, 2, 29, 9).millisecondsSinceEpoch);

    final mar = RecurrenceCalculator.nextOccurrenceMs(
      startDate: start,
      frequency: RecurringFrequency.monthly,
      interval: 1,
      currentOccurrence: feb,
    );
    expect(mar, DateTime.utc(2024, 3, 31, 9).millisecondsSinceEpoch);
  });

  test('yearly recurrence clamps leap day', () {
    final start = DateTime.utc(2024, 2, 29, 8).millisecondsSinceEpoch;
    final next = RecurrenceCalculator.nextOccurrenceMs(
      startDate: start,
      frequency: RecurringFrequency.yearly,
      interval: 1,
      currentOccurrence: start,
    );
    expect(next, DateTime.utc(2025, 2, 28, 8).millisecondsSinceEpoch);
  });

  test('weekly and daily recurrence use interval multiples', () {
    final start = DateTime.utc(2024, 1, 1).millisecondsSinceEpoch;
    expect(
      RecurrenceCalculator.nextOccurrenceMs(
        startDate: start,
        frequency: RecurringFrequency.daily,
        interval: 3,
        currentOccurrence: start,
      ),
      DateTime.utc(2024, 1, 4).millisecondsSinceEpoch,
    );
    expect(
      RecurrenceCalculator.nextOccurrenceMs(
        startDate: start,
        frequency: RecurringFrequency.weekly,
        interval: 2,
        currentOccurrence: start,
      ),
      DateTime.utc(2024, 1, 15).millisecondsSinceEpoch,
    );
  });
}
