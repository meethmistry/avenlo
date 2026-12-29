import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/features/transfers/domain/transfer_date_time_validator.dart';

void main() {
  final now = DateTime(2026, 12, 29, 14, 30, 45);
  final fromCreatedAt = DateTime(2026, 6, 10, 9, 0);
  final toCreatedAt = DateTime(2026, 8, 20, 18, 0);

  group('transfer date validation', () {
    test('allows past and current dates', () {
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 12, 28),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 12, 29, 23, 59),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
    });

    test('blocks future dates', () {
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 12, 30),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferDateIssue.inFuture,
      );
    });

    test('blocks dates before either wallet creation date', () {
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 6, 9),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferDateIssue.beforeFromWalletCreation,
      );
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 8, 19),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferDateIssue.beforeToWalletCreation,
      );
    });

    test('allows dates equal to or after wallet creation dates', () {
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 6, 10),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: DateTime(2026, 6, 1),
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 8, 20),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.dateIssue(
          date: DateTime(2026, 9, 1),
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
    });

    test('blocks a missing date', () {
      expect(
        TransferDateTimeValidator.dateIssue(
          date: null,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferDateIssue.missing,
      );
    });
  });

  group('transfer time validation', () {
    test('allows past time on a past date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 28),
          hour: 23,
          minute: 59,
          now: now,
        ),
        isNull,
      );
    });

    test('allows current and past time on the current date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: 14,
          minute: 30,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: 14,
          minute: 29,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: 0,
          minute: 0,
          now: now,
        ),
        isNull,
      );
    });

    test('blocks future time on the current date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: 14,
          minute: 31,
          now: now,
        ),
        TransferTimeIssue.inFuture,
      );
    });

    test('blocks any time on a future date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 30),
          hour: 0,
          minute: 0,
          now: now,
        ),
        TransferTimeIssue.inFuture,
      );
    });

    test('blocks time before From wallet creation on the same date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 6, 10),
          hour: 8,
          minute: 59,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferTimeIssue.beforeFromWalletCreation,
      );
    });

    test('blocks time before To wallet creation on the same date', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 8, 20),
          hour: 17,
          minute: 59,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        TransferTimeIssue.beforeToWalletCreation,
      );
    });

    test('allows time equal to or after wallet creation time', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 6, 10),
          hour: 9,
          minute: 0,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 8, 20),
          hour: 18,
          minute: 0,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 8, 21),
          hour: 0,
          minute: 0,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: toCreatedAt,
          now: now,
        ),
        isNull,
      );
    });

    test('compares wallet creation time at minute precision', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 8, 20),
          hour: 18,
          minute: 0,
          fromWalletCreatedAt: fromCreatedAt,
          toWalletCreatedAt: DateTime(2026, 8, 20, 18, 0, 45),
          now: now,
        ),
        isNull,
      );
    });

    test('blocks missing and invalid time values', () {
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: null,
          minute: 30,
          now: now,
        ),
        TransferTimeIssue.missing,
      );
      expect(
        TransferDateTimeValidator.timeIssue(
          date: DateTime(2026, 12, 29),
          hour: 14,
          minute: null,
          now: now,
        ),
        TransferTimeIssue.missing,
      );
      for (final invalid in [(24, 0), (-1, 0), (12, 60), (12, -1)]) {
        expect(
          TransferDateTimeValidator.timeIssue(
            date: DateTime(2026, 12, 29),
            hour: invalid.$1,
            minute: invalid.$2,
            now: now,
          ),
          TransferTimeIssue.invalid,
        );
      }
    });
  });
}
