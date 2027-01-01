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
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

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

  tearDown(() => database.close());

  Future<Wallet> createWallet({
    required String name,
    WalletType type = WalletType.bank,
    int openingBalance = 0,
    int creditLimit = 0,
    String currencyCode = 'INR',
  }) {
    return wallets.create(
      Wallet(
        name: name,
        type: type,
        openingBalance: openingBalance,
        creditLimit: creditLimit,
        currencyCode: currencyCode,
      ),
    );
  }

  Future<Category> createCategory(String name, CategoryType type) =>
      categories.create(Category(name: '$name Test', type: type));

  Future<TransactionRecord> addTransaction({
    required Wallet wallet,
    required Category category,
    required TransactionType type,
    required int amount,
    required int date,
    String title = 'Transaction',
    int? createdAt,
    String? id,
    bool allowOverdraft = false,
  }) {
    return transactions.create(
      TransactionRecord(
        id: id,
        type: type,
        title: title,
        amount: amount,
        currencyCode: wallet.currencyCode,
        categoryId: category.id,
        walletId: wallet.id,
        transactionDate: date,
        createdAt: createdAt,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  Future<TransferRecord> addTransfer({
    required Wallet from,
    required Wallet to,
    required int amount,
    required int date,
    int? createdAt,
    String? id,
    bool allowOverdraft = false,
  }) {
    return transfers.create(
      TransferRecord(
        id: id,
        fromWalletId: from.id,
        toWalletId: to.id,
        amount: amount,
        currencyCode: from.currencyCode,
        transferDate: date,
        createdAt: createdAt,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  test(
    'opening balance edit rejects negative result with minimum and rolls back',
    () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final bank = await createWallet(name: 'Bank');
      final food = await createCategory('Food', CategoryType.expense);
      final salary = await createCategory('Salary', CategoryType.income);

      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 10000,
        date: 1000,
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 70000,
        date: 1000,
      );
      await addTransfer(from: cash, to: bank, amount: 5000, date: 1000);
      // Net flow on cash: +10000 - 70000 - 5000 = -65000.
      expect((await wallets.getBalance(cash.id))?.balance, 35000);

      await expectLater(
        wallets.update(cash.copyWith(openingBalance: 50000)),
        throwsA(
          isA<WalletOpeningBalanceException>()
              .having((e) => e.minimumOpeningBalance, 'minimum', 65000)
              .having((e) => e.resultingBalance, 'resulting', -15000),
        ),
      );
      expect((await wallets.getById(cash.id))?.openingBalance, 100000);
      expect((await wallets.getBalance(cash.id))?.balance, 35000);

      final corrected = await wallets.update(
        cash.copyWith(openingBalance: 65000),
      );
      expect(corrected.openingBalance, 65000);
      expect((await wallets.getBalance(cash.id))?.balance, 0);
      expect((await wallets.getBalance(cash.id))?.assetBalance, 0);
    },
  );

  test('non-opening edits stay allowed on an overdrawn wallet', () async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000);
    final food = await createCategory('Food', CategoryType.expense);
    await addTransaction(
      wallet: cash,
      category: food,
      type: TransactionType.expense,
      amount: 1500,
      date: 1000,
      allowOverdraft: true,
    );
    expect((await wallets.getBalance(cash.id))?.balance, -500);

    final renamed = await wallets.update(cash.copyWith(name: 'Cash Box'));
    expect(renamed.name, 'Cash Box');
    expect((await wallets.getBalance(cash.id))?.balance, -500);

    final corrected = await wallets.update(
      renamed.copyWith(openingBalance: 1500),
    );
    expect(corrected.openingBalance, 1500);
    expect((await wallets.getBalance(cash.id))?.balance, 0);
  });

  test(
    'date-wise balances and deterministic ledger use dates, created time, kind and id',
    () async {
      const day1 = 1000;
      const cutoff1 = 1500;
      const day2 = 2000;
      const sameCreatedAt = 5000;

      final cash = await createWallet(name: 'Cash', openingBalance: 1000);
      final bank = await createWallet(name: 'Bank');
      final food = await createCategory('Food', CategoryType.expense);
      final salary = await createCategory('Salary', CategoryType.income);

      final expenseId = '30000000-0000-4000-8000-000000000001';
      final incomeId = '10000000-0000-4000-8000-000000000001';
      final transferId = '00000000-0000-4000-8000-000000000001';

      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 100,
        date: day1,
        createdAt: 3000,
        id: expenseId,
      );
      // Same date/createdAt as the transfer; transaction kind must sort first
      // even though the transfer id is lexicographically smaller.
      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 200,
        date: day2,
        createdAt: sameCreatedAt,
        id: incomeId,
      );
      await addTransfer(
        from: cash,
        to: bank,
        amount: 300,
        date: day2,
        createdAt: sameCreatedAt,
        id: transferId,
      );

      final currentLedger = await wallets.getLedger(cash.id);
      expect(currentLedger.map((entry) => entry.id), [
        expenseId,
        incomeId,
        transferId,
      ]);
      expect(currentLedger.map((entry) => entry.balanceAfter), [
        900,
        1100,
        800,
      ]);

      final day1Ledger = await wallets.getLedger(cash.id, toDate: cutoff1);
      expect(day1Ledger.map((entry) => entry.id), [expenseId]);
      expect(day1Ledger.single.balanceAfter, 900);

      final day2Ledger = await wallets.getLedger(
        cash.id,
        fromDate: day2,
        toDate: day2,
      );
      expect(day2Ledger.map((entry) => entry.id), [incomeId, transferId]);
      expect(day2Ledger.map((entry) => entry.balanceAfter), [1100, 800]);

      // asOf takes precedence over toDate.
      final asOfLedger = await wallets.getLedger(
        cash.id,
        asOf: cutoff1,
        toDate: day2,
      );
      expect(asOfLedger.map((entry) => entry.id), [expenseId]);

      expect((await wallets.getBalance(cash.id, asOf: cutoff1))?.balance, 900);
      expect(
        (await wallets.getBalance(cash.id, toDate: cutoff1))?.balance,
        900,
      );
      expect(
        (await wallets.getBalance(
          cash.id,
          fromDate: day2,
          toDate: day2,
        ))?.balance,
        800,
      );
      expect((await wallets.getBalance(cash.id))?.balance, 800);
      expect((await wallets.getBalance(bank.id, asOf: cutoff1))?.balance, 0);
      expect((await wallets.getBalance(bank.id))?.balance, 300);

      final summaryAtDay1 = await wallets.getSummary(toDate: cutoff1);
      expect(summaryAtDay1.assetTotalFor('INR'), 900);
      final summaryAtDay2 = await wallets.getSummary(asOf: day2);
      expect(summaryAtDay2.assetTotalFor('INR'), 1100);

      final period = await wallets.getFinancialSummary(
        cash.id,
        fromDate: day2,
        toDate: day2,
      );
      expect(period.totalIncome, 200);
      expect(period.totalExpenses, 0);
      expect(period.totalIncomingTransfers, 0);
      expect(period.totalOutgoingTransfers, 300);
      expect(period.currentBalance, 800);

      // Equal date/createdAt transactions break ties by id ascending.
      final idA = '00000000-0000-4000-8000-00000000000a';
      final idB = '00000000-0000-4000-8000-00000000000b';
      final tieCash = await createWallet(
        name: 'Tie Cash',
        openingBalance: 1000,
      );
      await addTransaction(
        wallet: tieCash,
        category: food,
        type: TransactionType.expense,
        amount: 10,
        date: 4000,
        createdAt: 9000,
        id: idB,
      );
      await addTransaction(
        wallet: tieCash,
        category: food,
        type: TransactionType.expense,
        amount: 20,
        date: 4000,
        createdAt: 9000,
        id: idA,
      );
      final tieLedger = await wallets.getLedger(tieCash.id);
      expect(tieLedger.map((entry) => entry.id), [idA, idB]);
      expect(tieLedger.map((entry) => entry.balanceAfter), [980, 970]);
    },
  );

  test(
    'transaction edit, move, delete and restore stay atomic and consistent',
    () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000);
      final bank = await createWallet(name: 'Bank', openingBalance: 500);
      final food = await createCategory('Food', CategoryType.expense);

      final expense = await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 400,
        date: 1000,
        title: 'Lunch',
      );
      expect((await wallets.getBalance(cash.id))?.balance, 600);

      await expectLater(
        transactions.update(
          TransactionRecord.fromMap({...expense.toMap(), 'amount': 1200}),
        ),
        throwsA(
          isA<InsufficientWalletBalanceException>()
              .having((e) => e.available, 'available', 1000)
              .having((e) => e.required, 'required', 1200),
        ),
      );
      expect((await transactions.getById(expense.id))!.amount, 400);
      expect((await wallets.getBalance(cash.id))?.balance, 600);

      final smaller = await transactions.update(
        TransactionRecord.fromMap({...expense.toMap(), 'amount': 300}),
      );
      expect(smaller.amount, 300);
      expect((await wallets.getBalance(cash.id))?.balance, 700);

      await expectLater(
        transactions.update(
          TransactionRecord.fromMap({
            ...smaller.toMap(),
            'wallet_id': bank.id,
            'amount': 600,
          }),
        ),
        throwsA(isA<InsufficientWalletBalanceException>()),
      );
      expect((await transactions.getById(expense.id))!.walletId, cash.id);
      expect((await wallets.getBalance(cash.id))?.balance, 700);
      expect((await wallets.getBalance(bank.id))?.balance, 500);

      await transactions.update(
        TransactionRecord.fromMap({
          ...smaller.toMap(),
          'wallet_id': bank.id,
          'amount': 400,
        }),
      );
      expect((await wallets.getBalance(cash.id))?.balance, 1000);
      expect((await wallets.getBalance(bank.id))?.balance, 100);

      await transactions.softDelete(expense.id);
      await transactions.softDelete(expense.id);
      expect((await wallets.getBalance(cash.id))?.balance, 1000);
      expect((await wallets.getBalance(bank.id))?.balance, 500);

      await transactions.restore(expense.id);
      await transactions.restore(expense.id);
      expect((await wallets.getBalance(cash.id))?.balance, 1000);
      expect((await wallets.getBalance(bank.id))?.balance, 100);

      await expectLater(
        transactions.softDelete('missing-id'),
        throwsA(isA<TransactionNotFoundException>()),
      );
      await expectLater(
        transactions.restore('missing-id'),
        throwsA(isA<TransactionNotFoundException>()),
      );
      await expectLater(
        transactions.update(
          TransactionRecord.fromMap({
            ...expense.toMap(),
            'id': '00000000-0000-4000-8000-000000000099',
          }),
        ),
        throwsA(isA<TransactionNotFoundException>()),
      );
    },
  );

  test(
    'restoring an expense that no longer fits is rejected atomically',
    () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000);
      final food = await createCategory('Food', CategoryType.expense);

      final original = await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 800,
        date: 1000,
        title: 'Rent',
      );
      await transactions.softDelete(original.id);
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 700,
        date: 1000,
        title: 'Food',
      );
      expect((await wallets.getBalance(cash.id))?.balance, 300);

      await expectLater(
        transactions.restore(original.id),
        throwsA(isA<InsufficientWalletBalanceException>()),
      );
      expect((await transactions.getById(original.id))!.isDeleted, isTrue);
      expect((await wallets.getBalance(cash.id))?.balance, 300);
    },
  );

  test(
    'transfer edit, delete and restore update both wallets atomically',
    () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000);
      final bank = await createWallet(name: 'Bank');

      final transfer = await addTransfer(
        from: cash,
        to: bank,
        amount: 300,
        date: 1000,
      );
      expect((await wallets.getBalance(cash.id))?.balance, 700);
      expect((await wallets.getBalance(bank.id))?.balance, 300);

      await transfers.update(
        TransferRecord.fromMap({...transfer.toMap(), 'amount': 200}),
      );
      expect((await wallets.getBalance(cash.id))?.balance, 800);
      expect((await wallets.getBalance(bank.id))?.balance, 200);

      await expectLater(
        transfers.update(
          TransferRecord.fromMap({...transfer.toMap(), 'amount': 1200}),
        ),
        throwsA(
          isA<InsufficientBalanceException>()
              .having((e) => e.available, 'available', 1000)
              .having((e) => e.required, 'required', 1200),
        ),
      );
      expect((await transfers.getById(transfer.id))!.amount, 200);
      expect((await wallets.getBalance(cash.id))?.balance, 800);
      expect((await wallets.getBalance(bank.id))?.balance, 200);

      await transfers.softDelete(transfer.id);
      await transfers.softDelete(transfer.id);
      expect((await wallets.getBalance(cash.id))?.balance, 1000);
      expect((await wallets.getBalance(bank.id))?.balance, 0);

      await transfers.restore(transfer.id);
      await transfers.restore(transfer.id);
      expect((await wallets.getBalance(cash.id))?.balance, 800);
      expect((await wallets.getBalance(bank.id))?.balance, 200);

      await expectLater(
        transfers.softDelete('missing-id'),
        throwsA(isA<InvalidTransferException>()),
      );
      await expectLater(
        transfers.restore('missing-id'),
        throwsA(isA<InvalidTransferException>()),
      );
    },
  );

  test(
    'stale wallets and categories are rejected without side effects',
    () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000);
      final bank = await createWallet(name: 'Bank');
      final food = await createCategory('Food', CategoryType.expense);
      final salary = await createCategory('Salary', CategoryType.income);

      final expense = await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 100,
        date: 1000,
      );

      await expectLater(
        addTransaction(
          wallet: cash,
          category: salary,
          type: TransactionType.expense,
          amount: 10,
          date: 1000,
        ),
        throwsA(isA<InvalidTransactionException>()),
      );
      await expectLater(
        addTransaction(
          wallet: Wallet(
            id: '00000000-0000-4000-8000-000000000055',
            name: 'Missing',
            type: WalletType.bank,
            currencyCode: 'INR',
          ),
          category: food,
          type: TransactionType.expense,
          amount: 10,
          date: 1000,
        ),
        throwsA(isA<InvalidTransactionException>()),
      );
      await expectLater(
        addTransfer(
          from: cash,
          to: Wallet(
            id: '00000000-0000-4000-8000-000000000055',
            name: 'Missing',
            type: WalletType.bank,
            currencyCode: 'INR',
          ),
          amount: 10,
          date: 1000,
        ),
        throwsA(isA<InvalidTransferException>()),
      );

      await wallets.setActive(cash.id, isActive: false);
      // Existing-record edits are allowed while inactive, but new transactions
      // and restore operations require an active wallet.
      await transactions.softDelete(expense.id);
      await expectLater(
        transactions.restore(expense.id),
        throwsA(isA<InvalidTransactionException>()),
      );
      await expectLater(
        addTransaction(
          wallet: cash,
          category: food,
          type: TransactionType.expense,
          amount: 10,
          date: 1000,
        ),
        throwsA(isA<InvalidTransactionException>()),
      );
      expect(await transfers.getAll(includeDeleted: true), isEmpty);
      expect((await wallets.getBalance(cash.id))?.balance, 1000);
      expect((await wallets.getBalance(bank.id))?.balance, 0);
    },
  );

  test('overflowing balances are rejected and rolled back', () async {
    const maxInt = 9223372036854775807;
    final big = await createWallet(name: 'Big', openingBalance: maxInt);
    final small = await createWallet(name: 'Small', openingBalance: 100);
    final salary = await createCategory('Salary', CategoryType.income);
    final food = await createCategory('Food', CategoryType.expense);

    await expectLater(
      addTransaction(
        wallet: big,
        category: salary,
        type: TransactionType.income,
        amount: 1,
        date: 1000,
      ),
      throwsA(isA<FinancialOverflowException>()),
    );
    expect(await transactions.getAll(includeDeleted: true), isEmpty);
    expect((await wallets.getBalance(big.id))?.balance, maxInt);

    await expectLater(
      addTransfer(from: small, to: big, amount: 1, date: 1000),
      throwsA(isA<FinancialOverflowException>()),
    );
    expect(await transfers.getAll(includeDeleted: true), isEmpty);
    expect((await wallets.getBalance(big.id))?.balance, maxInt);
    expect((await wallets.getBalance(small.id))?.balance, 100);

    // Summary aggregation rejects a wrapped aggregate as well.
    final bigTwo = await createWallet(name: 'Big Two', openingBalance: maxInt);
    await expectLater(
      wallets.getSummary(),
      throwsA(isA<FinancialOverflowException>()),
    );
    expect((await wallets.getBalance(big.id))?.balance, maxInt);
    expect((await wallets.getBalance(bigTwo.id))?.balance, maxInt);

    // Card credit terms clamp outstanding and never let overpayment overflow
    // available credit, even at the maximum limit.
    final limitedCard = await createWallet(
      name: 'Limited Card',
      type: WalletType.creditCard,
      creditLimit: maxInt,
      openingBalance: -1,
    );
    expect((await wallets.getBalance(limitedCard.id))?.liabilityBalance, 0);
    expect((await wallets.getBalance(limitedCard.id))?.creditBalance, 1);
    expect(
      (await wallets.getBalance(limitedCard.id))?.availableCredit,
      maxInt,
    );
    await wallets.update(limitedCard.copyWith(openingBalance: -2));
    expect((await wallets.getBalance(limitedCard.id))?.creditBalance, 2);
    expect(
      (await wallets.getBalance(limitedCard.id))?.availableCredit,
      maxInt,
    );

    // Credit card expenses above the limit are recorded as actual activity
    // and surfaced as over-limit rather than rejected.
    final card = await createWallet(
      name: 'Card',
      type: WalletType.creditCard,
      creditLimit: 5000,
    );
    await addTransaction(
      wallet: card,
      category: food,
      type: TransactionType.expense,
      amount: 6000,
      date: 1000,
    );
    final overLimit = await wallets.getBalance(card.id);
    expect(overLimit?.liabilityBalance, 6000);
    expect(overLimit?.availableCredit, -1000);
    expect(overLimit?.isCreditOverLimit, isTrue);
    expect(WalletLedgerEngine.safeInt(BigInt.from(1)), 1);
  });
}
