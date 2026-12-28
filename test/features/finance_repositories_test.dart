import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/features/budgets/data/models/budget_model.dart';
import 'package:avenlo/features/budgets/data/repositories/budget_repository.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/recurring/data/models/recurring_model.dart';
import 'package:avenlo/features/recurring/data/repositories/recurring_repository.dart';
import 'package:avenlo/features/savings/data/models/savings_model.dart';
import 'package:avenlo/features/savings/data/repositories/savings_repository.dart';
import 'package:avenlo/features/settings/data/repositories/settings_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late WalletRepository wallets;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late BudgetRepository budgets;
  late SavingsRepository savings;
  late RecurringRepository recurring;
  late SettingsRepository settings;

  const now = 1700000000000;

  setUp(() async {
    database = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    wallets = WalletRepository(database);
    categories = CategoryRepository(database);
    transactions = TransactionRepository(database);
    transfers = TransferRepository(database);
    budgets = BudgetRepository(database);
    savings = SavingsRepository(database);
    recurring = RecurringRepository(database);
    settings = SettingsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'wallet repository creates, updates, soft-deletes and calculates balance',
    () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Cash',
          type: WalletType.cash,
          openingBalance: 100000,
          currencyCode: 'INR',
        ),
      );
      final updated = await wallets.update(
        Wallet.fromMap({...wallet.toMap(), 'name': 'Cash Box'}),
      );
      expect(updated.name, 'Cash Box');

      final balance = await wallets.getBalance(wallet.id);
      expect(balance?.assetBalance, 100000);

      await wallets.softDelete(wallet.id);
      expect(await wallets.getAll(), isEmpty);
      expect((await wallets.getById(wallet.id))?.isDeleted, isTrue);
      expect(await wallets.getBalance(wallet.id), isNull);

      await wallets.restore(wallet.id);
      expect((await wallets.getAll()).single.id, wallet.id);
    },
  );

  test(
    'transaction totals exclude deleted records and keep currencies apart',
    () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 0,
          currencyCode: 'INR',
        ),
      );
      final incomeCategory = await categories.create(
        Category(name: 'Salary', type: CategoryType.income),
      );
      final expenseCategory = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );

      final income = await transactions.create(
        TransactionRecord(
          type: TransactionType.income,
          title: 'Salary',
          amount: 50000,
          currencyCode: 'INR',
          categoryId: incomeCategory.id,
          walletId: wallet.id,
          paymentMethod: PaymentMethod.bankTransfer,
          transactionDate: now,
        ),
      );
      await transactions.create(
        TransactionRecord(
          type: TransactionType.expense,
          title: 'Lunch',
          amount: 5000,
          currencyCode: 'INR',
          categoryId: expenseCategory.id,
          walletId: wallet.id,
          paymentMethod: PaymentMethod.upi,
          transactionDate: now,
        ),
      );
      await transactions.softDelete(income.id);

      final totals = await transactions.getTotals(currencyCode: 'INR');
      expect(totals.income, 0);
      expect(totals.expense, 5000);
      expect(totals.netSavings, -5000);

      final usdTotals = await transactions.getTotals(currencyCode: 'USD');
      expect(usdTotals.income, 0);
      expect(usdTotals.expense, 0);
    },
  );

  test(
    'transfer repository is atomic and enforces optional overdraft check',
    () async {
      final cash = await wallets.create(
        Wallet(
          name: 'Cash',
          type: WalletType.cash,
          openingBalance: 10000,
          currencyCode: 'INR',
        ),
      );
      final bank = await wallets.create(
        Wallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 0,
          currencyCode: 'INR',
        ),
      );

      await expectLater(
        transfers.create(
          TransferRecord(
            fromWalletId: cash.id,
            toWalletId: bank.id,
            amount: 20000,
            currencyCode: 'INR',
            transferDate: now,
          ),
        ),
        throwsA(isA<InsufficientBalanceException>()),
      );
      expect(await transfers.getAll(), isEmpty);

      await transfers.create(
        TransferRecord(
          fromWalletId: cash.id,
          toWalletId: bank.id,
          amount: 20000,
          currencyCode: 'INR',
          transferDate: now,
        ),
        allowOverdraft: true,
      );
      expect((await transfers.getAll()).length, 1);
    },
  );

  test(
    'budget spending view excludes deleted transactions and wrong currency',
    () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Cash',
          type: WalletType.cash,
          openingBalance: 100000,
          currencyCode: 'INR',
        ),
      );
      final food = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      final budget = await budgets.create(
        Budget(
          name: 'Monthly Food',
          amount: 30000,
          currencyCode: 'INR',
          periodType: BudgetPeriodType.monthly,
          startDate: now - 1000,
          endDate: now + 1000,
        ),
      );
      await budgets.addCategory(
        BudgetCategory(budgetId: budget.id, categoryId: food.id),
      );

      await transactions.create(
        TransactionRecord(
          type: TransactionType.expense,
          title: 'Dinner',
          amount: 12000,
          currencyCode: 'INR',
          categoryId: food.id,
          walletId: wallet.id,
          paymentMethod: PaymentMethod.cash,
          transactionDate: now,
        ),
      );
      final deleted = await transactions.create(
        TransactionRecord(
          type: TransactionType.expense,
          title: 'Deleted',
          amount: 5000,
          currencyCode: 'INR',
          categoryId: food.id,
          walletId: wallet.id,
          paymentMethod: PaymentMethod.cash,
          transactionDate: now,
        ),
      );
      await transactions.softDelete(deleted.id);

      final spending = (await budgets.getSpending(budgetId: budget.id)).single;
      expect(spending.spentAmount, 12000);
      expect(spending.remainingAmount, 18000);
    },
  );

  test(
    'savings repository tracks progress and blocks over-withdrawal',
    () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 0,
          currencyCode: 'INR',
        ),
      );
      final goal = await savings.createGoal(
        SavingsGoal(
          name: 'Emergency',
          targetAmount: 100000,
          currencyCode: 'INR',
          status: SavingsGoalStatus.active,
        ),
      );
      await savings.addContribution(
        SavingsContribution(
          goalId: goal.id,
          walletId: wallet.id,
          type: SavingsContributionType.contribution,
          amount: 20000,
          contributionDate: now,
        ),
      );

      await expectLater(
        savings.addContribution(
          SavingsContribution(
            goalId: goal.id,
            walletId: wallet.id,
            type: SavingsContributionType.withdrawal,
            amount: 25000,
            contributionDate: now,
          ),
        ),
        throwsA(anything),
      );

      await savings.addContribution(
        SavingsContribution(
          goalId: goal.id,
          walletId: wallet.id,
          type: SavingsContributionType.withdrawal,
          amount: 5000,
          contributionDate: now,
        ),
      );

      final progress = await savings.getGoalProgress(goal.id);
      expect(progress?.currentSavings, 15000);
      expect(progress?.remainingToTarget, 85000);
    },
  );

  test(
    'recurring generation is calendar-aware and prevents duplicates',
    () async {
      final wallet = await wallets.create(
        Wallet(
          name: 'Bank',
          type: WalletType.bank,
          openingBalance: 0,
          currencyCode: 'INR',
        ),
      );
      final rent = await categories.create(
        Category(name: 'Rent', type: CategoryType.expense),
      );
      final start = DateTime.utc(2024, 1, 31, 9).millisecondsSinceEpoch;
      final rule = await recurring.create(
        RecurringTransaction(
          type: TransactionRecurringType.expense,
          title: 'Rent',
          amount: 100000,
          categoryId: rent.id,
          walletId: wallet.id,
          frequency: RecurringFrequency.monthly,
          interval: 1,
          startDate: start,
          nextOccurrence: start,
        ),
      );

      final first = await recurring.generateNextTransaction(rule.id);
      expect(
        first?.transactionDate,
        DateTime.utc(2024, 1, 31, 9).millisecondsSinceEpoch,
      );
      final second = await recurring.generateNextTransaction(rule.id);
      expect(
        second?.transactionDate,
        DateTime.utc(2024, 2, 29, 9).millisecondsSinceEpoch,
      );
      final third = await recurring.generateNextTransaction(rule.id);
      expect(
        third?.transactionDate,
        DateTime.utc(2024, 3, 31, 9).millisecondsSinceEpoch,
      );

      final current = await recurring.getById(rule.id);
      expect(
        current?.nextOccurrence,
        DateTime.utc(2024, 4, 30, 9).millisecondsSinceEpoch,
      );

      // Force a duplicate occurrence: the unique partial index must reject it.
      await database.read(
        (db) => db.update(
          'recurring_transactions',
          {'next_occurrence': start},
          where: 'id = ?',
          whereArgs: [rule.id],
        ),
      );
      await expectLater(
        recurring.generateNextTransaction(rule.id),
        throwsA(anything),
      );
    },
  );

  test(
    'settings repository validates known keys through database triggers',
    () async {
      await settings.set('theme_mode', 'dark');
      expect((await settings.get('theme_mode'))?.value, 'dark');

      await expectLater(
        settings.set('currency_code', 'ZZZ'),
        throwsA(anything),
      );
      await expectLater(settings.set('auth_token', 'abc'), throwsA(anything));

      await settings.setMany({
        'currency_code': 'INR',
        'first_day_of_week': '1',
        'onboarding_completed': 'true',
      });
      expect((await settings.getAll()).length, 4);
    },
  );

  test('WalletCubit emits loaded state with balances', () async {
    await wallets.create(
      Wallet(
        name: 'Cash',
        type: WalletType.cash,
        openingBalance: 25000,
        currencyCode: 'INR',
      ),
    );
    final cubit = WalletCubit(wallets);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state, isA<WalletLoaded>());
    final state = cubit.state as WalletLoaded;
    expect(state.wallets.single.name, 'Cash');
    expect(state.balances.values.single.assetBalance, 25000);
  });
}
