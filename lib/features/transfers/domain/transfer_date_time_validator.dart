/// Pure validation rules for transfer date and time selection.
///
/// Date rules compare calendar days only so a transfer on either wallet's
/// creation date is allowed even if the wallet was created later that day.
/// Time rules compare full date/time recency and wallet creation times, with
/// minute precision matching the app time picker.
enum TransferDateIssue {
  missing,
  inFuture,
  beforeFromWalletCreation,
  beforeToWalletCreation,
}

enum TransferTimeIssue {
  missing,
  invalid,
  inFuture,
  beforeFromWalletCreation,
  beforeToWalletCreation,
}

abstract class TransferDateTimeValidator {
  const TransferDateTimeValidator._();

  static TransferDateIssue? dateIssue({
    required DateTime? date,
    DateTime? fromWalletCreatedAt,
    DateTime? toWalletCreatedAt,
    DateTime? now,
  }) {
    if (date == null) return TransferDateIssue.missing;

    final current = now ?? DateTime.now();
    final dateDay = _day(date);
    final today = _day(current);
    if (dateDay.isAfter(today)) return TransferDateIssue.inFuture;

    if (fromWalletCreatedAt != null &&
        dateDay.isBefore(_day(fromWalletCreatedAt))) {
      return TransferDateIssue.beforeFromWalletCreation;
    }
    if (toWalletCreatedAt != null &&
        dateDay.isBefore(_day(toWalletCreatedAt))) {
      return TransferDateIssue.beforeToWalletCreation;
    }
    return null;
  }

  static TransferTimeIssue? timeIssue({
    required DateTime? date,
    required int? hour,
    required int? minute,
    DateTime? fromWalletCreatedAt,
    DateTime? toWalletCreatedAt,
    DateTime? now,
  }) {
    if (hour == null || minute == null) return TransferTimeIssue.missing;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return TransferTimeIssue.invalid;
    }
    if (date == null) return null;

    final current = now ?? DateTime.now();
    final dateDay = _day(date);
    final today = _day(current);
    if (dateDay.isAfter(today)) return TransferTimeIssue.inFuture;

    final selectedMinutes = hour * 60 + minute;
    if (dateDay == today) {
      final currentMinutes = current.hour * 60 + current.minute;
      if (selectedMinutes > currentMinutes) return TransferTimeIssue.inFuture;
    }

    if (fromWalletCreatedAt != null &&
        dateDay == _day(fromWalletCreatedAt) &&
        selectedMinutes < _minutesOf(fromWalletCreatedAt)) {
      return TransferTimeIssue.beforeFromWalletCreation;
    }
    if (toWalletCreatedAt != null &&
        dateDay == _day(toWalletCreatedAt) &&
        selectedMinutes < _minutesOf(toWalletCreatedAt)) {
      return TransferTimeIssue.beforeToWalletCreation;
    }
    return null;
  }

  static int _minutesOf(DateTime value) => value.hour * 60 + value.minute;

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
