import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/models/wallet_query.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_details_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_details_state.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FailingWalletRepository extends WalletRepository {
  _FailingWalletRepository(super.database);

  @override
  Future<List<Wallet>> getAll({
    bool includeInactive = false,
    bool includeDeleted = false,
    String? query,
    WalletType? type,
    bool? isActive,
    bool? includeInTotal,
    WalletSortOrder sort = WalletSortOrder.nameAsc,
  }) async {
    throw Exception('Repository offline');
  }

  @override
  Future<Wallet?> getById(String id) async {
    throw Exception('Details offline');
  }
}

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
      ),
    );
  }

  Future<TransactionRecord> addTransaction({
    required Wallet wallet,
    required Category category,
    required TransactionType type,
    required int amount,
    String title = 'Transaction',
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
        transactionDate: now,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  group('WalletCubit', () {
    test('emits loading then loaded with summary and balances', () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 10000);
      await createWallet(name: 'Bank', openingBalance: 5000);
      await createWallet(
        name: 'Archived',
        openingBalance: 1000,
        isActive: false,
      );

      final cubit = WalletCubit(wallets);
      addTearDown(cubit.close);
      final states = <WalletState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      await cubit.load();
      expect(states.first, isA<WalletLoading>());
      expect(cubit.state, isA<WalletLoaded>());

      final loaded = cubit.state as WalletLoaded;
      expect(loaded.wallets.length, 2);
      expect(loaded.wallets.any((w) => w.id == cash.id), isTrue);
      expect(loaded.balanceFor(cash.id)?.balance, 10000);
      expect(loaded.summary.activeCount, 2);
      expect(loaded.summary.totalCount, 3);
      expect(loaded.summary.assetTotalFor('INR'), 16000);

      await cubit.load(includeInactive: true);
      final all = cubit.state as WalletLoaded;
      expect(all.wallets.length, 3);
      expect(all.activeWallets.length, 2);
      expect(all.summary.totalCount, 3);
    });

    test('emits error when repository fails', () async {
      final failing = WalletCubit(_FailingWalletRepository(database));
      addTearDown(failing.close);

      await failing.load();
      expect(failing.state, isA<WalletError>());
      expect((failing.state as WalletError).message, contains('offline'));

      // Retrying still transitions through loading into error.
      final states = <WalletState>[];
      final sub = failing.stream.listen(states.add);
      addTearDown(sub.cancel);
      await failing.refresh();
      expect(states.first, isA<WalletLoading>());
      expect(failing.state, isA<WalletError>());
    });

    test(
      'filters, sorting and remembered selection update loaded state',
      () async {
        await createWallet(
          name: 'Zeta Bank',
          type: WalletType.bank,
          openingBalance: 500,
        );
        await createWallet(
          name: 'Alpha Cash',
          openingBalance: 1000,
          includeInTotal: false,
          isActive: false,
        );
        final cubit = WalletCubit(wallets);
        addTearDown(cubit.close);
        await cubit.load(includeInactive: true);

        cubit.setSearchQuery(' cash ');
        var loaded = cubit.state as WalletLoaded;
        expect(loaded.visibleWallets.single.name, 'Alpha Cash');
        expect(loaded.filter.hasActiveFilters, isTrue);

        cubit.clearFilters();
        cubit.setTypeFilter(WalletType.bank);
        loaded = cubit.state as WalletLoaded;
        expect(loaded.visibleWallets.single.name, 'Zeta Bank');

        cubit.setTypeFilter(null);
        cubit.setStatusFilter(WalletStatusFilter.inactive);
        cubit.setInclusionFilter(WalletInclusionFilter.excluded);
        loaded = cubit.state as WalletLoaded;
        expect(loaded.visibleWallets.single.name, 'Alpha Cash');

        cubit.clearFilters();
        cubit.setSortOrder(WalletSortOrder.nameDesc);
        loaded = cubit.state as WalletLoaded;
        expect(loaded.visibleWallets.map((w) => w.name).toList(), [
          'Zeta Bank',
          'Alpha Cash',
        ]);

        cubit.rememberWalletSelection('wallet-123');
        expect(cubit.lastSelectedWalletId, 'wallet-123');
      },
    );

    test(
      'create, update, activation and delete refresh the loaded state',
      () async {
        final cubit = WalletCubit(wallets);
        addTearDown(cubit.close);
        await cubit.load(includeInactive: true);

        final wallet = Wallet(
          name: '  Main  ',
          type: WalletType.bank,
          openingBalance: 2500,
          currencyCode: 'USD',
        );
        expect(await cubit.create(wallet), isTrue);
        var loaded = cubit.state as WalletLoaded;
        final created = loaded.wallets.single;
        expect(created.name, 'Main');
        expect(loaded.balanceFor(created.id)?.balance, 2500);

        expect(
          await cubit.update(
            created.copyWith(name: 'Primary', includeInTotal: false),
          ),
          isTrue,
        );
        loaded = cubit.state as WalletLoaded;
        expect(loaded.wallets.single.name, 'Primary');
        expect(loaded.summary.assetTotalFor('USD'), 0);

        expect(await cubit.setActive(created.id, isActive: false), isTrue);
        loaded = cubit.state as WalletLoaded;
        expect(loaded.wallets.single.isActive, isFalse);
        expect(loaded.summary.activeCount, 0);

        expect(await cubit.toggleActive(loaded.wallets.single), isTrue);
        expect((cubit.state as WalletLoaded).wallets.single.isActive, isTrue);

        // Duplicate names fail with an error state.
        await createWallet(name: 'Duplicate');
        final duplicateResult = await cubit.create(
          Wallet(
            name: ' duplicate ',
            type: WalletType.cash,
            currencyCode: 'USD',
          ),
        );
        expect(duplicateResult, isFalse);
        expect(cubit.state, isA<WalletError>());
        expect(
          (cubit.state as WalletError).message.toLowerCase(),
          contains('already exists'),
        );

        // Restore a loaded state and delete the unused wallet.
        await cubit.refresh();
        expect(await cubit.delete(created.id), isTrue);
        loaded = cubit.state as WalletLoaded;
        expect(loaded.wallets.any((w) => w.id == created.id), isFalse);
      },
    );

    test('delete with history returns false and keeps wallet', () async {
      final wallet = await createWallet(openingBalance: 1000);
      final category = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      await addTransaction(
        wallet: wallet,
        category: category,
        type: TransactionType.expense,
        amount: 100,
      );
      final cubit = WalletCubit(wallets);
      addTearDown(cubit.close);
      await cubit.load();

      final history = await cubit.historyInfo(wallet.id);
      expect(history.hasAny, isTrue);
      expect(history.transactionCount, 1);
      expect(await cubit.delete(wallet.id), isFalse);
      expect(cubit.state, isA<WalletError>());
      expect(
        (cubit.state as WalletError).message,
        contains('Cannot delete a wallet with financial history'),
      );
      expect(await wallets.getById(wallet.id), isNotNull);
    });

    test('summary and balances refresh after financial changes', () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 10000);
      final bank = await createWallet(name: 'Bank', openingBalance: 5000);
      final salary = await categories.create(
        Category(name: 'Bonus', type: CategoryType.income),
      );
      final food = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        openingBalance: 0,
        currencyCode: 'USD',
      );

      final cubit = WalletCubit(wallets);
      addTearDown(cubit.close);
      await cubit.load();

      expect((cubit.state as WalletLoaded).summary.assetTotalFor('INR'), 15000);
      expect(
        (cubit.state as WalletLoaded).summary.liabilityOutstandingFor('USD'),
        0,
      );

      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 4000,
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 1500,
      );
      await transfers.create(
        TransferRecord(
          fromWalletId: cash.id,
          toWalletId: bank.id,
          amount: 2500,
          currencyCode: 'INR',
          transferDate: now,
        ),
        allowOverdraft: true,
      );
      await addTransaction(
        wallet: card,
        category: food,
        type: TransactionType.expense,
        amount: 700,
      );

      await cubit.refresh();
      final loaded = cubit.state as WalletLoaded;
      expect(loaded.balanceFor(cash.id)?.balance, 10000);
      expect(loaded.balanceFor(bank.id)?.balance, 7500);
      expect(loaded.balanceFor(card.id)?.balance, 700);
      expect(loaded.summary.assetTotalFor('INR'), 17500);
      expect(loaded.summary.liabilityOutstandingFor('USD'), 700);

      await cubit.loadSummary();
      expect(
        (cubit.state as WalletLoaded).summary.liabilityOutstandingFor('USD'),
        700,
      );
    });
  });

  group('WalletDetailsCubit', () {
    test('loads wallet details, financial summary and activities', () async {
      final cash = await createWallet(name: 'Cash', openingBalance: 10000);
      final bank = await createWallet(name: 'Bank', openingBalance: 2000);
      final salary = await categories.create(
        Category(name: 'Bonus', type: CategoryType.income),
      );
      final food = await categories.create(
        Category(name: 'Food', type: CategoryType.expense),
      );
      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 5000,
        title: 'Salary',
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 1250,
        title: 'Lunch',
      );
      await transfers.create(
        TransferRecord(
          fromWalletId: cash.id,
          toWalletId: bank.id,
          amount: 1000,
          currencyCode: 'INR',
          transferDate: now,
        ),
        allowOverdraft: true,
      );

      final cubit = WalletDetailsCubit(wallets);
      addTearDown(cubit.close);
      final states = <WalletDetailsState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      await cubit.load(cash.id);
      expect(states.first, isA<WalletDetailsLoading>());
      final loaded = cubit.state as WalletDetailsLoaded;
      expect(loaded.wallet.name, 'Cash');
      expect(loaded.balance.balance, 12750);
      expect(loaded.financialSummary.totalIncome, 5000);
      expect(loaded.financialSummary.totalExpenses, 1250);
      expect(loaded.financialSummary.totalOutgoingTransfers, 1000);
      expect(loaded.activities.length, 3);
      expect(loaded.filter, WalletActivityFilter.all);
      expect(loaded.hasOtherActiveWallet, isTrue);
      expect(loaded.hasSameCurrencyActiveWallet, isTrue);
      expect(loaded.hasTransferSource, isTrue);
      expect(loaded.hasTransferDestination, isTrue);

      await cubit.setFilter(WalletActivityFilter.income);
      var filtered = cubit.state as WalletDetailsLoaded;
      expect(filtered.filter, WalletActivityFilter.income);
      expect(filtered.visibleActivities.single.title, 'Salary');

      await cubit.setFilter(WalletActivityFilter.transfers);
      filtered = cubit.state as WalletDetailsLoaded;
      expect(
        filtered.visibleActivities.single.type,
        WalletActivityType.transferOut,
      );

      await cubit.setFilter(WalletActivityFilter.all);
      await cubit.setDateRange(fromDate: now + 100000, toDate: now + 200000);
      var dated = cubit.state as WalletDetailsLoaded;
      expect(dated.hasDateRange, isTrue);
      expect(dated.activities, isEmpty);

      await cubit.setDateRange(fromDate: now - 100000);
      dated = cubit.state as WalletDetailsLoaded;
      expect(dated.fromDate, now - 100000);
      expect(dated.toDate, isNull);
      expect(dated.hasDateRange, isTrue);

      await cubit.setDateRange(toDate: now + 200000);
      dated = cubit.state as WalletDetailsLoaded;
      expect(dated.fromDate, isNull);
      expect(dated.toDate, now + 200000);

      await cubit.clearDateRange();
      dated = cubit.state as WalletDetailsLoaded;
      expect(dated.hasDateRange, isFalse);
      expect(dated.activities.length, 3);

      // Refresh picks up a newly added transaction and recalculated balance.
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 750,
        title: 'Dinner',
      );
      await cubit.refresh();
      final refreshed = cubit.state as WalletDetailsLoaded;
      expect(refreshed.activities.length, 4);
      expect(refreshed.financialSummary.currentBalance, 12000);
      expect(refreshed.balance.balance, 12000);
    });

    test('reports not found and repository errors', () async {
      final missing = WalletDetailsCubit(wallets);
      addTearDown(missing.close);
      await missing.load('does-not-exist');
      expect(missing.state, isA<WalletDetailsNotFound>());

      final wallet = await createWallet();
      await wallets.softDelete(wallet.id);
      await missing.load(wallet.id);
      expect(missing.state, isA<WalletDetailsNotFound>());

      final failing = WalletDetailsCubit(_FailingWalletRepository(database));
      addTearDown(failing.close);
      await failing.load(wallet.id);
      expect(failing.state, isA<WalletDetailsError>());
      expect(
        (failing.state as WalletDetailsError).message,
        contains('Details offline'),
      );
    });
  });
}
