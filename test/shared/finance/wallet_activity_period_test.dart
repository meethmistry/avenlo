import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/utils/app_date_bounds.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/shared/finance/wallet_activity_period.dart';

void main() {
  group('WalletActivityPeriod', () {
    test('builds full calendar month ranges including leap years', () {
      final december = WalletActivityPeriod.monthRange(DateTime(2026, 12, 18));
      expect(december.start, DateTime(2026, 12, 1));
      expect(december.end, DateTime(2026, 12, 31));

      final february = WalletActivityPeriod.monthRange(DateTime(2024, 2, 10));
      expect(february.start, DateTime(2024, 2, 1));
      expect(february.end, DateTime(2024, 2, 29));
    });

    test('builds inclusive millisecond bounds for a month', () {
      final bounds = WalletActivityPeriod.monthBounds(DateTime(2026, 12, 18));
      expect(
        bounds.fromDate,
        AppDateBounds.startOfDayMillis(DateTime(2026, 12, 1)),
      );
      expect(
        bounds.toDate,
        AppDateBounds.endOfDayMillis(DateTime(2026, 12, 31)),
      );
    });

    test('resolves the current month bounds from now', () {
      final bounds = WalletActivityPeriod.currentMonthBounds(
        now: DateTime(2026, 12, 18),
      );
      expect(
        bounds.fromDate,
        AppDateBounds.startOfDayMillis(DateTime(2026, 12, 1)),
      );
      expect(
        bounds.toDate,
        AppDateBounds.endOfDayMillis(DateTime(2026, 12, 31)),
      );
    });

    test('shifts across year boundaries', () {
      expect(
        WalletActivityPeriod.shiftMonth(DateTime(2026, 1, 15), -1),
        DateTime(2025, 12, 1),
      );
      expect(
        WalletActivityPeriod.shiftMonth(DateTime(2026, 12, 15), 1),
        DateTime(2027, 1, 1),
      );
    });

    test('resolves the month anchor from a date range or fallback now', () {
      final from = DateTime(2026, 9, 5).millisecondsSinceEpoch;
      final to = DateTime(2026, 9, 20).millisecondsSinceEpoch;
      expect(
        WalletActivityPeriod.anchorFor(fromDate: from, toDate: to),
        DateTime.fromMillisecondsSinceEpoch(from),
      );
      expect(
        WalletActivityPeriod.anchorFor(toDate: to, now: DateTime(2026, 12, 31)),
        DateTime.fromMillisecondsSinceEpoch(to),
      );
      expect(
        WalletActivityPeriod.anchorFor(now: DateTime(2026, 12, 31)),
        DateTime(2026, 12, 31),
      );
    });
  });

  group('month display formats', () {
    test('formats month heading and day-month labels', () {
      final date = DateTime(2026, 12, 31);
      expect(AppDateFormats.monthYear(date), 'December 2026');
      expect(AppDateFormats.dayMonth(date), '31 Dec');
      expect(AppDateFormats.dayMonthYear(date), '31 Dec 2026');
    });
  });
}
