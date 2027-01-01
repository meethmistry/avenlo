import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_history.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_query.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late WalletRepository wallets;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late TransferRepository transfers;

  const now = 1700000000000;

  setUp(() {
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

  Future<Wallet> createWallet({
    String name = 'Cash',
    WalletType type = WalletType.cash,
    int openingBalance = 0,
    int? creditLimit,
    String currencyCode = 'INR',
    bool includeInTotal = true,
    bool isActive = true,
    int? createdAt,
    String? description,
    String? icon,
    String? color,
  }) {
    return wallets.create(
      Wallet(
        name: name,
        type: type,
        openingBalance: openingBalance,
        creditLimit: creditLimit ?? (type.isLiability ? 1000000 : 0),
        currencyCode: currencyCode,
        includeInTotal: includeInTotal,
        isActive: isActive,
        createdAt: createdAt,
        description: description,
        icon: icon,
        color: color,
      ),
    );
  }

  Future<TransactionRecord> addTransaction({
    required Wallet wallet,
    required Category category,
    required TransactionType type,
    required int amount,
    int date = now,
    String title = 'Test transaction',
    bool allowOverdraft = true,
  }) {
    return transactions.create(
      TransactionRecord(
        type: type,
        title: title,
        amount: amount,
        currencyCode: wallet.currencyCode,
        categoryId: category.id,
        walletId: wallet.id,
        transactionDate: date,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  Future<TransferRecord> addTransfer({
    required Wallet from,
    required Wallet to,
    int amount = 1000,
    int date = now,
    bool allowOverdraft = true,
  }) {
    return transfers.create(
      TransferRecord(
        fromWalletId: from.id,
        toWalletId: to.id,
        amount: amount,
        currencyCode: from.currencyCode,
        transferDate: date,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  group('validation and CRUD without history', () {
    test('create trims name and currency and validates inputs', () async {
      final created = await createWallet(
        name: '  Main Wallet  ',
        currencyCode: ' usd ',
      );
      expect(created.name, 'Main Wallet');
      expect(created.currencyCode, 'USD');

      await expectLater(
        createWallet(name: '   '),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        createWallet(name: ' main wallet '),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        createWallet(name: 'Bad Currency', currencyCode: 'ZZZ'),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        createWallet(name: 'Negative Cash', openingBalance: -100),
        throwsA(isA<WalletValidationException>()),
      );

      final creditCard = await createWallet(
        name: 'Credit Card',
        type: WalletType.creditCard,
        openingBalance: -25000,
        currencyCode: 'USD',
      );
      expect(creditCard.openingBalance, -25000);
      expect(creditCard.currencyCode, 'USD');

      // A wallet name can be reused only after the old wallet is deleted.
      await wallets.delete(created.id);
      final reused = await createWallet(name: 'Main Wallet');
      expect(reused.name, 'Main Wallet');
    });

    test('updates all editable fields and deletes without history', () async {
      final wallet = await createWallet(
        name: 'Old Name',
        openingBalance: 1000,
        description: ' old description ',
      );
      final updated = await wallets.update(
        wallet.copyWith(
          name: '  New Name  ',
          type: WalletType.bank,
          currencyCode: 'eur',
          openingBalance: 5500,
          icon: 'bank',
          color: '#2563EB',
          description: '  Primary account  ',
          includeInTotal: false,
        ),
      );

      expect(updated.name, 'New Name');
      expect(updated.type, WalletType.bank);
      expect(updated.currencyCode, 'EUR');
      expect(updated.openingBalance, 5500);
      expect(updated.icon, 'bank');
      expect(updated.color, '#2563EB');
      expect(updated.description, 'Primary account');
      expect(updated.includeInTotal, isFalse);

      final stored = await wallets.getById(wallet.id);
      expect(stored?.name, 'New Name');
      expect(stored?.currencyCode, 'EUR');

      await wallets.delete(wallet.id);
      expect(await wallets.getById(wallet.id), isNull);
      await expectLater(
        wallets.delete(wallet.id),
        throwsA(isA<WalletNotFoundException>()),
      );
    });

    test('repository errors are typed for missing wallets', () async {
      expect(await wallets.getById('missing'), isNull);
      expect(await wallets.getBalance('missing'), isNull);
      await expectLater(
        wallets.update(
          Wallet(
            id: 'missing',
            name: 'Missing',
            type: WalletType.cash,
            currencyCode: 'USD',
          ),
        ),
        throwsA(isA<WalletNotFoundException>()),
      );
      await expectLater(
        wallets.setActive('missing', isActive: false),
        throwsA(isA<WalletNotFoundException>()),
      );
      await expectLater(
        wallets.delete('missing'),
        throwsA(isA<WalletNotFoundException>()),
      );
      await expectLater(
        wallets.getFinancialSummary('missing'),
        throwsA(isA<WalletNotFoundException>()),
      );
    });
  });

  group('history protection and update rules', () {
    test('delete is blocked when transactions or transfers exist', () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 10000);
      final bank = await createWallet(name: 'Bank', openingBalance: 0);
      final expenseCategory = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      final tx = await addTransaction(
        wallet: cash,
        category: expenseCategory,
        type: TransactionType.expense,
        amount: 500,
      );
      final transfer = await addTransfer(from: cash, to: bank, amount: 1000);

      final cashHistory = await wallets.getHistoryInfo(cash.id);
      expect(cashHistory.transactionCount, 1);
      expect(cashHistory.transferCount, 1);
      expect(cashHistory.hasAny, isTrue);
      expect(cashHistory.reason, contains('1 transaction'));
      expect(cashHistory.reason, contains('1 transfer'));

      await expectLater(
        wallets.delete(cash.id),
        throwsA(
          isA<WalletDeletionNotAllowedException>().having(
            (error) => error.history.transactionCount,
            'transactionCount',
            1,
          ),
        ),
      );
      await expectLater(
        wallets.delete(bank.id),
        throwsA(isA<WalletDeletionNotAllowedException>()),
      );

      // Soft-deleted transactions and transfers do not block deletion.
      await transactions.softDelete(tx.id);
      var history = await wallets.getHistoryInfo(cash.id);
      expect(history.transactionCount, 0);
      expect(history.transferCount, 1);
      await expectLater(
        wallets.delete(cash.id),
        throwsA(isA<WalletDeletionNotAllowedException>()),
      );

      final bankHistory = await wallets.getHistoryInfo(bank.id);
      expect(bankHistory.transferCount, 1);
      expect(bankHistory.transactionCount, 0);

      await transfers.softDelete(transfer.id);
      history = await wallets.getHistoryInfo(cash.id);
      expect(history.hasAny, isFalse);
      expect(await wallets.hasFinancialHistory(bank.id), isFalse);

      await wallets.delete(cash.id);
      await wallets.delete(bank.id);
      expect(await wallets.getById(cash.id), isNull);
      expect(await wallets.getById(bank.id), isNull);
      expect(await transactions.getAll(includeDeleted: true), isEmpty);
      expect(await transfers.getAll(includeDeleted: true), isEmpty);
    });

    test(
      'currency and liability type are locked while history exists',
      () async {
        final wallet = await createWallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 10000,
        );
        final category = await categories.create(
          Category(name: 'Bonus', type: CategoryType.income),
        );
        final tx = await addTransaction(
          wallet: wallet,
          category: category,
          type: TransactionType.income,
          amount: 5000,
          title: 'Original',
        );

        await expectLater(
          wallets.update(wallet.copyWith(currencyCode: 'USD')),
          throwsA(isA<WalletValidationException>()),
        );
        await expectLater(
          wallets.update(
            wallet.copyWith(type: WalletType.creditCard, creditLimit: 1000000),
          ),
          throwsA(isA<WalletValidationException>()),
        );

        // Asset-to-asset type changes and opening balance changes remain valid.
        final changed = await wallets.update(
          wallet.copyWith(
            type: WalletType.cash,
            openingBalance: 20000,
            name: 'Cash in hand',
          ),
        );
        expect(changed.type, WalletType.cash);
        expect(changed.openingBalance, 20000);

        // Historical transaction is untouched.
        final storedTx = await transactions.getById(tx.id);
        expect(storedTx?.amount, 5000);
        expect(storedTx?.title, 'Original');
        expect(storedTx?.currencyCode, 'INR');

        final balance = await wallets.getBalance(wallet.id);
        expect(balance?.assetBalance, 25000);
      },
    );

    test(
      'unused wallets can change currency and become credit cards',
      () async {
        final wallet = await createWallet(name: 'Unused');
        final changed = await wallets.update(
          wallet.copyWith(
            type: WalletType.creditCard,
            creditLimit: 1000000,
            currencyCode: 'USD',
            openingBalance: -500,
          ),
        );
        expect(changed.type, WalletType.creditCard);
        expect(changed.currencyCode, 'USD');
        expect(changed.openingBalance, -500);
      },
    );
  });

  group('activation and balances', () {
    test(
      'deactivation preserves history and balance but hides from active lists',
      () async {
        final wallet = await createWallet(name: 'Cash', openingBalance: 10000);
        final category = await categories.create(
          Category(name: 'Bonus', type: CategoryType.income),
        );
        final tx = await addTransaction(
          wallet: wallet,
          category: category,
          type: TransactionType.income,
          amount: 5000,
        );

        await wallets.setActive(wallet.id, isActive: false);
        expect(await wallets.getAll(), isEmpty);
        expect(
          (await wallets.getAll(includeInactive: true)).single.isActive,
          isFalse,
        );
        expect(await wallets.getBalances(), isEmpty);

        final balance = await wallets.getBalance(wallet.id);
        expect(balance?.balance, 15000);
        expect(balance?.isActive, isFalse);
        expect((await transactions.getById(tx.id))?.isDeleted, isFalse);

        final summary = await wallets.getSummary();
        expect(summary.activeCount, 0);
        expect(summary.totalCount, 1);
        expect(summary.assetTotalFor('INR'), 15000);

        // The database forbids new transactions on deactivated wallets.
        await expectLater(
          addTransaction(
            wallet: wallet,
            category: category,
            type: TransactionType.income,
            amount: 100,
          ),
          throwsA(anything),
        );

        await wallets.setActive(wallet.id, isActive: true);
        expect((await wallets.getAll()).single.id, wallet.id);
        expect((await wallets.getBalance(wallet.id))?.balance, 15000);
      },
    );

    test(
      'balances and financial summary include income, expense and transfers',
      () async {
        final cash = await createWallet(name: 'Cash', openingBalance: 10000);
        final bank = await createWallet(name: 'Bank', openingBalance: 5000);
        final incomeCategory = await categories.create(
          Category(name: 'Bonus', type: CategoryType.income),
        );
        final expenseCategory = await categories.create(
          Category(name: 'Food', type: CategoryType.expense),
        );

        await addTransaction(
          wallet: cash,
          category: incomeCategory,
          type: TransactionType.income,
          amount: 5000,
          title: 'Salary',
        );
        await addTransaction(
          wallet: cash,
          category: expenseCategory,
          type: TransactionType.expense,
          amount: 2000,
          title: 'Lunch',
        );
        final deleted = await addTransaction(
          wallet: cash,
          category: expenseCategory,
          type: TransactionType.expense,
          amount: 999,
          title: 'Deleted lunch',
        );
        await transactions.softDelete(deleted.id);

        await addTransfer(from: cash, to: bank, amount: 3000);
        await addTransfer(from: bank, to: cash, amount: 1000);

        // Transfers are neither income nor expense.
        final cashSummary = await wallets.getFinancialSummary(cash.id);
        expect(cashSummary.openingBalance, 10000);
        expect(cashSummary.totalIncome, 5000);
        expect(cashSummary.totalExpenses, 2000);
        expect(cashSummary.totalIncomingTransfers, 1000);
        expect(cashSummary.totalOutgoingTransfers, 3000);
        expect(cashSummary.currentBalance, 11000);
        expect(cashSummary.isLiability, isFalse);
        expect(cashSummary.netTransactions, 3000);
        expect(cashSummary.netTransfers, -2000);

        expect((await wallets.getBalance(cash.id))?.balance, 11000);
        expect((await wallets.getBalance(bank.id))?.balance, 7000);

        final summary = await wallets.getSummary();
        expect(summary.activeCount, 2);
        expect(summary.totalCount, 2);
        expect(summary.assetTotalFor('INR'), 18000);
        expect(summary.hasLiabilities, isFalse);

        final activities = await wallets.getWalletActivities(cash.id);
        expect(activities.map((activity) => activity.type).toSet(), {
          WalletActivityType.income,
          WalletActivityType.expense,
          WalletActivityType.transferIn,
          WalletActivityType.transferOut,
        });
        expect(activities.length, 4);
        expect(activities.any((a) => a.title == 'Deleted lunch'), isFalse);

        final incomeOnly = await wallets.getWalletActivities(
          cash.id,
          filter: WalletActivityFilter.income,
        );
        expect(incomeOnly.single.title, 'Salary');
        final expenseOnly = await wallets.getWalletActivities(
          cash.id,
          filter: WalletActivityFilter.expense,
        );
        expect(expenseOnly.single.amount, 2000);
        final transferOnly = await wallets.getWalletActivities(
          cash.id,
          filter: WalletActivityFilter.transfers,
        );
        expect(transferOnly.length, 2);
        expect(transferOnly.every((a) => a.type.isTransfer), isTrue);
        expect(transferOnly.map((a) => a.counterpartyWalletName).toSet(), {
          'Bank',
        });

        final futureOnly = await wallets.getWalletActivities(
          cash.id,
          fromDate: now + 100000,
        );
        expect(futureOnly, isEmpty);
        final inRange = await wallets.getWalletActivities(
          cash.id,
          fromDate: now - 1,
          toDate: now + 1,
        );
        expect(inRange.length, 4);
      },
    );

    test(
      'wallet activities keep stored category ids and parent category ids',
      () async {
        final cash = await createWallet(name: 'Cash', openingBalance: 100000);
        final food = await categories.create(
          Category(name: 'Food', type: CategoryType.expense),
        );
        final groceries = await categories.create(
          Category(
            name: 'Groceries',
            type: CategoryType.expense,
            parentId: food.id,
          ),
        );
        await addTransaction(
          wallet: cash,
          category: food,
          type: TransactionType.expense,
          amount: 1000,
          title: 'Dinner',
        );
        await addTransaction(
          wallet: cash,
          category: groceries,
          type: TransactionType.expense,
          amount: 2000,
          title: 'Supermarket',
        );

        final activities = await wallets.getWalletActivities(cash.id);
        final dinner = activities.singleWhere((item) => item.title == 'Dinner');
        expect(dinner.categoryId, food.id);
        expect(dinner.categoryParentId, isNull);

        final supermarket = activities.singleWhere(
          (item) => item.title == 'Supermarket',
        );
        expect(supermarket.categoryId, groceries.id);
        expect(supermarket.categoryParentId, food.id);

        final all = await wallets.getAllActivities();
        final globalSupermarket = all.singleWhere(
          (item) => item.title == 'Supermarket',
        );
        expect(globalSupermarket.categoryId, groceries.id);
        expect(globalSupermarket.categoryParentId, food.id);
      },
    );

    test('credit card liability is separate from asset totals', () async {
      final card = await createWallet(
        name: 'Credit Card',
        type: WalletType.creditCard,
        openingBalance: 5500,
        currencyCode: 'USD',
      );
      final bank = await createWallet(
        name: 'Bank',
        openingBalance: 20000,
        currencyCode: 'USD',
        type: WalletType.bank,
      );
      final incomeCategory = await categories.create(
        Category(name: 'Refund', type: CategoryType.income),
      );
      final expenseCategory = await categories.create(
        Category(name: 'Online Shopping', type: CategoryType.expense),
      );

      await addTransaction(
        wallet: card,
        category: expenseCategory,
        type: TransactionType.expense,
        amount: 3000,
      );
      await addTransaction(
        wallet: card,
        category: incomeCategory,
        type: TransactionType.income,
        amount: 1000,
      );
      // V1 blocks credit cards as a transfer source.
      await expectLater(
        addTransfer(from: card, to: bank, amount: 500),
        throwsA(isA<InvalidTransferException>()),
      );
      await addTransfer(from: bank, to: card, amount: 1000);

      // liability = opening + expenses - income - incoming payments
      final cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.isLiability, isTrue);
      expect(cardBalance?.liabilityBalance, 6500);
      expect(cardBalance?.assetBalance, isNull);
      expect(cardBalance?.balance, 6500);

      final cardSummary = await wallets.getFinancialSummary(card.id);
      expect(cardSummary.isLiability, isTrue);
      expect(cardSummary.totalIncome, 1000);
      expect(cardSummary.totalExpenses, 3000);
      expect(cardSummary.totalIncomingTransfers, 1000);
      expect(cardSummary.totalOutgoingTransfers, 0);
      expect(cardSummary.currentBalance, 6500);

      final summary = await wallets.getSummary();
      // Credit card is never added to positive asset totals.
      expect(summary.assetTotalFor('USD'), 19000);
      expect(summary.liabilityOutstandingFor('USD'), 6500);
      expect(summary.activeCount, 2);
    });

    test(
      'summary keeps currencies apart and respects includeInTotal',
      () async {
        await createWallet(
          name: 'USD Cash',
          openingBalance: 10000,
          currencyCode: 'USD',
        );
        await createWallet(
          name: 'USD Excluded',
          openingBalance: 2000,
          currencyCode: 'USD',
          includeInTotal: false,
        );
        await createWallet(
          name: 'EUR Cash',
          openingBalance: 5000,
          currencyCode: 'EUR',
        );
        final inactive = await createWallet(
          name: 'INR Inactive',
          openingBalance: 700,
          isActive: false,
        );
        await createWallet(
          name: 'USD Card',
          type: WalletType.creditCard,
          openingBalance: 300,
          currencyCode: 'USD',
        );

        final summary = await wallets.getSummary();
        expect(summary.activeCount, 4);
        expect(summary.totalCount, 5);
        expect(summary.assetTotalsByCurrency, {
          'USD': 10000,
          'EUR': 5000,
          'INR': 700,
        });
        expect(summary.assetTotalFor('USD'), 10000);
        expect(summary.assetTotalFor('EUR'), 5000);
        expect(summary.liabilityOutstandingFor('USD'), 300);
        expect(inactive.isActive, isFalse);
        // Stored/derived balances remain integer minor units.
        expect(summary.assetTotalFor('INR'), isA<int>());
      },
    );
  });

  group('search, filter and sort', () {
    late Wallet zeta;
    late Wallet alpha;
    late Wallet beta;
    late Wallet gamma;

    setUp(() async {
      zeta = await createWallet(
        name: 'Zeta Bank',
        type: WalletType.bank,
        openingBalance: 200,
        createdAt: 1000,
      );
      alpha = await createWallet(
        name: 'Alpha Cash',
        type: WalletType.cash,
        openingBalance: 500,
        includeInTotal: false,
        createdAt: 2000,
      );
      beta = await createWallet(
        name: 'beta card',
        type: WalletType.creditCard,
        openingBalance: 100,
        isActive: false,
        currencyCode: 'USD',
        createdAt: 4000,
      );
      gamma = await createWallet(
        name: 'Gamma UPI',
        type: WalletType.upi,
        openingBalance: 50,
        createdAt: 3000,
      );
    });

    test('repository getAll supports query and filters', () async {
      expect((await wallets.getAll(query: 'CASH')).single.id, alpha.id);
      expect((await wallets.getAll(type: WalletType.bank)).single.id, zeta.id);
      expect((await wallets.getAll(isActive: false)).single.id, beta.id);
      expect((await wallets.getAll(includeInTotal: false)).single.id, alpha.id);
      expect(
        (await wallets.getAll(includeInactive: true)).map((w) => w.id).toSet(),
        {zeta.id, alpha.id, beta.id, gamma.id},
      );
      expect((await wallets.getAll()).length, 3);
    });

    test('repository sorting and WalletFilter combinations', () async {
      expect(
        (await wallets.getAll(
          sort: WalletSortOrder.nameDesc,
        )).map((w) => w.name).toList(),
        ['Zeta Bank', 'Gamma UPI', 'Alpha Cash'],
      );
      expect(
        (await wallets.getAll(
          sort: WalletSortOrder.recentlyCreated,
        )).map((w) => w.name).toList(),
        ['Gamma UPI', 'Alpha Cash', 'Zeta Bank'],
      );
      final activeIncluded = await wallets.query(
        filter: const WalletFilter(
          status: WalletStatusFilter.active,
          inclusion: WalletInclusionFilter.included,
          type: WalletType.bank,
        ),
      );
      expect(activeIncluded.single.id, zeta.id);

      final inactive = await wallets.query(
        filter: const WalletFilter(status: WalletStatusFilter.inactive),
      );
      expect(inactive.single.id, beta.id);

      final excluded = await wallets.query(
        filter: const WalletFilter(inclusion: WalletInclusionFilter.excluded),
      );
      expect(excluded.single.id, alpha.id);

      final searchAndSort = await wallets.query(
        filter: const WalletFilter(query: 'a', sort: WalletSortOrder.nameDesc),
      );
      expect(searchAndSort.map((w) => w.name).toList(), [
        'Zeta Bank',
        'Gamma UPI',
        'beta card',
        'Alpha Cash',
      ]);
    });

    test('WalletFilter pure apply handles empty and filter state', () async {
      final all = await wallets.getAll(includeInactive: true);
      final balances = {
        for (final balance in await wallets.getBalances(includeInactive: true))
          balance.walletId: balance,
      };
      const emptyFilter = WalletFilter();
      expect(emptyFilter.hasActiveFilters, isFalse);
      expect(emptyFilter.apply(all, balances).length, 4);

      const filter = WalletFilter(query: ' bank ', type: WalletType.bank);
      expect(filter.hasActiveFilters, isTrue);
      expect(filter.apply(all, balances).single.id, zeta.id);

      final none = const WalletFilter(query: 'not-there').apply(all, balances);
      expect(none, isEmpty);
    });
  });
}
