import 'dart:io';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const now = 1700000000000;

  Future<Wallet> createWallet(
    WalletRepository wallets, {
    required String name,
    WalletType type = WalletType.bank,
    int openingBalance = 0,
    int creditLimit = 0,
    String currencyCode = 'INR',
    bool isActive = true,
  }) {
    return wallets.create(
      Wallet(
        name: name,
        type: type,
        openingBalance: openingBalance,
        creditLimit: creditLimit,
        currencyCode: currencyCode,
        isActive: isActive,
      ),
    );
  }

  Future<TransferRecord> addPayment(
    TransferRepository transfers, {
    required Wallet from,
    required Wallet card,
    required int amount,
    String? id,
  }) {
    return transfers.create(
      TransferRecord(
        id: id,
        fromWalletId: from.id,
        toWalletId: card.id,
        amount: amount,
        currencyCode: from.currencyCode,
        transferDate: now,
      ),
    );
  }

  test(
    'transfers, credit card limits and opening balances persist across restart',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'avenlo_transfer_restart',
      );
      final dbPath = p.join(dir.path, 'avenlo.db');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final first = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      late String cashId;
      late String cardId;
      try {
        final wallets = WalletRepository(first);
        final transfers = TransferRepository(first);
        final cash = await createWallet(
          wallets,
          name: 'Cash',
          openingBalance: 100000,
        );
        final card = await createWallet(
          wallets,
          name: 'Card',
          type: WalletType.creditCard,
          openingBalance: 5000,
          creditLimit: 50000,
        );
        cashId = cash.id;
        cardId = card.id;

        await addPayment(transfers, from: cash, card: card, amount: 2000);
        expect((await wallets.getBalance(cashId))?.balance, 98000);
        expect((await wallets.getBalance(cardId))?.liabilityBalance, 3000);
        expect((await wallets.getBalance(cardId))?.availableCredit, 47000);
      } finally {
        await first.close();
      }

      final second = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(second.close);
      final wallets = WalletRepository(second);
      final transfers = TransferRepository(second);
      final transactions = TransactionRepository(second);
      final categories = CategoryRepository(second);

      final reopenedCash = await wallets.getById(cashId);
      final reopenedCard = await wallets.getById(cardId);
      expect(reopenedCash?.openingBalance, 100000);
      expect(reopenedCard?.openingBalance, 5000);
      expect(reopenedCard?.creditLimit, 50000);

      final cashBalance = await wallets.getBalance(cashId);
      final cardBalance = await wallets.getBalance(cardId);
      expect(cashBalance?.balance, 98000);
      expect(cardBalance?.liabilityBalance, 3000);
      expect(cardBalance?.availableCredit, 47000);
      expect(cardBalance?.creditLimit, 50000);

      final storedTransfers = await transfers.getAll();
      expect(storedTransfers, hasLength(1));
      expect(storedTransfers.single.fromWalletId, cashId);
      expect(storedTransfers.single.toWalletId, cardId);
      expect(storedTransfers.single.amount, 2000);

      final allActivities = await wallets.getAllActivities();
      final payment = allActivities.singleWhere(
        (activity) => activity.id == storedTransfers.single.id,
      );
      expect(payment.type, WalletActivityType.transfer);
      expect(payment.isCreditCardPayment, isTrue);
      expect(payment.fromWalletName, 'Cash');
      expect(payment.toWalletName, 'Card');
      expect(payment.amount, 2000);
      expect(payment.currencyCode, 'INR');

      // Card payment is a transfer, never an income/expense transaction.
      expect(await transactions.getAll(), isEmpty);
      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 0);
      expect(
        await categories.getAll(),
        hasLength(DefaultCategories.all.length),
      );
    },
  );

  test(
    'rapid consecutive transfers stay atomic and never overdraw the source',
    () async {
      final database = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final wallets = WalletRepository(database);
      final transfers = TransferRepository(database);
      final source = await createWallet(
        wallets,
        name: 'Source',
        openingBalance: 3000,
      );
      final destination = await createWallet(wallets, name: 'Destination');

      Future<bool> attempt() async {
        try {
          await transfers.create(
            TransferRecord(
              fromWalletId: source.id,
              toWalletId: destination.id,
              amount: 1000,
              currencyCode: 'INR',
              transferDate: now,
            ),
          );
          return true;
        } on InsufficientBalanceException {
          return false;
        }
      }

      final results = await Future.wait(List.generate(5, (_) => attempt()));
      expect(results.where((succeeded) => succeeded).length, 3);
      expect(results.where((succeeded) => !succeeded).length, 2);

      expect((await wallets.getBalance(source.id))?.balance, 0);
      expect((await wallets.getBalance(destination.id))?.balance, 3000);
      expect((await transfers.getAll()).length, 3);

      final duplicate = TransferRecord(
        fromWalletId: source.id,
        toWalletId: destination.id,
        amount: 500,
        currencyCode: 'INR',
        transferDate: now,
      );
      await expectLater(
        transfers.create(duplicate),
        throwsA(isA<InsufficientBalanceException>()),
      );
      expect(await transfers.getAll(includeDeleted: true), hasLength(3));
    },
  );

  test(
    'duplicate rapid submission with the same id applies balance once',
    () async {
      final database = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final wallets = WalletRepository(database);
      final transfers = TransferRepository(database);
      final source = await createWallet(
        wallets,
        name: 'Source',
        openingBalance: 100000,
      );
      final destination = await createWallet(wallets, name: 'Destination');
      final record = TransferRecord(
        id: '22222222-2222-4222-8222-222222222222',
        fromWalletId: source.id,
        toWalletId: destination.id,
        amount: 2500,
        currencyCode: 'INR',
        transferDate: now,
      );

      Future<bool> submit() async {
        try {
          await transfers.create(record);
          return true;
        } on DuplicateTransferException {
          return false;
        }
      }

      final results = await Future.wait([submit(), submit()]);
      expect(results.where((succeeded) => succeeded).length, 1);
      expect(results.where((succeeded) => !succeeded).length, 1);
      expect((await wallets.getBalance(source.id))?.balance, 97500);
      expect((await wallets.getBalance(destination.id))?.balance, 2500);
      expect((await transfers.getAll()).length, 1);
    },
  );

  test(
    'global history distinguishes transfers from income/expense and labels card payments',
    () async {
      final database = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final wallets = WalletRepository(database);
      final categories = CategoryRepository(database);
      final transactions = TransactionRepository(database);
      final transfers = TransferRepository(database);

      final cash = await createWallet(
        wallets,
        name: 'Cash',
        openingBalance: 100000,
      );
      final bank = await createWallet(
        wallets,
        name: 'Bank',
        openingBalance: 50000,
      );
      final card = await createWallet(
        wallets,
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 100000,
      );
      final salary = await categories.create(
        Category(name: 'Bonus', type: CategoryType.income),
      );
      final shopping = await categories.create(
        Category(name: 'Online Shopping', type: CategoryType.expense),
      );
      await transactions.create(
        TransactionRecord(
          type: TransactionType.income,
          title: 'Salary',
          amount: 20000,
          currencyCode: 'INR',
          categoryId: salary.id,
          walletId: bank.id,
          transactionDate: now,
        ),
      );
      await transactions.create(
        TransactionRecord(
          type: TransactionType.expense,
          title: 'Laptop',
          amount: 30000,
          currencyCode: 'INR',
          categoryId: shopping.id,
          walletId: card.id,
          transactionDate: now,
        ),
      );
      final normalTransfer = await transfers.create(
        TransferRecord(
          fromWalletId: cash.id,
          toWalletId: bank.id,
          amount: 5000,
          currencyCode: 'INR',
          transferDate: now,
        ),
      );
      final cardPayment = await addPayment(
        transfers,
        from: bank,
        card: card,
        amount: 10000,
      );

      final all = await wallets.getAllActivities();
      expect(all, hasLength(4));
      final transferEntry = all.singleWhere(
        (activity) => activity.id == normalTransfer.id,
      );
      expect(transferEntry.type, WalletActivityType.transfer);
      expect(transferEntry.isCreditCardPayment, isFalse);
      expect(transferEntry.fromWalletName, 'Cash');
      expect(transferEntry.toWalletName, 'Bank');
      expect(transferEntry.title, 'Transfer: Cash → Bank');

      final paymentEntry = all.singleWhere(
        (activity) => activity.id == cardPayment.id,
      );
      expect(paymentEntry.type, WalletActivityType.transfer);
      expect(paymentEntry.isCreditCardPayment, isTrue);
      expect(paymentEntry.title, 'Credit card payment: Bank → Card');
      expect(paymentEntry.type.isExpense, isFalse);

      final transferOnly = await wallets.getAllActivities(
        filter: WalletActivityFilter.transfers,
      );
      expect(transferOnly.map((activity) => activity.id).toSet(), {
        normalTransfer.id,
        cardPayment.id,
      });
      final incomeOnly = await wallets.getAllActivities(
        filter: WalletActivityFilter.income,
      );
      expect(incomeOnly.map((activity) => activity.title), ['Salary']);
      final expenseOnly = await wallets.getAllActivities(
        filter: WalletActivityFilter.expense,
      );
      expect(expenseOnly.map((activity) => activity.title), ['Laptop']);
      expect(
        expenseOnly.any((activity) => activity.isCreditCardPayment),
        isFalse,
      );

      // Editing the payment reverses the previous effect and applies the new
      // one exactly once; deleting and restoring are also idempotent.
      await transfers.update(
        TransferRecord.fromMap({...cardPayment.toMap(), 'amount': 12000}),
      );
      expect((await wallets.getBalance(bank.id))?.balance, 63000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 18000);

      await transfers.softDelete(cardPayment.id);
      await transfers.softDelete(cardPayment.id);
      expect((await wallets.getBalance(bank.id))?.balance, 75000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 30000);

      await transfers.restore(cardPayment.id);
      await transfers.restore(cardPayment.id);
      expect((await wallets.getBalance(bank.id))?.balance, 63000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 18000);
    },
  );

  test(
    'transfers reject card sources, inactive wallets, self transfers and unsupported rules without side effects',
    () async {
      final database = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final wallets = WalletRepository(database);
      final transfers = TransferRepository(database);

      final cash = await createWallet(
        wallets,
        name: 'Cash',
        openingBalance: 50000,
      );
      final inactive = await createWallet(
        wallets,
        name: 'Inactive',
        openingBalance: 10000,
        isActive: false,
      );
      final card = await createWallet(
        wallets,
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 100000,
        openingBalance: 20000,
      );
      final usd = await createWallet(
        wallets,
        name: 'USD',
        openingBalance: 50000,
        currencyCode: 'USD',
      );

      Future<TransferRecord> attemptTransfer({
        required String from,
        required String to,
        int amount = 1000,
        String currency = 'INR',
      }) {
        return transfers.create(
          TransferRecord(
            fromWalletId: from,
            toWalletId: to,
            amount: amount,
            currencyCode: currency,
            transferDate: now,
          ),
        );
      }

      await expectLater(
        attemptTransfer(from: card.id, to: cash.id),
        throwsA(isA<InvalidTransferException>()),
      );
      final secondCard = await createWallet(
        wallets,
        name: 'Second Card',
        type: WalletType.creditCard,
        creditLimit: 50000,
      );
      await expectLater(
        attemptTransfer(from: card.id, to: secondCard.id),
        throwsA(
          isA<InvalidTransferException>().having(
            (e) => e.message,
            'message',
            contains('Transfers between credit cards are not supported'),
          ),
        ),
      );
      await expectLater(
        attemptTransfer(from: cash.id, to: card.id, amount: 0),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attemptTransfer(from: cash.id, to: cash.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attemptTransfer(from: cash.id, to: inactive.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attemptTransfer(from: cash.id, to: usd.id, currency: 'INR'),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attemptTransfer(from: card.id, to: card.id),
        throwsA(isA<InvalidTransferException>()),
      );

      expect(await transfers.getAll(includeDeleted: true), isEmpty);
      expect((await wallets.getBalance(cash.id))?.balance, 50000);
      expect((await wallets.getBalance(inactive.id))?.balance, 10000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 20000);
      expect((await wallets.getBalance(usd.id))?.balance, 50000);

      // Paying more than the outstanding balance is allowed and becomes a
      // credit balance on the card; the source wallet decreases by the full
      // payment and the card's available credit never exceeds its limit.
      await attemptTransfer(from: cash.id, to: card.id, amount: 25000);
      final paidCard = await wallets.getBalance(card.id);
      expect(paidCard?.liabilityBalance, 0);
      expect(paidCard?.creditBalance, 5000);
      expect(paidCard?.availableCredit, 100000);
      expect((await wallets.getBalance(cash.id))?.balance, 25000);
    },
  );
}
