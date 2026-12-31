import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';

void main() {
  group('AppDateFormats locks', () {
    final sample = DateTime(2023, 9, 15, 16, 30, 45);
    final midnight = DateTime(2023, 9, 15, 0, 0);
    final noon = DateTime(2023, 9, 15, 12, 0);

    test('formats date, dateTime, shortDate, weekdayDate and time', () {
      expect(AppDateFormats.date(sample), 'Sep 15, 2023');
      expect(AppDateFormats.dateTime(sample), 'Sep 15, 2023 4:30\u202FPM');
      expect(AppDateFormats.shortDate(sample), 'Sep 15, 2023');
      expect(AppDateFormats.weekdayDate(sample), 'Friday, Sep 15, 2023');
      expect(AppDateFormats.activityDate(sample), 'Friday, 15 Sep');
      expect(AppDateFormats.time(sample), '4:30 PM');
      expect(AppDateFormats.time(midnight), '12:00 AM');
      expect(AppDateFormats.time(noon), '12:00 PM');
      expect(AppDateFormats.date(DateTime(2024, 1, 5)), 'Jan 5, 2024');
      expect(
        AppDateFormats.dateTime(DateTime(2024, 1, 5, 0, 5)),
        'Jan 5, 2024 12:05\u202FAM',
      );
      expect(AppDateFormats.time(DateTime(2024, 1, 5, 23, 59)), '11:59 PM');
      expect(AppDateFormats.shortDate(DateTime(2024, 1, 5)), 'Jan 5, 2024');
      expect(
        AppDateFormats.weekdayDate(DateTime(2024, 1, 5)),
        'Friday, Jan 5, 2024',
      );
    });
  });

  group('date range boundaries locks', () {
    late AppDatabase database;
    late WalletRepository wallets;
    late CategoryRepository categories;
    late TransactionRepository transactions;
    late TransferRepository transfers;

    final start = DateTime(2023, 9, 15).millisecondsSinceEpoch;
    final end = DateTime(2023, 9, 15, 23, 59, 59, 999).millisecondsSinceEpoch;
    final beforeStart = DateTime(
      2023,
      9,
      14,
      23,
      59,
      59,
      999,
    ).millisecondsSinceEpoch;
    final afterEnd = DateTime(2023, 9, 16).millisecondsSinceEpoch;

    setUp(() async {
      sqfliteFfiInit();
      database = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      wallets = WalletRepository(database);
      categories = CategoryRepository(database);
      transactions = TransactionRepository(database);
      transfers = TransferRepository(database);
    });

    tearDown(() async {
      await database.close();
    });

    test('transaction queries include both boundary milliseconds', () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 0,
          currencyCode: 'INR',
        ),
      );
      final expense = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      final income = await categories.create(
        Category(name: 'Bonus', type: CategoryType.income),
      );

      for (final (title, type, category, date, amount) in [
        ('before', TransactionType.expense, expense, beforeStart, 10),
        ('start', TransactionType.expense, expense, start, 20),
        ('end', TransactionType.income, income, end, 30),
        ('after', TransactionType.expense, expense, afterEnd, 40),
      ]) {
        await transactions.create(
          TransactionRecord(
            type: type,
            title: title,
            amount: amount,
            currencyCode: 'INR',
            categoryId: category.id,
            walletId: wallet.id,
            transactionDate: date,
          ),
          // This test seeds an opening-zero wallet with dated expenses; it
          // exercises range boundaries rather than overdraft validation.
          allowOverdraft: true,
        );
      }

      final fromStart = await transactions.getAll(fromDate: start);
      expect(fromStart.map((item) => item.title), ['after', 'end', 'start']);

      final toEnd = await transactions.getAll(toDate: end);
      expect(toEnd.map((item) => item.title), ['end', 'start', 'before']);

      final inRange = await transactions.getAll(fromDate: start, toDate: end);
      expect(inRange.map((item) => item.title), ['end', 'start']);

      final totals = await transactions.getTotals(
        currencyCode: 'INR',
        fromDate: start,
        toDate: end,
      );
      expect(totals.income, 30);
      expect(totals.expense, 20);
      expect(totals.netSavings, 10);

      final walletActivities = await wallets.getWalletActivities(
        wallet.id,
        fromDate: start,
        toDate: end,
      );
      expect(
        walletActivities.map((item) => item.title),
        containsAll(<String>['start', 'end']),
      );
      expect(walletActivities.length, 2);
    });

    test('transfer queries include both boundary milliseconds', () async {
      final from = await wallets.create(
        Wallet(
          name: 'From',
          type: WalletType.bank,
          currencyCode: 'INR',
          openingBalance: 0,
        ),
      );
      final to = await wallets.create(
        Wallet(
          name: 'To',
          type: WalletType.bank,
          currencyCode: 'INR',
          openingBalance: 0,
        ),
      );

      for (final (id, date) in [
        ('00000000-0000-4000-8000-000000000001', beforeStart),
        ('00000000-0000-4000-8000-000000000002', start),
        ('00000000-0000-4000-8000-000000000003', end),
        ('00000000-0000-4000-8000-000000000004', afterEnd),
      ]) {
        await transfers.create(
          TransferRecord(
            id: id,
            fromWalletId: from.id,
            toWalletId: to.id,
            amount: 100,
            currencyCode: 'INR',
            transferDate: date,
          ),
          allowOverdraft: true,
        );
      }

      final all = await transfers.getAll();
      expect(all.length, 4);

      final inRange = await transfers.getAll(fromDate: start, toDate: end);
      expect(inRange.map((item) => item.id), [
        '00000000-0000-4000-8000-000000000003',
        '00000000-0000-4000-8000-000000000002',
      ]);

      final activities = await wallets.getWalletActivities(
        to.id,
        filter: WalletActivityFilter.transfers,
        fromDate: start,
        toDate: end,
      );
      expect(activities.length, 2);
      expect(
        activities.every((item) => item.type == WalletActivityType.transferIn),
        isTrue,
      );
      expect(activities.map((item) => item.date).toSet(), <int>{start, end});
    });

    test('same-day range covers exactly one calendar day', () {
      final day = DateTime(2023, 9, 15);
      final rangeStart = DateTime(
        day.year,
        day.month,
        day.day,
      ).millisecondsSinceEpoch;
      final rangeEnd = DateTime(
        day.year,
        day.month,
        day.day,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;
      expect(rangeStart, start);
      expect(rangeEnd, end);
      expect(rangeEnd - rangeStart, const Duration(days: 1).inMilliseconds - 1);
    });

    test('AppDateBounds keeps bounds distinct and day edges exact', () {
      final day = DateTime(2023, 9, 15, 12, 34, 56, 789);
      expect(AppDateBounds.earliest, DateTime(2000));
      expect(AppDateBounds.fixedLatest, DateTime(2100));
      expect(
        AppDateBounds.rollingLatest(now: DateTime(2026, 12, 28)),
        DateTime(2031, 12, 31),
      );
      expect(
        AppDateBounds.fixedLatest ==
            AppDateBounds.rollingLatest(now: DateTime(2026, 12, 28)),
        isFalse,
      );
      expect(AppDateBounds.startOfDay(day), DateTime(2023, 9, 15));
      expect(
        AppDateBounds.endOfDay(day),
        DateTime(2023, 9, 15, 23, 59, 59, 999),
      );
      expect(
        AppDateBounds.startOfDayMillis(day),
        DateTime(2023, 9, 15).millisecondsSinceEpoch,
      );
      expect(
        AppDateBounds.endOfDayMillis(day),
        DateTime(2023, 9, 15, 23, 59, 59, 999).millisecondsSinceEpoch,
      );
    });

    test('separate picker limits stay distinct', () {
      final now = DateTime(2026, 12, 28);
      expect(DateTime(2000), DateTime(2000, 1, 1));
      expect(DateTime(2100), DateTime(2100, 1, 1));
      expect(DateTime(now.year + 5, 12, 31), DateTime(2031, 12, 31));
      expect(DateTime(2100) == DateTime(now.year + 5, 12, 31), isFalse);
    });
  });
}
