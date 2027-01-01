import 'dart:io';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/finance/wallet_ledger.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/features/wallets/data/models/wallet_history.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const now = 1700000000000;

  late AppDatabase database;
  late WalletRepository wallets;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late TransferRepository transfers;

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
    String name = 'Test Bank',
    WalletType type = WalletType.bank,
    int openingBalance = 0,
    int creditLimit = 0,
    String currencyCode = 'INR',
    bool isActive = true,
    bool includeInTotal = true,
  }) {
    return wallets.create(
      Wallet(
        name: name,
        type: type,
        openingBalance: openingBalance,
        creditLimit: creditLimit,
        currencyCode: currencyCode,
        isActive: isActive,
        includeInTotal: includeInTotal,
      ),
    );
  }

  Future<Wallet> createCard({
    String name = 'Test Card',
    int creditLimit = 100000,
    int openingBalance = 0,
    String currencyCode = 'INR',
    bool isActive = true,
    bool includeInTotal = true,
  }) => createWallet(
    name: name,
    type: WalletType.creditCard,
    openingBalance: openingBalance,
    creditLimit: creditLimit,
    currencyCode: currencyCode,
    isActive: isActive,
    includeInTotal: includeInTotal,
  );

  Future<Category> createCategory(String name, CategoryType type) async {
    final existing = await categories.getAll(type: type, includeInactive: true);
    for (final category in existing) {
      if (category.parentId == null &&
          category.name.toLowerCase() == name.toLowerCase()) {
        return category;
      }
    }
    return categories.create(Category(name: name, type: type));
  }

  Future<Category> createExpenseCategory([String name = 'Card Test Expense']) =>
      createCategory(name, CategoryType.expense);

  Future<TransactionRecord> addExpense({
    required Wallet card,
    required Category category,
    required int amount,
    String title = 'Card Purchase',
    int date = now,
    int? createdAt,
    String? id,
    String currencyCode = 'INR',
  }) {
    return transactions.create(
      TransactionRecord(
        id: id,
        type: TransactionType.expense,
        title: title,
        amount: amount,
        currencyCode: currencyCode,
        categoryId: category.id,
        walletId: card.id,
        transactionDate: date,
        createdAt: createdAt,
      ),
    );
  }

  Future<TransactionRecord> addIncome({
    required Wallet wallet,
    required Category category,
    required int amount,
    String title = 'Card Refund',
    int date = now,
    int? createdAt,
    String? id,
  }) {
    return transactions.create(
      TransactionRecord(
        id: id,
        type: TransactionType.income,
        title: title,
        amount: amount,
        currencyCode: wallet.currencyCode,
        categoryId: category.id,
        walletId: wallet.id,
        transactionDate: date,
        createdAt: createdAt,
      ),
    );
  }

  Future<TransferRecord> addPayment({
    required Wallet from,
    required Wallet card,
    required int amount,
    int date = now,
    int? createdAt,
    String? id,
    String currencyCode = 'INR',
  }) {
    return transfers.create(
      TransferRecord(
        id: id,
        fromWalletId: from.id,
        toWalletId: card.id,
        amount: amount,
        currencyCode: currencyCode,
        transferDate: date,
        createdAt: createdAt,
      ),
    );
  }

  Future<void> expectCard(
    Wallet card, {
    required int outstanding,
    required int creditBalance,
    required int availableCredit,
  }) async {
    final balance = await wallets.getBalance(card.id);
    expect(balance, isNotNull);
    expect(balance!.liabilityBalance, outstanding);
    expect(balance.balance, outstanding);
    expect(balance.creditBalance, creditBalance);
    expect(balance.availableCredit, availableCredit);
  }

  group('creation, limits and validation', () {
    test('creates cards with limit and zero balances', () async {
      final card = await createCard(
        name: 'Card A',
        creditLimit: 500000,
        openingBalance: 0,
      );
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 0,
        availableCredit: 500000,
      );
      final balance = await wallets.getBalance(card.id);
      expect(balance?.creditLimit, 500000);
      expect(balance?.isCreditOverLimit, isFalse);
      expect(balance?.creditUtilizationPercent, 0);
      expect(balance?.creditAvailablePercent, 100);
    });

    test('rejects non-positive credit limits and normalizes asset limits', () async {
      await expectLater(
        createCard(name: 'Zero Limit', creditLimit: 0),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        createCard(name: 'Negative Limit', creditLimit: -1),
        throwsA(isA<WalletValidationException>()),
      );
      final savings = await createWallet(
        name: 'Savings',
        type: WalletType.savings,
        creditLimit: 50000,
      );
      expect(savings.creditLimit, 0);
    });

    test('allows over-limit opening and negative opening as overpayment', () async {
      final overLimit = await createCard(
        name: 'Over Limit Opening',
        creditLimit: 50000,
        openingBalance: 60000,
      );
      await expectCard(
        overLimit,
        outstanding: 60000,
        creditBalance: 0,
        availableCredit: -10000,
      );
      final overBalance = await wallets.getBalance(overLimit.id);
      expect(overBalance?.isCreditOverLimit, isTrue);
      expect(overBalance?.creditUtilizationPercent, 120);
      expect(overBalance?.creditUtilization, closeTo(1.2, 1e-9));

      final creditOpening = await createCard(
        name: 'Credit Opening',
        creditLimit: 50000,
        openingBalance: -10000,
      );
      await expectCard(
        creditOpening,
        outstanding: 0,
        creditBalance: 10000,
        availableCredit: 50000,
      );
      final creditBalance = await wallets.getBalance(creditOpening.id);
      expect(creditBalance?.hasCreditBalance, isTrue);
      expect(creditBalance?.isCreditOverLimit, isFalse);
      expect(creditBalance?.creditUtilizationPercent, 0);

      final summary = await wallets.getSummary();
      expect(summary.liabilityOutstandingFor('INR'), 60000);
      expect(summary.creditBalanceFor('INR'), 10000);
      expect(summary.creditLimitFor('INR'), 100000);
      expect(summary.availableCreditFor('INR'), 40000);
      expect(summary.totalCreditBalance, 10000);
    });
  });

  group('spending and over-limit activity', () {
    test('spending increases outstanding and over-limit expenses are recorded', () async {
      final bank = await createWallet(
        name: 'Spend Bank',
        openingBalance: 500000,
      );
      final card = await createCard(
        name: 'Spend Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();

      await addExpense(card: card, category: category, amount: 25000);
      await expectCard(
        card,
        outstanding: 25000,
        creditBalance: 0,
        availableCredit: 75000,
      );
      var balance = await wallets.getBalance(card.id);
      expect(balance?.creditUtilizationPercent, 25);
      expect((await wallets.getBalance(bank.id))?.balance, 500000);

      final overLimitExpense = await addExpense(
        card: card,
        category: category,
        amount: 90000,
      );
      expect(overLimitExpense.amount, 90000);
      await expectCard(
        card,
        outstanding: 115000,
        creditBalance: 0,
        availableCredit: -15000,
      );
      balance = await wallets.getBalance(card.id);
      expect(balance?.isCreditOverLimit, isTrue);
      expect(balance?.creditUtilizationPercent, closeTo(115, 1e-9));
      expect(balance?.creditUtilization, closeTo(1.15, 1e-9));
      expect((await wallets.getBalance(bank.id))?.balance, 500000);

      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.expense, 115000);
      expect(totals.income, 0);
    });

    test('overpayment is consumed before new debt and is path independent', () async {
      final bank = await createWallet(
        name: 'Path Bank',
        openingBalance: 500000,
      );
      final card = await createCard(
        name: 'Path Card',
        creditLimit: 100000,
      );
      final other = await createCard(
        name: 'Other Path Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();

      await addPayment(from: bank, card: card, amount: 40000);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 40000,
        availableCredit: 100000,
      );

      await addExpense(card: card, category: category, amount: 15000);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 25000,
        availableCredit: 100000,
      );

      await addExpense(card: card, category: category, amount: 30000);
      await expectCard(
        card,
        outstanding: 5000,
        creditBalance: 0,
        availableCredit: 95000,
      );

      // Reversing the order on a second card produces the same final state.
      await addExpense(card: other, category: category, amount: 45000);
      await addPayment(from: bank, card: other, amount: 40000);
      await expectCard(
        other,
        outstanding: 5000,
        creditBalance: 0,
        availableCredit: 95000,
      );

      expect((await wallets.getBalance(bank.id))?.balance, 420000);
      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 90000);
    });
  });

  group('payments and overpayments', () {
    test('multiple payments and overpayment keep source, credit balance and available separate', () async {
      final bank = await createWallet(
        name: 'Pay Bank',
        openingBalance: 200000,
      );
      final card = await createCard(
        name: 'Pay Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();
      await addExpense(card: card, category: category, amount: 30000);

      await addPayment(from: bank, card: card, amount: 10000);
      await expectCard(
        card,
        outstanding: 20000,
        creditBalance: 0,
        availableCredit: 80000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 190000);

      await addPayment(from: bank, card: card, amount: 5000);
      await expectCard(
        card,
        outstanding: 15000,
        creditBalance: 0,
        availableCredit: 85000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 185000);

      await addPayment(from: bank, card: card, amount: 20000);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 5000,
        availableCredit: 100000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 165000);

      final summary = await wallets.getSummary();
      expect(summary.assetTotalFor('INR'), 165000);
      expect(summary.liabilityOutstandingFor('INR'), 0);
      expect(summary.creditBalanceFor('INR'), 5000);
      expect(summary.availableCreditFor('INR'), 100000);

      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 30000);
    });

    test('rejects invalid payments without side effects', () async {
      final bank = await createWallet(
        name: 'Valid Bank',
        openingBalance: 100000,
      );
      final poorBank = await createWallet(
        name: 'Poor Bank',
        openingBalance: 5000,
      );
      final inactiveBank = await createWallet(
        name: 'Inactive Bank',
        openingBalance: 100000,
        isActive: false,
      );
      final usdBank = await createWallet(
        name: 'USD Bank',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      final inactiveCard = await createCard(
        name: 'Inactive Card',
        isActive: false,
      );
      final card = await createCard(
        name: 'Valid Card',
        creditLimit: 100000,
        openingBalance: 20000,
      );
      final secondCard = await createCard(
        name: 'Second Card',
        creditLimit: 50000,
      );

      Future<TransferRecord> attempt({
        required String from,
        required String to,
        int amount = 1000,
        String currency = 'INR',
      }) => transfers.create(
        TransferRecord(
          fromWalletId: from,
          toWalletId: to,
          amount: amount,
          currencyCode: currency,
          transferDate: now,
        ),
      );

      await expectLater(
        attempt(from: bank.id, to: card.id, amount: 0),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: bank.id, to: card.id, amount: -100),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: bank.id, to: bank.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: poorBank.id, to: card.id, amount: 10000),
        throwsA(isA<InsufficientBalanceException>()),
      );
      await expectLater(
        attempt(from: inactiveBank.id, to: card.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: bank.id, to: inactiveCard.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: usdBank.id, to: card.id),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        attempt(from: card.id, to: bank.id),
        throwsA(
          isA<InvalidTransferException>().having(
            (e) => e.message,
            'message',
            contains('Credit cards cannot be used as a transfer source'),
          ),
        ),
      );
      await expectLater(
        attempt(from: card.id, to: secondCard.id),
        throwsA(
          isA<InvalidTransferException>().having(
            (e) => e.message,
            'message',
            contains('Transfers between credit cards are not supported'),
          ),
        ),
      );

      expect(await transfers.getAll(includeDeleted: true), isEmpty);
      expect((await wallets.getBalance(bank.id))?.balance, 100000);
      expect((await wallets.getBalance(poorBank.id))?.balance, 5000);
      expect((await wallets.getBalance(inactiveBank.id))?.balance, 100000);
      expect((await wallets.getBalance(usdBank.id))?.balance, 100000);
      await expectCard(
        card,
        outstanding: 20000,
        creditBalance: 0,
        availableCredit: 80000,
      );
      await expectCard(
        secondCard,
        outstanding: 0,
        creditBalance: 0,
        availableCredit: 50000,
      );
    });
  });

  group('edits, deletes and restores', () {
    test('limit edits never change outstanding balance', () async {
      final card = await createCard(
        name: 'Limit Card',
        creditLimit: 100000,
        openingBalance: 30000,
      );
      final category = await createExpenseCategory();
      await addExpense(card: card, category: category, amount: 20000);
      await expectCard(
        card,
        outstanding: 50000,
        creditBalance: 0,
        availableCredit: 50000,
      );

      await wallets.update(card.copyWith(creditLimit: 20000));
      await expectCard(
        card,
        outstanding: 50000,
        creditBalance: 0,
        availableCredit: -30000,
      );
      expect((await wallets.getBalance(card.id))?.isCreditOverLimit, isTrue);

      await wallets.update(card.copyWith(creditLimit: 500000));
      await expectCard(
        card,
        outstanding: 50000,
        creditBalance: 0,
        availableCredit: 450000,
      );
      expect((await wallets.getBalance(card.id))?.isCreditOverLimit, isFalse);

      await expectLater(
        wallets.update(card.copyWith(creditLimit: 0)),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        wallets.update(card.copyWith(creditLimit: -100)),
        throwsA(isA<WalletValidationException>()),
      );
      await expectCard(
        card,
        outstanding: 50000,
        creditBalance: 0,
        availableCredit: 450000,
      );
    });

    test('expense edits can change amount and card preserving both cards', () async {
      final bank = await createWallet(
        name: 'Edit Bank',
        openingBalance: 500000,
      );
      final cardA = await createCard(
        name: 'Edit Card A',
        creditLimit: 100000,
      );
      final cardB = await createCard(
        name: 'Edit Card B',
        creditLimit: 50000,
      );
      final category = await createExpenseCategory();
      final purchase = await addExpense(
        card: cardA,
        category: category,
        amount: 20000,
      );
      await addPayment(from: bank, card: cardA, amount: 5000);
      await expectCard(
        cardA,
        outstanding: 15000,
        creditBalance: 0,
        availableCredit: 85000,
      );

      await transactions.update(
        TransactionRecord.fromMap({
          ...purchase.toMap(),
          'amount': 30000,
          'wallet_id': cardB.id,
        }),
      );
      await expectCard(
        cardA,
        outstanding: 0,
        creditBalance: 5000,
        availableCredit: 100000,
      );
      await expectCard(
        cardB,
        outstanding: 30000,
        creditBalance: 0,
        availableCredit: 20000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 495000);

      await transactions.update(
        TransactionRecord.fromMap({
          ...purchase.toMap(),
          'amount': 30000,
          'wallet_id': cardA.id,
        }),
      );
      await expectCard(
        cardA,
        outstanding: 25000,
        creditBalance: 0,
        availableCredit: 75000,
      );
      await expectCard(
        cardB,
        outstanding: 0,
        creditBalance: 0,
        availableCredit: 50000,
      );
      expect((await transactions.getTotals(currencyCode: 'INR')).expense, 30000);
      expect((await transactions.getTotals(currencyCode: 'INR')).income, 0);
    });

    test('payment edits can change amount and card and invalid edits stay atomic', () async {
      final bank = await createWallet(
        name: 'Payment Edit Bank',
        openingBalance: 500000,
      );
      final cardA = await createCard(
        name: 'Payment Card A',
        creditLimit: 100000,
      );
      final cardB = await createCard(
        name: 'Payment Card B',
        creditLimit: 50000,
      );
      final category = await createExpenseCategory();
      await addExpense(card: cardA, category: category, amount: 30000);
      final payment = await addPayment(from: bank, card: cardA, amount: 5000);
      await expectCard(
        cardA,
        outstanding: 25000,
        creditBalance: 0,
        availableCredit: 75000,
      );

      await transfers.update(
        TransferRecord.fromMap({...payment.toMap(), 'amount': 10000}),
      );
      await expectCard(
        cardA,
        outstanding: 20000,
        creditBalance: 0,
        availableCredit: 80000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 490000);

      await transfers.update(
        TransferRecord.fromMap({
          ...payment.toMap(),
          'amount': 40000,
          'to_wallet_id': cardB.id,
        }),
      );
      await expectCard(
        cardA,
        outstanding: 30000,
        creditBalance: 0,
        availableCredit: 70000,
      );
      await expectCard(
        cardB,
        outstanding: 0,
        creditBalance: 40000,
        availableCredit: 50000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 460000);

      // An invalid edit leaves the previous active payment untouched.
      await expectLater(
        transfers.update(
          TransferRecord.fromMap({
            ...payment.toMap(),
            'amount': 600000,
            'to_wallet_id': cardB.id,
          }),
        ),
        throwsA(isA<InsufficientBalanceException>()),
      );
      await expectLater(
        transfers.update(
          TransferRecord.fromMap({
            ...payment.toMap(),
            'amount': 1000,
            'from_wallet_id': cardA.id,
            'to_wallet_id': bank.id,
          }),
        ),
        throwsA(
          isA<InvalidTransferException>().having(
            (e) => e.message,
            'message',
            contains('Credit cards cannot be used as a transfer source'),
          ),
        ),
      );
      await expectCard(
        cardA,
        outstanding: 30000,
        creditBalance: 0,
        availableCredit: 70000,
      );
      await expectCard(
        cardB,
        outstanding: 0,
        creditBalance: 40000,
        availableCredit: 50000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 460000);
    });

    test('deleting and restoring expenses and payments is idempotent', () async {
      final bank = await createWallet(
        name: 'Delete Bank',
        openingBalance: 500000,
      );
      final card = await createCard(
        name: 'Delete Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();
      final purchase = await addExpense(
        card: card,
        category: category,
        amount: 30000,
      );
      final payment = await addPayment(from: bank, card: card, amount: 50000);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 20000,
        availableCredit: 100000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 450000);

      await transactions.softDelete(purchase.id);
      await transactions.softDelete(purchase.id);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 50000,
        availableCredit: 100000,
      );
      await transactions.restore(purchase.id);
      await transactions.restore(purchase.id);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 20000,
        availableCredit: 100000,
      );

      await transfers.softDelete(payment.id);
      await transfers.softDelete(payment.id);
      await expectCard(
        card,
        outstanding: 30000,
        creditBalance: 0,
        availableCredit: 70000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 500000);

      await transfers.restore(payment.id);
      await transfers.restore(payment.id);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 20000,
        availableCredit: 100000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 450000);

      // Editing soft-deleted rows is rejected until they are restored.
      await transactions.softDelete(purchase.id);
      await expectLater(
        transactions.update(
          TransactionRecord.fromMap({...purchase.toMap(), 'amount': 1000}),
        ),
        throwsA(isA<TransactionNotFoundException>()),
      );
      await transfers.softDelete(payment.id);
      await expectLater(
        transfers.update(
          TransferRecord.fromMap({...payment.toMap(), 'amount': 1000}),
        ),
        throwsA(isA<InvalidTransferException>()),
      );
      await transactions.restore(purchase.id);
      await transfers.restore(payment.id);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 20000,
        availableCredit: 100000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 450000);
    });

    test('restoring a payment after reduced spending creates overpayment atomically', () async {
      final bank = await createWallet(
        name: 'Restore Bank',
        openingBalance: 100000,
      );
      final card = await createCard(
        name: 'Restore Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();
      final purchase = await addExpense(
        card: card,
        category: category,
        amount: 10000,
      );
      final payment = await addPayment(from: bank, card: card, amount: 8000);
      await expectCard(
        card,
        outstanding: 2000,
        creditBalance: 0,
        availableCredit: 98000,
      );

      await transfers.softDelete(payment.id);
      await transactions.update(
        TransactionRecord.fromMap({...purchase.toMap(), 'amount': 5000}),
      );
      await expectCard(
        card,
        outstanding: 5000,
        creditBalance: 0,
        availableCredit: 95000,
      );

      await transfers.restore(payment.id);
      await transfers.restore(payment.id);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 3000,
        availableCredit: 100000,
      );
      expect((await wallets.getBalance(bank.id))?.balance, 92000);
      expect(await transfers.getAll(), hasLength(1));
    });
  });

  group('backdated and deterministic history', () {
    test('running outstanding and overpayment follow chronological deterministic order', () async {
      final bank = await createWallet(
        name: 'Ledger Bank',
        openingBalance: 500000,
      );
      final card = await createCard(
        name: 'Ledger Card',
        creditLimit: 100000,
      );
      final category = await createExpenseCategory();
      final salary = await createCategory('Card Test Refund', CategoryType.income);

      // Inserted out of chronological order.
      final paymentDate3000 = await addPayment(
        from: bank,
        card: card,
        amount: 12000,
        date: 3000,
        createdAt: 4000,
        id: '00000000-0000-4000-8000-000000000002',
      );
      final expenseDate1000 = await addExpense(
        card: card,
        category: category,
        amount: 10000,
        date: 1000,
        createdAt: 1000,
        id: '00000000-0000-4000-8000-000000000010',
      );
      final paymentDate2000 = await addPayment(
        from: bank,
        card: card,
        amount: 15000,
        date: 2000,
        createdAt: 3000,
      );
      final expenseDate2000 = await addExpense(
        card: card,
        category: category,
        amount: 3000,
        date: 2000,
        createdAt: 2000,
        id: '30000000-0000-4000-8000-000000000001',
      );
      final expenseDate3000 = await addExpense(
        card: card,
        category: category,
        amount: 10000,
        date: 3000,
        createdAt: 4000,
        id: 'ffffffff-ffff-4fff-8fff-ffffffffffff',
      );

      var ledger = await wallets.getLedger(card.id);
      expect(ledger.map((entry) => entry.id).toList(), [
        expenseDate1000.id,
        expenseDate2000.id,
        paymentDate2000.id,
        expenseDate3000.id,
        paymentDate3000.id,
      ]);
      expect(ledger.map((entry) => entry.type).toList(), [
        WalletLedgerEntryType.expense,
        WalletLedgerEntryType.expense,
        WalletLedgerEntryType.transferIn,
        WalletLedgerEntryType.expense,
        WalletLedgerEntryType.transferIn,
      ]);
      expect(ledger.map((entry) => entry.balanceAfter).toList(), [
        10000,
        13000,
        0,
        8000,
        0,
      ]);
      expect(ledger.map((entry) => entry.creditBalanceAfter).toList(), [
        0,
        0,
        2000,
        0,
        4000,
      ]);
      expect(ledger[2].balance, 0);
      expect(ledger[2].creditBalance, 2000);

      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 4000,
        availableCredit: 100000,
      );
      final asOf2000 = await wallets.getBalance(card.id, asOf: 2000);
      expect(asOf2000?.liabilityBalance, 0);
      expect(asOf2000?.creditBalance, 2000);
      expect(asOf2000?.availableCredit, 100000);
      final asOf1500 = await wallets.getBalance(card.id, asOf: 1500);
      expect(asOf1500?.liabilityBalance, 10000);
      expect(asOf1500?.creditBalance, 0);
      expect(asOf1500?.availableCredit, 90000);

      final filteredLedger = await wallets.getLedger(card.id, fromDate: 3000);
      expect(filteredLedger.map((entry) => entry.id).toList(), [
        expenseDate3000.id,
        paymentDate3000.id,
      ]);
      expect(filteredLedger.map((entry) => entry.balanceAfter).toList(), [
        8000,
        0,
      ]);
      expect(filteredLedger.map((entry) => entry.creditBalanceAfter).toList(), [
        0,
        4000,
      ]);

      // A later backdated entry shifts all following running balances.
      final backdated = await addExpense(
        card: card,
        category: category,
        amount: 2000,
        date: 500,
        createdAt: 9999,
        id: '90000000-0000-4000-8000-000000000001',
      );
      ledger = await wallets.getLedger(card.id);
      expect(ledger.first.id, backdated.id);
      expect(ledger.map((entry) => entry.balanceAfter).toList(), [
        2000,
        12000,
        15000,
        0,
        10000,
        0,
      ]);
      expect(ledger.map((entry) => entry.creditBalanceAfter).toList(), [
        0,
        0,
        0,
        0,
        0,
        2000,
      ]);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 2000,
        availableCredit: 100000,
      );
      final financial = await wallets.getFinancialSummary(card.id);
      expect(financial.currentBalance, 0);
      expect(financial.creditBalance, 2000);
      expect(financial.availableCredit, 100000);
      expect(financial.isLiability, isTrue);

      // A card income/refund reduces outstanding too.
      final refund = await addIncome(
        wallet: card,
        category: salary,
        amount: 5000,
        date: 3000,
        createdAt: 5000,
      );
      expect(refund.type, TransactionType.income);
      await expectCard(
        card,
        outstanding: 0,
        creditBalance: 7000,
        availableCredit: 100000,
      );
    });
  });

  group('multiple cards, state changes and lifecycle', () {
    test('multiple cards and currencies stay isolated and aggregate separately', () async {
      final inrBank = await createWallet(
        name: 'Multi INR Bank',
        openingBalance: 500000,
      );
      final usdBank = await createWallet(
        name: 'Multi USD Bank',
        openingBalance: 500000,
        currencyCode: 'USD',
      );
      final inrCardA = await createCard(
        name: 'Multi INR A',
        creditLimit: 100000,
      );
      final inrCardB = await createCard(
        name: 'Multi INR B',
        creditLimit: 50000,
        openingBalance: 20000,
      );
      final usdCard = await createCard(
        name: 'Multi USD',
        creditLimit: 200000,
        currencyCode: 'USD',
      );
      final category = await createExpenseCategory();

      await addExpense(card: inrCardA, category: category, amount: 30000);
      await addExpense(card: inrCardB, category: category, amount: 10000);
      await addExpense(
        card: usdCard,
        category: category,
        amount: 50000,
        currencyCode: 'USD',
      );
      await addPayment(from: inrBank, card: inrCardA, amount: 10000);
      await addPayment(
        from: usdBank,
        card: usdCard,
        amount: 60000,
        currencyCode: 'USD',
      );

      await expectCard(
        inrCardA,
        outstanding: 20000,
        creditBalance: 0,
        availableCredit: 80000,
      );
      await expectCard(
        inrCardB,
        outstanding: 30000,
        creditBalance: 0,
        availableCredit: 20000,
      );
      await expectCard(
        usdCard,
        outstanding: 0,
        creditBalance: 10000,
        availableCredit: 200000,
      );
      expect((await wallets.getBalance(inrBank.id))?.balance, 490000);
      expect((await wallets.getBalance(usdBank.id))?.balance, 440000);

      final summary = await wallets.getSummary();
      expect(summary.liabilityOutstandingFor('INR'), 50000);
      expect(summary.creditLimitFor('INR'), 150000);
      expect(summary.availableCreditFor('INR'), 100000);
      expect(summary.creditBalanceFor('INR'), 0);
      expect(summary.liabilityOutstandingFor('USD'), 0);
      expect(summary.creditBalanceFor('USD'), 10000);
      expect(summary.creditLimitFor('USD'), 200000);
      expect(summary.availableCreditFor('USD'), 200000);
      expect(summary.assetTotalFor('INR'), 490000);
      expect(summary.assetTotalFor('USD'), 440000);

      await expectLater(
        addPayment(from: inrBank, card: usdCard, amount: 1000),
        throwsA(isA<InvalidTransferException>()),
      );
      expect(await transfers.getAll(), hasLength(2));
    });

    test('deactivate, exclude and delete-with-history preserve balances where allowed', () async {
      final card = await createCard(
        name: 'Lifecycle Card',
        creditLimit: 100000,
        openingBalance: 50000,
      );
      final category = await createExpenseCategory();
      await addExpense(card: card, category: category, amount: 10000);
      await expectCard(
        card,
        outstanding: 60000,
        creditBalance: 0,
        availableCredit: 40000,
      );

      await wallets.setActive(card.id, isActive: false);
      await expectCard(
        card,
        outstanding: 60000,
        creditBalance: 0,
        availableCredit: 40000,
      );
      expect((await wallets.getBalance(card.id))?.isActive, isFalse);
      final inactiveFinancial = await wallets.getFinancialSummary(card.id);
      expect(inactiveFinancial.currentBalance, 60000);
      expect(inactiveFinancial.availableCredit, 40000);
      expect(inactiveFinancial.creditBalance, 0);
      final inactiveSummary = await wallets.getSummary();
      expect(inactiveSummary.liabilityOutstandingFor('INR'), 0);
      expect(inactiveSummary.creditLimitFor('INR'), 0);
      expect(inactiveSummary.activeCount, 0);
      expect(inactiveSummary.totalCount, 1);

      await expectLater(
        addExpense(card: card, category: category, amount: 1000),
        throwsA(isA<InvalidTransactionException>()),
      );
      final bank = await createWallet(
        name: 'Lifecycle Bank',
        openingBalance: 100000,
      );
      await expectLater(
        addPayment(from: bank, card: card, amount: 1000),
        throwsA(isA<InvalidTransferException>()),
      );

      await wallets.setActive(card.id, isActive: true);
      await addExpense(card: card, category: category, amount: 5000);
      await expectCard(
        card,
        outstanding: 65000,
        creditBalance: 0,
        availableCredit: 35000,
      );

      final excluded = await wallets.update(
        card.copyWith(includeInTotal: false),
      );
      expect(excluded.includeInTotal, isFalse);
      await expectCard(
        card,
        outstanding: 65000,
        creditBalance: 0,
        availableCredit: 35000,
      );
      final summaryAfterExclude = await wallets.getSummary();
      expect(summaryAfterExclude.assetTotalFor('INR'), 100000);
      expect(summaryAfterExclude.liabilityOutstandingFor('INR'), 65000);

      await expectLater(
        wallets.delete(card.id),
        throwsA(isA<WalletDeletionNotAllowedException>()),
      );
      await expectCard(
        card,
        outstanding: 65000,
        creditBalance: 0,
        availableCredit: 35000,
      );
      expect(await wallets.getById(card.id), isNotNull);

      final unused = await createCard(
        name: 'Unused Card',
        creditLimit: 25000,
      );
      await wallets.delete(unused.id);
      expect(await wallets.getById(unused.id), isNull);
    });
  });

  group('history filters and persistence', () {
    test('card activity filter keeps payments as transfers, not income or expense', () async {
      final bank = await createWallet(
        name: 'History Bank',
        openingBalance: 200000,
      );
      final card = await createCard(
        name: 'History Card',
        creditLimit: 100000,
      );
      final expenseCategory = await createExpenseCategory();
      final incomeCategory = await createCategory(
        'History Income',
        CategoryType.income,
      );
      await addExpense(
        card: card,
        category: expenseCategory,
        amount: 15000,
        date: 1000,
        title: 'History Purchase',
      );
      await addIncome(
        wallet: bank,
        category: incomeCategory,
        amount: 20000,
        date: 1500,
        title: 'History Salary',
      );
      final firstPayment = await addPayment(
        from: bank,
        card: card,
        amount: 5000,
        date: 2000,
      );
      final secondPayment = await addPayment(
        from: bank,
        card: card,
        amount: 4000,
        date: 3000,
      );

      final allCard = await wallets.getWalletActivities(card.id);
      expect(allCard.map((activity) => activity.title).toSet(), {
        'History Purchase',
        'Credit card payment from History Bank',
      });
      final cardTransfers = await wallets.getWalletActivities(
        card.id,
        filter: WalletActivityFilter.transfers,
      );
      expect(cardTransfers.map((activity) => activity.id).toSet(), {
        firstPayment.id,
        secondPayment.id,
      });
      expect(
        cardTransfers.every((activity) => activity.isCreditCardPayment),
        isTrue,
      );
      final cardExpenses = await wallets.getWalletActivities(
        card.id,
        filter: WalletActivityFilter.expense,
      );
      expect(cardExpenses.map((activity) => activity.title), [
        'History Purchase',
      ]);
      expect(cardExpenses.every((activity) => activity.isCreditCardPayment), isFalse);
      final cardIncome = await wallets.getWalletActivities(
        card.id,
        filter: WalletActivityFilter.income,
      );
      expect(cardIncome, isEmpty);

      final dateFiltered = await wallets.getWalletActivities(
        card.id,
        fromDate: 2000,
        toDate: 2000,
      );
      expect(dateFiltered.map((activity) => activity.id), [firstPayment.id]);

      final globalTransfers = await wallets.getAllActivities(
        filter: WalletActivityFilter.transfers,
      );
      expect(globalTransfers.map((activity) => activity.id).toSet(), {
        firstPayment.id,
        secondPayment.id,
      });
      final transactionsFiltered = await transactions.getAll(
        type: TransactionType.expense,
        walletId: card.id,
        fromDate: 1000,
        toDate: 1000,
      );
      expect(transactionsFiltered.map((item) => item.id).toList(), [
        cardExpenses.single.id,
      ]);
      final transfersFiltered = await transfers.getAll(
        walletId: card.id,
        fromDate: 3000,
        toDate: 3000,
      );
      expect(transfersFiltered.map((item) => item.id), [secondPayment.id]);

      await transfers.softDelete(firstPayment.id);
      expect(
        (await wallets.getWalletActivities(
          card.id,
          filter: WalletActivityFilter.transfers,
        )).map((activity) => activity.id),
        [secondPayment.id],
      );
      await transfers.restore(firstPayment.id);
      expect(
        (await wallets.getWalletActivities(
          card.id,
          filter: WalletActivityFilter.transfers,
        )).map((activity) => activity.id).toSet(),
        {firstPayment.id, secondPayment.id},
      );
    });

    test('overpayment and balances persist across database restart', () async {
      final dir = await Directory.systemTemp.createTemp(
        'avenlo_card_management_restart',
      );
      final dbPath = p.join(dir.path, 'avenlo.db');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      const bankIdKey = 'bank';
      const cardIdKey = 'card';
      final first = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      late String bankId;
      late String cardId;
      try {
        final firstWallets = WalletRepository(first);
        final firstCategories = CategoryRepository(first);
        final firstTransactions = TransactionRepository(first);
        final firstTransfers = TransferRepository(first);
        final bank = await firstWallets.create(
          Wallet(
            name: 'Restart Bank',
            type: WalletType.bank,
            openingBalance: 300000,
            currencyCode: 'INR',
          ),
        );
        final card = await firstWallets.create(
          Wallet(
            name: 'Restart Card',
            type: WalletType.creditCard,
            openingBalance: 60000,
            creditLimit: 50000,
            currencyCode: 'INR',
          ),
        );
        bankId = bank.id;
        cardId = card.id;
        final category = await firstCategories.create(
          Category(name: 'Restart Expense', type: CategoryType.expense),
        );
        await firstTransactions.create(
          TransactionRecord(
            type: TransactionType.expense,
            title: 'Restart purchase',
            amount: 10000,
            currencyCode: 'INR',
            categoryId: category.id,
            walletId: card.id,
            transactionDate: now,
          ),
        );
        // Card net: 60000 + 10000 - 75000 = -5000 (overpayment).
        await firstTransfers.create(
          TransferRecord(
            fromWalletId: bank.id,
            toWalletId: card.id,
            amount: 75000,
            currencyCode: 'INR',
            transferDate: now,
          ),
        );
        final before = await firstWallets.getBalance(cardId);
        expect(before?.liabilityBalance, 0);
        expect(before?.creditBalance, 5000);
        expect(before?.availableCredit, 50000);
      } finally {
        await first.close();
      }

      final second = AppDatabase.forTesting(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      addTearDown(second.close);
      final reopenedWallets = WalletRepository(second);
      final reopenedTransactions = TransactionRepository(second);
      final reopenedTransfers = TransferRepository(second);

      final reopenedCard = await reopenedWallets.getById(cardId);
      expect(reopenedCard?.openingBalance, 60000);
      expect(reopenedCard?.creditLimit, 50000);
      final reopenedBalance = await reopenedWallets.getBalance(cardId);
      expect(reopenedBalance?.liabilityBalance, 0);
      expect(reopenedBalance?.creditBalance, 5000);
      expect(reopenedBalance?.availableCredit, 50000);
      expect((await reopenedWallets.getBalance(bankId))?.balance, 225000);
      expect((await reopenedTransactions.getAll()).single.title, 'Restart purchase');
      expect((await reopenedTransactions.getTotals(currencyCode: 'INR')).income, 0);
      expect((await reopenedTransactions.getTotals(currencyCode: 'INR')).expense, 10000);
      expect((await reopenedTransfers.getAll()).single.amount, 75000);
      final ledger = await reopenedWallets.getLedger(cardId);
      expect(ledger, hasLength(2));
      expect(ledger.last.balanceAfter, 0);
      expect(ledger.last.creditBalanceAfter, 5000);

      // Keep keys referenced so analyzer does not warn about unused constants.
      expect(bankIdKey, 'bank');
      expect(cardIdKey, 'card');
    });
  });
}
