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
    String name = 'Bank',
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

  Future<Wallet> createCard({
    String name = 'Card',
    int creditLimit = 100000,
    int openingBalance = 0,
    String currencyCode = 'INR',
    bool isActive = true,
  }) => createWallet(
    name: name,
    type: WalletType.creditCard,
    openingBalance: openingBalance,
    creditLimit: creditLimit,
    currencyCode: currencyCode,
    isActive: isActive,
  );

  Future<Category> createExpenseCategory([String name = 'Online Shopping']) =>
      categories.create(Category(name: name, type: CategoryType.expense));

  Future<TransactionRecord> addPurchase({
    required Wallet card,
    required Category category,
    int amount = 25000,
    String title = 'Purchase',
  }) {
    return transactions.create(
      TransactionRecord(
        type: TransactionType.expense,
        title: title,
        amount: amount,
        currencyCode: card.currencyCode,
        categoryId: category.id,
        walletId: card.id,
        transactionDate: now,
      ),
    );
  }

  Future<TransferRecord> addPayment({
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
    'credit card stores limit and computes outstanding and available credit',
    () async {
      final card = await createCard(
        name: 'Card A',
        creditLimit: 100000,
        openingBalance: 0,
      );
      await createCard(name: 'Card B', creditLimit: 50000);
      await createCard(
        name: 'USD Card',
        creditLimit: 200000,
        currencyCode: 'USD',
      );

      final balance = await wallets.getBalance(card.id);
      expect(balance?.creditLimit, 100000);
      expect(balance?.assetBalance, isNull);
      expect(balance?.liabilityBalance, 0);
      expect(balance?.balance, 0);
      expect(balance?.availableCredit, 100000);

      final summary = await wallets.getSummary();
      expect(summary.creditLimitFor('INR'), 150000);
      expect(summary.liabilityOutstandingFor('INR'), 0);
      expect(summary.availableCreditFor('INR'), 150000);
      expect(summary.creditLimitFor('USD'), 200000);
      expect(summary.availableCreditFor('USD'), 200000);

      final financial = await wallets.getFinancialSummary(card.id);
      expect(financial.creditLimit, 100000);
      expect(financial.availableCredit, 100000);
      expect(financial.isLiability, isTrue);
    },
  );

  test(
    'aggregates active credit cards once with consistent utilization',
    () async {
      final creditNew = await createCard(
        name: 'Credit New',
        creditLimit: 700000,
        openingBalance: 900000,
      );
      final t3 = await createCard(
        name: 'T3',
        creditLimit: 600000,
        openingBalance: 239000,
      );
      await createCard(
        name: 'Inactive Card',
        creditLimit: 1000000,
        openingBalance: 500000,
        isActive: false,
      );

      final creditNewBalance = await wallets.getBalance(creditNew.id);
      expect(creditNewBalance?.availableCredit, -200000);
      expect(
        creditNewBalance?.creditUtilizationPercent,
        closeTo(128.5714, 0.001),
      );
      expect(
        creditNewBalance?.creditAvailablePercent,
        closeTo(-28.5714, 0.001),
      );
      expect(creditNewBalance?.isCreditOverLimit, isTrue);

      final t3Balance = await wallets.getBalance(t3.id);
      expect(t3Balance?.availableCredit, 361000);
      expect(t3Balance?.creditUtilizationPercent, closeTo(39.8333, 0.001));
      expect(t3Balance?.creditAvailablePercent, closeTo(60.1667, 0.001));
      expect(t3Balance?.isCreditOverLimit, isFalse);

      final summary = await wallets.getSummary();
      expect(summary.totalCount, 3);
      expect(summary.activeCount, 2);
      expect(summary.liabilityOutstandingFor('INR'), 1139000);
      expect(summary.creditLimitFor('INR'), 1300000);
      expect(summary.availableCreditFor('INR'), 161000);
      expect(summary.creditUtilizationPercent, closeTo(87.6154, 0.001));
      expect(summary.creditAvailablePercent, closeTo(12.3846, 0.001));
      expect(summary.creditOverLimit, isFalse);
    },
  );

  test(
    'validates credit limit and normalizes non-credit-card limits',
    () async {
      await expectLater(
        createCard(name: 'Bad Card', creditLimit: -1),
        throwsA(isA<WalletValidationException>()),
      );
      await expectLater(
        createCard(name: 'Zero Limit Card', creditLimit: 0),
        throwsA(isA<WalletValidationException>()),
      );

      final savings = await createWallet(
        name: 'Savings',
        type: WalletType.savings,
        creditLimit: 50000,
      );
      expect(savings.creditLimit, 0);

      final card = await createCard(creditLimit: 80000);
      final updated = await wallets.update(card.copyWith(creditLimit: 120000));
      expect(updated.creditLimit, 120000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 120000);

      // Unused wallets can become credit cards with a persisted limit.
      final unused = await createWallet(name: 'Unused');
      final converted = await wallets.update(
        unused.copyWith(
          type: WalletType.creditCard,
          openingBalance: 0,
          creditLimit: 60000,
        ),
      );
      expect(converted.creditLimit, 60000);
      expect((await wallets.getBalance(unused.id))?.availableCredit, 60000);
    },
  );

  test(
    'purchase increases outstanding and available credit once without touching bank',
    () async {
      final bank = await createWallet(openingBalance: 200000);
      final card = await createCard(creditLimit: 100000);
      final category = await createExpenseCategory();

      final purchase = await addPurchase(
        card: card,
        category: category,
        amount: 25000,
      );

      final cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 25000);
      expect(cardBalance?.availableCredit, 75000);
      expect((await wallets.getBalance(bank.id))?.balance, 200000);

      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 25000);

      final summary = await wallets.getSummary();
      expect(summary.liabilityOutstandingFor('INR'), 25000);
      expect(summary.availableCreditFor('INR'), 75000);

      await expectLater(
        transactions.create(
          TransactionRecord(
            type: TransactionType.expense,
            title: 'Zero',
            amount: 0,
            currencyCode: 'INR',
            categoryId: category.id,
            walletId: card.id,
            transactionDate: now,
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 25000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 75000);
      expect(purchase.walletId, card.id);
    },
  );

  test(
    'partial and full payments are transfers that do not affect expense totals',
    () async {
      final bank = await createWallet(openingBalance: 200000);
      final card = await createCard(creditLimit: 100000);
      final category = await createExpenseCategory();
      await addPurchase(card: card, category: category, amount: 25000);

      final partial = await addPayment(from: bank, card: card, amount: 10000);

      expect((await wallets.getBalance(bank.id))?.balance, 190000);
      var cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 15000);
      expect(cardBalance?.availableCredit, 85000);

      var totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 25000);

      final cardActivities = await wallets.getWalletActivities(card.id);
      expect(
        cardActivities.any(
          (activity) =>
              activity.type == WalletActivityType.transferIn &&
              activity.id == partial.id &&
              activity.title == 'Credit card payment from Bank',
        ),
        isTrue,
      );
      expect(
        cardActivities.any(
          (activity) =>
              activity.type == WalletActivityType.expense &&
              activity.amount == 25000,
        ),
        isTrue,
      );

      final bankActivities = await wallets.getWalletActivities(bank.id);
      expect(
        bankActivities.any(
          (activity) =>
              activity.type == WalletActivityType.transferOut &&
              activity.title == 'Transfer to Card',
        ),
        isTrue,
      );

      await addPayment(from: bank, card: card, amount: 15000);
      expect((await wallets.getBalance(bank.id))?.balance, 175000);
      cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 0);
      expect(cardBalance?.availableCredit, 100000);

      totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 25000);
    },
  );

  test(
    'allows overpayment while rejecting insufficient source, invalid amount, currency mismatch and duplicate atomically',
    () async {
      final bank = await createWallet(openingBalance: 100000);
      final poorBank = await createWallet(
        name: 'Small Bank',
        openingBalance: 5000,
      );
      final usdBank = await createWallet(
        name: 'USD Bank',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      final card = await createCard(creditLimit: 100000);
      final category = await createExpenseCategory();
      await addPurchase(card: card, category: category, amount: 25000);

      await expectLater(
        addPayment(from: poorBank, card: card, amount: 10000),
        throwsA(isA<InsufficientBalanceException>()),
      );
      await expectLater(
        addPayment(from: bank, card: card, amount: 0),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        addPayment(from: bank, card: card, amount: -100),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        addPayment(from: usdBank, card: card, amount: 1000),
        throwsA(isA<InvalidTransferException>()),
      );

      expect(await transfers.getAll(includeDeleted: true), isEmpty);
      expect((await wallets.getBalance(bank.id))?.balance, 100000);
      expect((await wallets.getBalance(poorBank.id))?.balance, 5000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 25000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 75000);

      final duplicate = await addPayment(
        from: bank,
        card: card,
        amount: 1000,
        id: '11111111-1111-4111-8111-111111111111',
      );
      await expectLater(
        addPayment(from: bank, card: card, amount: 1000, id: duplicate.id),
        throwsA(isA<DuplicateTransferException>()),
      );
      expect((await transfers.getAll()).length, 1);
      expect((await wallets.getBalance(bank.id))?.balance, 99000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 24000);

      await addPayment(from: bank, card: card, amount: 30000);
      final cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 0);
      expect(cardBalance?.creditBalance, 6000);
      expect(cardBalance?.availableCredit, 100000);
      expect((await wallets.getBalance(bank.id))?.balance, 69000);
      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 25000);
      expect(await transfers.getAll(), hasLength(2));
    },
  );

  test(
    'editing and deleting purchases and payments recalculates balances and totals',
    () async {
      final bank = await createWallet(openingBalance: 100000);
      final card = await createCard(creditLimit: 100000);
      final category = await createExpenseCategory();
      final purchase = await addPurchase(
        card: card,
        category: category,
        amount: 30000,
      );
      final payment = await addPayment(from: bank, card: card, amount: 10000);

      expect((await wallets.getBalance(card.id))?.liabilityBalance, 20000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 80000);
      expect((await wallets.getBalance(bank.id))?.balance, 90000);

      await transactions.update(
        TransactionRecord.fromMap({...purchase.toMap(), 'amount': 40000}),
      );
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 30000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 70000);
      expect(
        (await transactions.getTotals(currencyCode: 'INR')).expense,
        40000,
      );

      await transfers.update(
        TransferRecord.fromMap({...payment.toMap(), 'amount': 15000}),
      );
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 25000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 75000);
      expect((await wallets.getBalance(bank.id))?.balance, 85000);

      // Raising the payment above the outstanding balance creates an
      // overpayment that is stored separately and does not extend available
      // credit beyond the limit.
      await transfers.update(
        TransferRecord.fromMap({...payment.toMap(), 'amount': 50000}),
      );
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 0);
      expect((await wallets.getBalance(card.id))?.creditBalance, 10000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 100000);
      expect((await wallets.getBalance(bank.id))?.balance, 50000);

      await transfers.softDelete(payment.id);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 40000);
      expect((await wallets.getBalance(card.id))?.creditBalance, 0);
      expect((await wallets.getBalance(card.id))?.availableCredit, 60000);
      expect((await wallets.getBalance(bank.id))?.balance, 100000);

      await transfers.restore(payment.id);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 0);
      expect((await wallets.getBalance(card.id))?.creditBalance, 10000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 100000);
      expect((await wallets.getBalance(bank.id))?.balance, 50000);

      await transactions.softDelete(purchase.id);
      // Removing the purchase while the larger payment remains leaves a
      // larger credit balance, still without extending available credit.
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 0);
      expect((await wallets.getBalance(card.id))?.creditBalance, 50000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 100000);
      expect((await transactions.getTotals(currencyCode: 'INR')).expense, 0);

      await transactions.restore(purchase.id);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 0);
      expect((await wallets.getBalance(card.id))?.creditBalance, 10000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 100000);
      expect(
        (await transactions.getTotals(currencyCode: 'INR')).expense,
        40000,
      );
    },
  );

  test(
    'restoring a payment that exceeds outstanding records an overpayment',
    () async {
      final bank = await createWallet(openingBalance: 100000);
      final card = await createCard(creditLimit: 100000);
      final category = await createExpenseCategory();
      final purchase = await addPurchase(
        card: card,
        category: category,
        amount: 10000,
      );
      final payment = await addPayment(from: bank, card: card, amount: 8000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 2000);

      await transfers.softDelete(payment.id);
      await transactions.update(
        TransactionRecord.fromMap({...purchase.toMap(), 'amount': 5000}),
      );
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 5000);

      await transfers.restore(payment.id);
      expect(await transfers.getAll(), hasLength(1));
      var cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 0);
      expect(cardBalance?.creditBalance, 3000);
      expect(cardBalance?.availableCredit, 100000);
      expect((await wallets.getBalance(bank.id))?.balance, 92000);

      // Restoring an already active payment is idempotent.
      await transfers.restore(payment.id);
      cardBalance = await wallets.getBalance(card.id);
      expect(cardBalance?.liabilityBalance, 0);
      expect(cardBalance?.creditBalance, 3000);
      expect((await wallets.getBalance(bank.id))?.balance, 92000);
    },
  );

  test('multiple cards and currencies remain isolated', () async {
    final inrBank = await createWallet(
      openingBalance: 100000,
      currencyCode: 'INR',
    );
    final usdBank = await createWallet(
      name: 'USD Bank',
      openingBalance: 100000,
      currencyCode: 'USD',
    );
    final inrCard = await createCard(name: 'INR Card', creditLimit: 100000);
    final usdCard = await createCard(
      name: 'USD Card',
      creditLimit: 50000,
      currencyCode: 'USD',
    );
    final inrCategory = await createExpenseCategory('INR Shopping');
    final usdCategory = await createExpenseCategory('USD Shopping');

    await addPurchase(card: inrCard, category: inrCategory, amount: 30000);
    await addPurchase(card: usdCard, category: usdCategory, amount: 10000);

    await addPayment(from: inrBank, card: inrCard, amount: 20000);
    await addPayment(from: usdBank, card: usdCard, amount: 5000);

    final inrBalance = await wallets.getBalance(inrCard.id);
    final usdBalance = await wallets.getBalance(usdCard.id);
    expect(inrBalance?.liabilityBalance, 10000);
    expect(inrBalance?.availableCredit, 90000);
    expect(usdBalance?.liabilityBalance, 5000);
    expect(usdBalance?.availableCredit, 45000);
    expect((await wallets.getBalance(inrBank.id))?.balance, 80000);
    expect((await wallets.getBalance(usdBank.id))?.balance, 95000);

    final summary = await wallets.getSummary();
    expect(summary.liabilityOutstandingFor('INR'), 10000);
    expect(summary.liabilityOutstandingFor('USD'), 5000);
    expect(summary.availableCreditFor('INR'), 90000);
    expect(summary.availableCreditFor('USD'), 45000);

    await expectLater(
      addPayment(from: inrBank, card: usdCard, amount: 1000),
      throwsA(isA<InvalidTransferException>()),
    );
    expect(await transfers.getAll(), hasLength(2));
  });
}
