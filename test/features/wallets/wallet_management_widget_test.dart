import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/features/settings/presentation/pages/settings_page.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';
import 'package:avenlo/features/settings/presentation/widgets/theme_selector.dart';
import 'package:avenlo/features/shell/presentation/pages/main_screen.dart';
import 'package:avenlo/features/shell/presentation/widgets/app_bottom_nav.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_detail_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/transfers/presentation/pages/transfer_detail_page.dart';
import 'package:avenlo/features/transfers/presentation/pages/transfer_form_page.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_details_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_form_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_transactions_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallets_page.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_currencies_dialog.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_list_tile.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/shared/finance/wallet_option_tile.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';

import '../../helpers/in_memory_storage.dart';
import 'package:avenlo/features/transactions/presentation/constants/transaction_strings.dart';
import 'package:avenlo/features/transfers/presentation/constants/transfer_strings.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';
import 'package:avenlo/shared/currency/constants/currency_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class _HomeLauncher extends StatelessWidget {
  const _HomeLauncher();

  static const routes = <(String, String)>[
    (AppRoutes.wallets, 'Open wallets'),
    ('/overview', 'Open overview'),
    (AppRoutes.settings, 'Open settings'),
    ('/transactions/new?type=expense', 'Open add expense'),
    ('/transactions/new?type=income', 'Open add income'),
    (AppRoutes.transferNew, 'Open new transfer'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test home')),
      body: ListView(
        children: [
          for (final entry in routes)
            Padding(
              padding: const EdgeInsets.all(8),
              child: ElevatedButton(
                key: ValueKey('launch:${entry.$1}'),
                onPressed: () => context.push(entry.$1),
                child: Text(entry.$2),
              ),
            ),
        ],
      ),
    );
  }
}

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late WalletRepository wallets;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late WalletCubit walletCubit;
  late CurrencyCubit currencyCubit;
  late ThemeCubit themeCubit;

  final now = DateTime.now().millisecondsSinceEpoch;

  setUp(() {
    database = AppDatabase.forTesting(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    wallets = WalletRepository(database);
    categories = CategoryRepository(database);
    transactions = TransactionRepository(database);
    transfers = TransferRepository(database);
    HydratedBloc.storage = InMemoryStorage({
      'CurrencyCubit': {'code': 'INR'},
      'ThemeCubit': {'mode': 0},
    });
    currencyCubit = CurrencyCubit();
    themeCubit = ThemeCubit();
    walletCubit = WalletCubit(wallets);
  });

  tearDown(() async {
    await walletCubit.close();
    await currencyCubit.close();
    await themeCubit.close();
    await database.close();
  });

  Future<Wallet> createWallet({
    String name = 'Cash',
    WalletType type = WalletType.cash,
    int openingBalance = 0,
    int creditLimit = 0,
    String currencyCode = 'INR',
    bool includeInTotal = true,
    bool isActive = true,
    String? color,
    String? icon,
    String? description,
  }) {
    return wallets.create(
      Wallet(
        name: name,
        type: type,
        openingBalance: openingBalance,
        creditLimit: creditLimit,
        currencyCode: currencyCode,
        color: color,
        icon: icon,
        description: description,
        includeInTotal: includeInTotal,
        isActive: isActive,
      ),
    );
  }

  Future<Category> createCategory(
    String name,
    CategoryType type, {
    String? icon,
    String? color,
  }) async {
    final existing = await categories.getAll(type: type, includeInactive: true);
    for (final category in existing) {
      if (category.parentId == null &&
          category.name.toLowerCase() == name.toLowerCase()) {
        return category;
      }
    }
    return categories.create(
      Category(name: name, type: type, icon: icon, color: color),
    );
  }

  Future<TransactionRecord> addTransaction({
    required Wallet wallet,
    required Category category,
    required TransactionType type,
    required int amount,
    String title = 'Transaction',
    String? description,
    String? notes,
    int? date,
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
        description: description,
        notes: notes,
        transactionDate: date ?? now,
      ),
      allowOverdraft: allowOverdraft,
    );
  }

  Future<TransferRecord> addTransfer({
    required Wallet from,
    required Wallet to,
    required int amount,
    String? note,
    int? date,
  }) {
    return transfers.create(
      TransferRecord(
        fromWalletId: from.id,
        toWalletId: to.id,
        amount: amount,
        currencyCode: from.currencyCode,
        note: note,
        transferDate: date ?? now,
      ),
      allowOverdraft: true,
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    String initialLocation = '/',
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(path: '/', builder: (context, state) => const _HomeLauncher()),
        GoRoute(
          path: '/overview',
          builder: (context, state) => const OverviewPage(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const MainScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const SettingsPage(),
        ),
        GoRoute(
          path: AppRoutes.wallets,
          builder: (context, state) => const WalletListPage(),
        ),
        GoRoute(
          path: AppRoutes.walletNew,
          builder: (context, state) {
            final params = state.uri.queryParameters;
            final currency = params['currency'];
            final locked = params['lockCurrency'] == 'true';
            return WalletFormPage(
              lockedCurrencyCode: locked ? currency : null,
              initialCurrencyCode: locked ? null : currency,
            );
          },
        ),
        GoRoute(
          path: '/wallets/:id/edit',
          builder: (context, state) {
            final extra = state.extra;
            return WalletFormPage(
              walletId: state.pathParameters['id'],
              initialWallet: extra is Wallet ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/wallets/:id/transactions',
          builder: (context, state) =>
              WalletTransactionsPage(walletId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/wallets/:id',
          builder: (context, state) =>
              WalletDetailsPage(walletId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.transactionNew,
          builder: (context, state) {
            final query = state.uri.queryParameters;
            return TransactionFormPage(
              initialType: query['type'] == TransactionType.income.dbValue
                  ? TransactionType.income
                  : TransactionType.expense,
              initialWalletId: query['walletId'],
              lockWallet: query['lockWallet'] == 'true',
              lockType: query['lockType'] == 'true',
            );
          },
        ),
        GoRoute(
          path: '/transactions/:id/edit',
          builder: (context, state) {
            final extra = state.extra;
            return TransactionFormPage(
              transactionId: state.pathParameters['id'],
              initialTransaction: extra is TransactionRecord ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/transactions/:id',
          builder: (context, state) =>
              TransactionDetailPage(transactionId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.transferNew,
          builder: (context, state) {
            final query = state.uri.queryParameters;
            return TransferFormPage(
              initialFromWalletId: query['fromWalletId'],
              initialToWalletId: query['toWalletId'],
              lockFromWallet: query['lockFromWallet'] == 'true',
              lockToWallet: query['lockToWallet'] == 'true',
            );
          },
        ),
        GoRoute(
          path: '/transfers/:id/edit',
          builder: (context, state) {
            final extra = state.extra;
            return TransferFormPage(
              transferId: state.pathParameters['id'],
              initialTransfer: extra is TransferRecord ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/transfers/:id',
          builder: (context, state) =>
              TransferDetailPage(transferId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<WalletRepository>.value(value: wallets),
          RepositoryProvider<CategoryRepository>.value(value: categories),
          RepositoryProvider<TransactionRepository>.value(value: transactions),
          RepositoryProvider<TransferRepository>.value(value: transfers),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<WalletCubit>.value(value: walletCubit),
            BlocProvider<CurrencyCubit>.value(value: currencyCubit),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
            BlocProvider(create: (_) => CategoryCubit(categories)),
            BlocProvider(create: (_) => TransactionCubit(transactions)),
            BlocProvider(create: (_) => TransferCubit(transfers)),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: theme ?? AppTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openFromLauncher(WidgetTester tester, String route) async {
    final button = find.byKey(ValueKey('launch:$route'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  Future<void> revealInList(
    WidgetTester tester,
    Finder finder,
    Finder scrollable,
  ) async {
    if (finder.evaluate().isNotEmpty) return;
    await tester.scrollUntilVisible(finder, 200, scrollable: scrollable);
    await tester.pumpAndSettle();
  }

  Finder appField(String label) => find.byWidgetPredicate(
    (widget) => widget is AppTextField && widget.labelText == label,
  );

  Finder appFieldByHint(String hint) => find.byWidgetPredicate(
    (widget) => widget is AppTextField && widget.hintText == hint,
  );

  Future<void> enterField(
    WidgetTester tester,
    String label,
    String value,
  ) async {
    final finder = appField(label);
    await tester.ensureVisible(finder);
    await tester.enterText(finder, value);
    await tester.pump();
  }

  Finder walletTile(String name) => find.byWidgetPredicate(
    (widget) => widget is WalletListTile && widget.wallet.name == name,
  );

  Future<void> openWalletFilters(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-filter-button')),
    );
    await tester.pumpAndSettle();
  }

  Future<void> applyWalletFilters(WidgetTester tester) async {
    await tapVisible(tester, find.byKey(const ValueKey('wallet-filter-apply')));
    await tester.pumpAndSettle();
  }

  Future<void> selectAllWalletTypes(WidgetTester tester) async {
    await openWalletFilters(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-type-filter-all')),
    );
    await applyWalletFilters(tester);
  }

  Future<void> openWalletMenu(WidgetTester tester, String name) async {
    final menu = find.descendant(
      of: walletTile(name),
      matching: find.byType(PopupMenuButton<WalletTileAction>),
    );
    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
  }

  Future<void> tapWalletDetailsAction(
    WidgetTester tester,
    WalletTileAction action,
  ) async {
    await tapVisible(tester, find.byKey(const ValueKey('wallet-actions-menu')));
    await tapVisible(
      tester,
      find.byKey(ValueKey('wallet-action-${action.name}')),
    );
  }

  testWidgets('wallet list empty state creates a wallet with validation', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.wallets);

    expect(find.text(FinanceStrings.noWalletsTitle), findsOneWidget);
    final emptyCard = tester.widget<WalletCard>(
      find.ancestor(
        of: find.text(FinanceStrings.noWalletsTitle),
        matching: find.byType(WalletCard),
      ),
    );
    expect(emptyCard.borderless, isTrue);
    expect(emptyCard.color, AppPalette.light.walletCard);
    expect(emptyCard.boxShadow, AppPalette.light.walletCardShadow);
    await tapVisible(tester, find.text(WalletStrings.addFirstWallet));

    expect(find.text(FinanceStrings.addWallet), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    expect(find.text(WalletStrings.walletNameRequired), findsOneWidget);

    await enterField(tester, WalletStrings.walletName, '  Cash  ');
    await enterField(tester, WalletStrings.openingBalance, '120.50');
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = await wallets.getAll();
    expect(stored.single.name, 'Cash');
    expect(stored.single.openingBalance, 12050);
    expect(walletTile('Cash'), findsOneWidget);
    expect(find.textContaining('120.50'), findsWidgets);
  });

  testWidgets('wallet description is capped at 200 characters', (tester) async {
    await pumpApp(tester, initialLocation: AppRoutes.wallets);
    await tapVisible(tester, find.text(WalletStrings.addFirstWallet));

    final descriptionField = appField(
      AppStrings.optional(AppStrings.description),
    );
    expect(tester.widget<AppTextField>(descriptionField).maxLength, 200);

    await enterField(tester, WalletStrings.walletName, 'Notes Wallet');
    await enterField(
      tester,
      AppStrings.optional(AppStrings.description),
      List.filled(201, 'd').join(),
    );
    expect(
      tester.widget<AppTextField>(descriptionField).controller!.text.length,
      200,
    );

    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = await wallets.getAll();
    expect(stored.single.description, List.filled(200, 'd').join());
  });

  testWidgets('transaction description and notes are capped at 60 characters', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);
    await createCategory('Food', CategoryType.expense);
    await pumpApp(tester);
    await openFromLauncher(tester, '/transactions/new?type=expense');

    final descriptionField = appField(
      AppStrings.optional(AppStrings.description),
    );
    final notesField = appField(AppStrings.optional(AppStrings.notes));
    expect(tester.widget<AppTextField>(descriptionField).maxLength, 60);
    expect(tester.widget<AppTextField>(notesField).maxLength, 60);
    expect(
      TransactionStrings.descriptionTooLong,
      'Description cannot exceed 60 characters',
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-wallet-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    await enterField(tester, AppStrings.title, 'Groceries');
    await enterField(tester, AppStrings.amount, '10');
    await enterField(
      tester,
      AppStrings.optional(AppStrings.description),
      List.filled(61, 'd').join(),
    );
    await enterField(
      tester,
      AppStrings.optional(AppStrings.notes),
      List.filled(61, 'n').join(),
    );
    expect(
      tester.widget<AppTextField>(descriptionField).controller!.text.length,
      60,
    );
    expect(tester.widget<AppTextField>(notesField).controller!.text.length, 60);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-category-selector')),
    );
    await tapVisible(tester, find.text('Food').last);
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = (await transactions.getAll()).single;
    expect(stored.walletId, cash.id);
    expect(stored.description, List.filled(60, 'd').join());
    expect(stored.notes, List.filled(60, 'n').join());
  });

  testWidgets('transfer note is capped at 60 characters', (tester) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);
    final bank = await createWallet(name: 'Bank', type: WalletType.bank);
    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    await tapVisible(tester, find.text('Bank').last);

    final noteField = appField(AppStrings.optional(AppStrings.notes));
    expect(tester.widget<AppTextField>(noteField).maxLength, 60);

    await enterField(tester, AppStrings.amount, '10');
    await enterField(
      tester,
      AppStrings.optional(AppStrings.notes),
      List.filled(61, 'n').join(),
    );
    expect(tester.widget<AppTextField>(noteField).controller!.text.length, 60);

    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = (await transfers.getAll()).single;
    expect(stored.fromWalletId, cash.id);
    expect(stored.toWalletId, bank.id);
    expect(stored.note, List.filled(60, 'n').join());
  });

  testWidgets('wallet list search, filter and sort update visible wallets', (
    tester,
  ) async {
    await createWallet(
      name: 'Zeta Bank',
      type: WalletType.bank,
      openingBalance: 50000,
    );
    await createWallet(
      name: 'Alpha Cash',
      type: WalletType.cash,
      openingBalance: 10000,
    );
    await createWallet(
      name: 'Card',
      type: WalletType.creditCard,
      openingBalance: 2500,
      creditLimit: 50000,
      currencyCode: 'USD',
    );
    await createWallet(
      name: 'Archived',
      type: WalletType.savings,
      openingBalance: 3000,
      isActive: false,
    );

    await pumpApp(tester, initialLocation: AppRoutes.wallets);
    expect(find.text('Zeta Bank'), findsOneWidget);
    expect(find.text('Alpha Cash'), findsOneWidget);

    final searchField = tester.widget<TextField>(
      find.descendant(
        of: appFieldByHint(FinanceStrings.searchWalletsHint),
        matching: find.byType(TextField),
      ),
    );
    expect(searchField.decoration?.border?.borderSide, BorderSide.none);
    expect(searchField.decoration?.enabledBorder?.borderSide, BorderSide.none);
    final focusedBorder =
        searchField.decoration?.focusedBorder! as OutlineInputBorder;
    expect(focusedBorder.borderSide.color, AppPalette.light.primaryText);
    expect(focusedBorder.borderSide.width, AppDim.emphasisBorderWidth);

    await tester.enterText(
      appFieldByHint(FinanceStrings.searchWalletsHint),
      'zeta',
    );
    await tester.pumpAndSettle();
    expect(find.text('Zeta Bank'), findsOneWidget);
    expect(find.text('Alpha Cash'), findsNothing);

    await tester.enterText(
      appFieldByHint(FinanceStrings.searchWalletsHint),
      '',
    );
    await tester.pumpAndSettle();
    await openWalletFilters(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-type-filter-bank')),
    );
    await applyWalletFilters(tester);
    expect(find.text('Zeta Bank'), findsOneWidget);
    expect(find.text('Alpha Cash'), findsNothing);

    await selectAllWalletTypes(tester);
    expect(find.text('Zeta Bank'), findsOneWidget);
    expect(find.text('Alpha Cash'), findsOneWidget);

    List<String> orderedNames() => tester
        .widgetList<WalletListTile>(find.byType(WalletListTile))
        .map((tile) => tile.wallet.name)
        .toList();
    expect(orderedNames(), [
      'Alpha Cash',
      'Archived',
      'Card',
      'Zeta Bank',
    ]);

    await openWalletFilters(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-sort-filter-name-desc')),
    );
    await applyWalletFilters(tester);
    expect(orderedNames(), [
      'Zeta Bank',
      'Card',
      'Archived',
      'Alpha Cash',
    ]);
  });

  testWidgets('wallet list filter by inactive status', (tester) async {
    await createWallet(
      name: 'Zeta Bank',
      type: WalletType.bank,
      openingBalance: 50000,
    );
    await createWallet(
      name: 'Alpha Cash',
      type: WalletType.cash,
      openingBalance: 10000,
    );
    await createWallet(
      name: 'Archived',
      type: WalletType.savings,
      openingBalance: 3000,
      isActive: false,
    );

    await pumpApp(tester, initialLocation: AppRoutes.wallets);

    // Type filter reset back to all, then inactive status filter.
    await openWalletFilters(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-type-filter-savings')),
    );
    await applyWalletFilters(tester);
    expect(find.text('Archived'), findsOneWidget);
    expect(find.text('Zeta Bank'), findsNothing);
    await selectAllWalletTypes(tester);

    await openWalletFilters(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('wallet-status-filter-inactive')),
    );
    await applyWalletFilters(tester);
    expect(find.text('Archived'), findsOneWidget);
    expect(find.text('Zeta Bank'), findsNothing);

    // Reset clears every filter immediately while keeping the overlay open.
    await openWalletFilters(tester);
    await tapVisible(tester, find.byKey(const ValueKey('wallet-filter-reset')));
    expect(find.byKey(const ValueKey('wallet-filter-apply')), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);
    expect(find.text('Zeta Bank'), findsOneWidget);

    // The reset filters stay applied after closing the overlay.
    await tapVisible(tester, find.byKey(const ValueKey('wallet-filter-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wallet-filter-apply')), findsNothing);
    expect(find.text('Archived'), findsOneWidget);
    expect(find.text('Zeta Bank'), findsOneWidget);
  });

  testWidgets('system back closes wallet filters overlay before popping', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 10000);
    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.wallets);
    await openWalletFilters(tester);
    expect(find.byKey(const ValueKey('wallet-filter-apply')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wallet-filter-apply')), findsNothing);
    expect(find.byType(WalletListPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WalletListPage), findsNothing);
    expect(find.text('Test home'), findsOneWidget);
  });

  testWidgets('delete removes unused wallet and blocks wallet with history', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);
    final spare = await createWallet(name: 'Spare', openingBalance: 0);
    final food = await createCategory('Food', CategoryType.expense);
    await addTransaction(
      wallet: cash,
      category: food,
      type: TransactionType.expense,
      amount: 500,
      title: 'Lunch',
    );

    await pumpApp(tester, initialLocation: AppRoutes.wallets);

    await openWalletMenu(tester, 'Spare');
    await tapVisible(tester, find.text(AppStrings.delete));
    expect(find.text(WalletStrings.deleteWalletTitle), findsOneWidget);
    final cancelAction = tester.widget<AppButton>(
      find.widgetWithText(AppButton, AppStrings.cancel),
    );
    expect(cancelAction.type, AppButtonType.outlined);
    expect(cancelAction.variant, AppButtonVariant.secondary);
    expect(cancelAction.radius, AppDim.rM);
    final deleteAction = tester.widget<AppButton>(
      find.widgetWithText(AppButton, AppStrings.delete),
    );
    expect(deleteAction.type, AppButtonType.filled);
    expect(deleteAction.variant, AppButtonVariant.destructive);
    expect(deleteAction.radius, AppDim.rM);
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.delete));
    expect(await wallets.getById(spare.id), isNull);
    expect(find.text('Spare'), findsNothing);

    // Wallet with history cannot be deleted and offers deactivation instead.
    await openWalletMenu(tester, 'Cash');
    await tapVisible(tester, find.text(AppStrings.delete));
    expect(find.text(WalletStrings.cannotDeleteWallet), findsOneWidget);
    expect(find.textContaining('1 transaction'), findsOneWidget);

    await tapVisible(
      tester,
      find.widgetWithText(AppButton, WalletStrings.deactivate),
    );
    final deactivated = await wallets.getById(cash.id);
    expect(deactivated, isNotNull);
    expect(deactivated!.isActive, isFalse);
    expect(find.text(FinanceStrings.inactive), findsOneWidget);

    // Reactivate from the list menu.
    await openWalletMenu(tester, 'Cash');
    await tapVisible(tester, find.text(WalletStrings.activate));
    expect(
      find.text(WalletStrings.activateWalletTitle('Cash')),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.widgetWithText(AppButton, WalletStrings.activate),
    );
    expect((await wallets.getById(cash.id))!.isActive, isTrue);
  });

  testWidgets(
    'wallet details shows summary, recent activities and opens details',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final bank = await createWallet(name: 'Bank', openingBalance: 50000);
      final salary = await createCategory('Salary', CategoryType.income);
      final food = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 25000,
        title: 'Monthly Salary',
      );
      final lunch = await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 5000,
        title: 'Team Lunch',
      );
      await addTransfer(from: cash, to: bank, amount: 10000);

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      await tapVisible(tester, walletTile('Cash'));

      expect(find.text(WalletStrings.financialSummary), findsOneWidget);
      expect(find.text('FINANCIAL SUMMARY'), findsNothing);
      final summaryCard = find.byKey(const ValueKey('financial-summary-card'));
      expect(summaryCard, findsOneWidget);
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.moneyIn),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.moneyOut),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('₹250')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('₹150')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.incomeTile),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.expensesTile),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.transfersIn),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(WalletStrings.transfersOut),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('₹0')),
        findsOneWidget,
      );
      expect(find.text('₹0.00'), findsNothing);
      expect(find.text(WalletStrings.currentBalance), findsNothing);
      expect(find.text(WalletStrings.outstandingLiability), findsNothing);
      expect(find.text('Monthly Salary'), findsOneWidget);
      expect(find.text('Team Lunch'), findsOneWidget);
      expect(find.text('To Bank'), findsOneWidget);
      expect(
        find.text(
          DateFormat(
            'EEEE, d MMM',
          ).format(DateTime.fromMillisecondsSinceEpoch(now)),
        ),
        findsNothing,
      );
      expect(find.text(WalletStrings.transactionHistory), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text(WalletStrings.viewAll), findsOneWidget);
      expect(find.text(WalletStrings.viewAllTransactions), findsNothing);

      final activityCard = tester.widget<WalletCard>(
        find.ancestor(
          of: find.text('Team Lunch'),
          matching: find.byType(WalletCard),
        ),
      );
      expect(activityCard.borderless, isTrue);
      expect(activityCard.color, AppPalette.light.walletCard);
      expect(activityCard.boxShadow, AppPalette.light.walletCardShadow);
      expect(
        activityCard.borderRadiusGeometry,
        BorderRadius.circular(AppDim.rL),
      );

      await tapVisible(tester, find.text('Team Lunch'));

      final transactionDialog = find.byKey(
        const ValueKey('transaction-details-dialog'),
      );
      expect(transactionDialog, findsOneWidget);
      expect(
        find.descendant(
          of: transactionDialog,
          matching: find.text('Team Lunch'),
        ),
        findsOneWidget,
      );
      final editButton = find.descendant(
        of: transactionDialog,
        matching: find.widgetWithText(AppButton, AppStrings.edit),
      );
      expect(editButton, findsOneWidget);
      final editWidget = tester.widget<AppButton>(editButton);
      expect(editWidget.type, AppButtonType.outlined);
      expect(editWidget.variant, AppButtonVariant.secondary);
      expect(editWidget.icon, isNull);
      expect(find.text(TransactionStrings.editTransaction), findsNothing);
      expect(find.text(AppStrings.delete), findsOneWidget);

      // Close the dialog, then open the transfer activity.
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-details-close')),
      );
      expect(transactionDialog, findsNothing);
      await tapVisible(tester, find.text('To Bank'));
      final transferDialog = find.byKey(
        const ValueKey('transfer-details-dialog'),
      );
      expect(transferDialog, findsOneWidget);
      expect(
        find.descendant(
          of: transferDialog,
          matching: find.text(AppStrings.route('Cash', 'Bank')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferDialog,
          matching: find.textContaining('Cash ·'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: transferDialog,
          matching: find.textContaining('Bank ·'),
        ),
        findsOneWidget,
      );
      expect(lunch.id, isNotEmpty);
    },
  );

  testWidgets(
    'wallet details shows only the latest three activities and view all opens history',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final salary = await createCategory('Salary', CategoryType.income);
      final food = await createCategory('Food', CategoryType.expense);

      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 10000,
        title: 'Oldest Activity',
        date: now - 4000,
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 2000,
        title: 'Second Activity',
        date: now - 3000,
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 3000,
        title: 'Third Activity',
        date: now - 2000,
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 4000,
        title: 'Latest Activity',
        date: now - 1000,
      );

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      expect(find.text('Latest Activity'), findsOneWidget);
      expect(find.text('Third Activity'), findsOneWidget);
      expect(find.text('Second Activity'), findsOneWidget);
      expect(find.text('Oldest Activity'), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      final latestDay = DateFormat(
        'EEEE, d MMM',
      ).format(DateTime.fromMillisecondsSinceEpoch(now - 1000));
      expect(find.text(latestDay), findsNothing);

      await tapVisible(tester, find.text(WalletStrings.viewAll));

      expect(find.byType(WalletTransactionsPage), findsOneWidget);
      expect(find.text(latestDay), findsOneWidget);
      expect(find.text('Latest Activity'), findsOneWidget);
      expect(find.text('Oldest Activity'), findsOneWidget);
    },
  );

  testWidgets(
    'wallet details header, actions and description follow the redesign',
    (tester) async {
      final longDescription = List.filled(
        24,
        'Detailed wallet note for layout',
      ).join(' ');
      final wallet = await createWallet(
        name: 'Main Cash',
        type: WalletType.cash,
        openingBalance: 1200000,
        color: '#16A34A',
        description: longDescription,
      );

      await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text(WalletStrings.walletDetails),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Main Cash'),
        ),
        findsNothing,
      );

      final detailsCard = find.byKey(const ValueKey('wallet-details-card'));
      final card = tester.widget<WalletCard>(detailsCard);
      expect(card.borderless, isTrue);
      expect(card.color, AppPalette.light.walletCard);
      expect(card.boxShadow, AppPalette.light.walletCardShadow);
      expect(card.borderRadiusGeometry, BorderRadius.circular(AppDim.rM));

      final header = tester.widget<Container>(
        find.byKey(const ValueKey('wallet-details-header')),
      );
      final headerGradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(headerGradient.colors, const [
        Color(0xFF15803D),
        Color(0xFF166534),
      ]);

      expect(
        find.descendant(of: detailsCard, matching: find.text('Main Cash')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('Cash · INR')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(WalletStrings.balanceLabel),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-header-amount')),
          matching: find.text('₹12k'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(FinanceStrings.active),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(WalletStrings.includedInTotalPill),
        ),
        findsOneWidget,
      );
      final headerName = find.byKey(const ValueKey('wallet-header-name'));
      final headerAmount = find.byKey(const ValueKey('wallet-header-amount'));
      expect(headerName, findsOneWidget);
      expect(headerAmount, findsOneWidget);
      expect(
        find.ancestor(of: headerName, matching: find.byType(Expanded)),
        findsWidgets,
      );
      expect(
        find.ancestor(of: headerAmount, matching: find.byType(Expanded)),
        findsNothing,
      );
      expect(
        find.ancestor(of: headerAmount, matching: find.byType(Flexible)),
        findsNothing,
      );
      final headerRect = tester.getRect(
        find.byKey(const ValueKey('wallet-details-header')),
      );
      final amountRect = tester.getRect(headerAmount);
      expect(amountRect.right, closeTo(headerRect.right - AppDim.m, 0.01));

      final openingStat = find.byKey(
        const ValueKey('wallet-opening-balance-stat'),
      );
      expect(
        find.descendant(
          of: openingStat,
          matching: find.text(WalletStrings.openingBalance),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: openingStat, matching: find.text('₹12k')),
        findsOneWidget,
      );
      final openingLabel = tester.widget<Text>(
        find.descendant(
          of: openingStat,
          matching: find.text(WalletStrings.openingBalance),
        ),
      );
      final openingValue = tester.widget<Text>(
        find.descendant(of: openingStat, matching: find.text('₹12k')),
      );
      expect(openingLabel.style?.color, AppPalette.light.textSecondary);
      expect(openingLabel.style?.fontSize, AppTextStyle.xxs.fontSize);
      expect(openingValue.style?.color, AppPalette.light.textPrimary);
      expect(openingValue.style?.fontSize, AppTextStyle.s.fontSize);
      expect(openingValue.style?.fontWeight, FontWeight.w700);
      final openingStatRect = tester.getRect(openingStat);
      final cardRect = tester.getRect(detailsCard);
      expect(openingStatRect.left, closeTo(cardRect.left + AppDim.m, 0.01));
      final openingLabelRect = tester.getRect(
        find.descendant(
          of: openingStat,
          matching: find.text(WalletStrings.openingBalance),
        ),
      );
      final openingValueRect = tester.getRect(
        find.descendant(of: openingStat, matching: find.text('₹12k')),
      );
      expect(openingLabelRect.right, lessThan(openingValueRect.left));
      expect(openingLabelRect.top, lessThan(openingValueRect.bottom));
      expect(openingValueRect.top, lessThan(openingLabelRect.bottom));
      expect(openingStatRect.top - headerRect.bottom, closeTo(AppDim.m, 0.01));
      final noteBoxRect = tester.getRect(
        find.byKey(const ValueKey('wallet-description-box')),
      );
      expect(noteBoxRect.top - openingStatRect.bottom, closeTo(AppDim.m, 0.01));

      expect(
        find.byKey(const ValueKey('pay-credit-card-button')),
        findsNothing,
      );
      expect(find.textContaining('% used'), findsNothing);

      final appBar = find.byType(AppBar);
      final editButton = find.descendant(
        of: appBar,
        matching: find.byKey(const ValueKey('wallet-edit-button')),
      );
      expect(editButton, findsOneWidget);
      expect(
        find.descendant(
          of: appBar,
          matching: find.byTooltip(WalletStrings.editWallet),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: appBar, matching: find.byIcon(Icons.edit_outlined)),
        findsOneWidget,
      );
      final actionsMenu = find.descendant(
        of: appBar,
        matching: find.byKey(const ValueKey('wallet-actions-menu')),
      );
      expect(actionsMenu, findsOneWidget);
      final menuIcon = find.descendant(
        of: appBar,
        matching: find.byIcon(Icons.more_vert_rounded),
      );
      expect(menuIcon, findsOneWidget);
      expect(tester.widget<Icon>(menuIcon).color, AppPalette.light.iconPrimary);
      expect(
        find.byKey(const ValueKey('wallet-toggle-active-button')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-toggle-inclusion-button')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('wallet-delete-button')), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);

      await tapVisible(tester, actionsMenu);
      expect(find.text(WalletStrings.exclude), findsOneWidget);
      expect(find.text(WalletStrings.deactivate), findsOneWidget);
      expect(find.text(AppStrings.delete), findsOneWidget);
      expect(find.text(AppStrings.edit), findsNothing);
      await tester.tapAt(const Offset(8, 400));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.delete), findsNothing);

      final descriptionBox = find.byKey(
        const ValueKey('wallet-description-box'),
      );
      expect(descriptionBox, findsOneWidget);
      final boxContainer = tester.widget<Container>(descriptionBox);
      final boxDecoration = boxContainer.decoration! as BoxDecoration;
      expect(boxDecoration.color, AppPalette.light.walletDescriptionBackground);
      expect(boxDecoration.borderRadius, BorderRadius.circular(AppDim.rM));
      expect(
        boxContainer.padding,
        EdgeInsets.all(AppDim.walletDescriptionPadding),
      );
      final description = find.text(longDescription);
      expect(description, findsOneWidget);
      expect(
        find.descendant(of: descriptionBox, matching: description),
        findsOneWidget,
      );
      expect(tester.widget<Text>(description).maxLines, 2);
      expect(
        find.descendant(
          of: descriptionBox,
          matching: find.text(WalletStrings.readMore),
        ),
        findsOneWidget,
      );
      expect(find.text(WalletStrings.showLess), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-description-toggle')),
      );
      expect(tester.widget<Text>(description).maxLines, isNull);
      expect(find.text(WalletStrings.showLess), findsOneWidget);
      expect(find.text(WalletStrings.readMore), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-description-toggle')),
      );
      expect(tester.widget<Text>(description).maxLines, 2);
      expect(find.text(WalletStrings.readMore), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details combines inactive and excluded states with grey credit bar',
    (tester) async {
      final activeCard = await createWallet(
        name: 'Frozen Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        color: '#F59E0B',
        includeInTotal: false,
      );
      final category = await createCategory('Shopping', CategoryType.expense);
      await addTransaction(
        wallet: activeCard,
        category: category,
        type: TransactionType.expense,
        amount: 600000,
        title: 'TV',
      );
      final card = await wallets.update(activeCard.copyWith(isActive: false));

      await pumpApp(tester, initialLocation: '/wallets/${card.id}');

      final header = tester.widget<Container>(
        find.byKey(const ValueKey('wallet-details-header')),
      );
      final gradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors, const [
        AppColors.inactiveWalletGradientStart,
        AppColors.inactiveWalletGradientEnd,
      ]);

      final detailsCard = find.byKey(const ValueKey('wallet-details-card'));
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(FinanceStrings.inactive),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(WalletStrings.excludedFromTotalPill),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(FinanceStrings.outstanding),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹6k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('Available')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹4k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('60% used')),
        findsOneWidget,
      );
      final openingStat = find.byKey(
        const ValueKey('wallet-opening-balance-stat'),
      );
      expect(
        find.descendant(
          of: openingStat,
          matching: find.text(WalletStrings.openingBalance),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: openingStat, matching: find.text('₹0')),
        findsOneWidget,
      );
      final limitStat = find.byKey(const ValueKey('wallet-limit-stat'));
      expect(
        find.descendant(
          of: limitStat,
          matching: find.text(FinanceStrings.limit),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: limitStat, matching: find.text('₹10k')),
        findsOneWidget,
      );
      final openingRect = tester.getRect(openingStat);
      final limitRect = tester.getRect(limitStat);
      final statCardRect = tester.getRect(detailsCard);
      expect(openingRect.left, closeTo(statCardRect.left + AppDim.m, 0.01));
      expect(limitRect.right, closeTo(statCardRect.right - AppDim.m, 0.01));
      final usedRect = tester.getRect(
        find.descendant(of: detailsCard, matching: find.text('60% used')),
      );
      expect(usedRect.right, closeTo(statCardRect.right - AppDim.m, 0.01));
      final limitLabel = tester.widget<Text>(
        find.descendant(
          of: limitStat,
          matching: find.text(FinanceStrings.limit),
        ),
      );
      final limitValue = tester.widget<Text>(
        find.descendant(of: limitStat, matching: find.text('₹10k')),
      );
      expect(limitLabel.style?.color, AppPalette.light.textSecondary);
      expect(limitLabel.style?.fontSize, AppTextStyle.xxs.fontSize);
      expect(limitValue.style?.color, AppPalette.light.textPrimary);
      expect(limitValue.style?.fontSize, AppTextStyle.s.fontSize);
      expect(limitValue.style?.fontWeight, FontWeight.w700);
      expect(
        find.byKey(const ValueKey('wallet-description-toggle')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-description-box')),
        findsNothing,
      );

      final usedLabel = tester.widget<Text>(
        find.descendant(of: detailsCard, matching: find.text('60% used')),
      );
      expect(usedLabel.style?.color, AppPalette.light.walletInactiveIcon);
      final progress = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: detailsCard,
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(progress.value, closeTo(0.6, 0.001));
      expect(progress.color, AppPalette.light.walletInactiveBar);
      expect(progress.backgroundColor, AppPalette.light.walletInactiveTile);
      expect(progress.minHeight, AppDim.walletDetailBarHeight);

      final headerFinder = find.byKey(const ValueKey('wallet-details-header'));
      expect(
        find.byKey(const ValueKey('wallet-quick-actions-card')),
        findsNothing,
      );
      final pay = find.byKey(const ValueKey('pay-credit-card-button'));
      expect(pay, findsNothing);
      final expense = find.byKey(const ValueKey('wallet-quick-action-expense'));
      expect(expense, findsNothing);

      final activate = find.byKey(const ValueKey('wallet-activate-button'));
      expect(
        find.descendant(of: headerFinder, matching: activate),
        findsOneWidget,
      );
      final activateButton = tester.widget<AppButton>(activate);
      expect(activateButton.label, WalletStrings.activateWallet);
      expect(activateButton.icon, Icons.power_settings_new_rounded);
      expect(
        activateButton.backgroundColor,
        AppPalette.light.gradientActionBackground,
      );
      expect(
        activateButton.foregroundColor,
        AppPalette.light.walletActivateForeground,
      );
      expect(activateButton.radius, AppDim.rM);
      expect(activateButton.height, AppDim.walletActionButtonHeight);
      expect(activateButton.onPressed, isNotNull);

      expect(find.byKey(const ValueKey('wallet-state-note')), findsNothing);
      expect(find.byKey(const ValueKey('wallet-inactive-title')), findsNothing);
      expect(find.byKey(const ValueKey('wallet-inactive-body')), findsNothing);

      final actionsMenu = find.byKey(const ValueKey('wallet-actions-menu'));
      await tapVisible(tester, actionsMenu);
      expect(find.text(WalletStrings.deactivate), findsNothing);
      expect(find.text(WalletStrings.exclude), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-action-toggleActive')),
          matching: find.text(WalletStrings.activate),
        ),
        findsOneWidget,
      );
      expect(find.text(WalletStrings.include), findsOneWidget);
      expect(find.text(AppStrings.delete), findsOneWidget);
      await tester.tapAt(const Offset(8, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details dark card omits shadow, keeps saved gradient and hides empty description',
    (tester) async {
      final wallet = await createWallet(
        name: 'Dark Amber',
        type: WalletType.cash,
        openingBalance: 1200000,
        color: '#F59E0B',
      );
      await createWallet(
        name: 'Dark Bank',
        type: WalletType.bank,
        openingBalance: 50000,
      );

      await pumpApp(
        tester,
        initialLocation: '/wallets/${wallet.id}',
        theme: AppTheme.dark,
      );

      final menuIcon = find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.more_vert_rounded),
      );
      expect(menuIcon, findsOneWidget);
      expect(tester.widget<Icon>(menuIcon).color, AppPalette.dark.iconPrimary);

      final detailsCard = find.byKey(const ValueKey('wallet-details-card'));
      final card = tester.widget<WalletCard>(detailsCard);
      expect(card.borderless, isTrue);
      expect(card.color, AppPalette.dark.walletCard);
      expect(card.boxShadow, isEmpty);

      final header = tester.widget<Container>(
        find.byKey(const ValueKey('wallet-details-header')),
      );
      final gradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors, const [Color(0xFFC2410C), Color(0xFF9A3412)]);
      final name = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-details-header')),
          matching: find.text('Dark Amber'),
        ),
      );
      expect(name.style?.color, AppColors.white);
      expect(find.byIcon(Icons.block_rounded), findsNothing);
      expect(
        find.byKey(const ValueKey('wallet-description-toggle')),
        findsNothing,
      );
      expect(find.text(AppStrings.description), findsNothing);

      final summaryCard = tester.widget<WalletCard>(
        find.byKey(const ValueKey('financial-summary-card')),
      );
      expect(summaryCard.borderless, isTrue);
      expect(summaryCard.color, AppPalette.dark.walletCard);
      expect(summaryCard.boxShadow, isEmpty);

      final quickActions = <String, IconData>{
        'wallet-quick-action-income': Icons.south_west_rounded,
        'wallet-quick-action-expense': Icons.north_east_rounded,
        'wallet-quick-action-transferIn': Icons.download_rounded,
        'wallet-quick-action-transferOut': Icons.upload_rounded,
      };
      final headerFinder = find.byKey(const ValueKey('wallet-details-header'));
      for (final entry in quickActions.entries) {
        final buttonFinder = find.byKey(ValueKey(entry.key));
        expect(
          find.descendant(of: headerFinder, matching: buttonFinder),
          findsOneWidget,
        );
        final button = tester.widget<AppButton>(buttonFinder);
        expect(button.type, AppButtonType.filled);
        expect(button.height, AppDim.walletActionCircleSize);
        expect(button.radius, AppDim.rFull);
        expect(
          button.backgroundColor,
          AppPalette.dark.gradientActionBackground,
        );
        expect(button.foregroundColor, const Color(0xFFC2410C));
        expect(button.onPressed, isNotNull);
        expect(
          find.descendant(of: buttonFinder, matching: find.byIcon(entry.value)),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets(
    'wallet details dark financial summary uses dark tiles and transfer-out color',
    (tester) async {
      final cash = await createWallet(
        name: 'Dark Flow',
        openingBalance: 1000000,
      );
      final bank = await createWallet(
        name: 'Dark Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final salary = await createCategory('Salary', CategoryType.income);
      final food = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 500000,
        title: 'Salary',
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 200000,
        title: 'Groceries',
      );
      await addTransfer(from: bank, to: cash, amount: 100000);
      await addTransfer(from: cash, to: bank, amount: 100000);

      await pumpApp(
        tester,
        initialLocation: '/wallets/${cash.id}',
        theme: AppTheme.dark,
      );

      final summary = find.byKey(const ValueKey('financial-summary-card'));
      expect(
        tester.widget<WalletCard>(summary).padding,
        EdgeInsets.all(AppDim.m),
      );
      final inBar = find.descendant(
        of: summary,
        matching: find.byKey(const ValueKey('financial-money-in-bar')),
      );
      final outBar = find.descendant(
        of: summary,
        matching: find.byKey(const ValueKey('financial-money-out-bar')),
      );
      expect(tester.widget<Container>(inBar).color, AppPalette.dark.success);
      expect(tester.widget<Container>(outBar).color, AppPalette.dark.error);
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: summary,
                matching: find.text(WalletStrings.moneyIn),
              ),
            )
            .style
            ?.color,
        AppPalette.dark.success,
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: summary,
                matching: find.text(WalletStrings.moneyOut),
              ),
            )
            .style
            ?.color,
        AppPalette.dark.error,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹6k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹3k')),
        findsOneWidget,
      );

      final tiles = <String, Color>{
        'financial-tile-income': const Color(0xFF34D399),
        'financial-tile-expenses': const Color(0xFFFB7185),
        'financial-tile-transfers-in': const Color(0xFF38BDF8),
        'financial-tile-transfers-out': const Color(0xFFFB923C),
      };
      for (final entry in tiles.entries) {
        final tile = find.descendant(
          of: summary,
          matching: find.byKey(ValueKey(entry.key)),
        );
        expect(tile, findsOneWidget);
        final container = tester.widget<Container>(
          find.descendant(of: tile, matching: find.byType(Container)).first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.color, AppColors.darkFinancialTile);
        expect(decoration.color, const Color(0xFF222228));
        expect(
          decoration.color,
          AppPalette.dark.financialTileBackground(entry.value),
        );
        final badge = tester.widget<AppIconBadge>(
          find.descendant(of: tile, matching: find.byType(AppIconBadge)),
        );
        expect(badge.circle, isTrue);
        expect(badge.color, entry.value);
        expect(
          badge.background,
          entry.value.withValues(alpha: AppPalette.alphaFinancialTileIcon),
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details blocked delete dialog explains history and hides deactivate when inactive',
    (tester) async {
      final cash = await createWallet(
        name: 'Busy Cash',
        openingBalance: 100000,
      );
      final food = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 1000,
        title: 'Snack',
      );

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      final actionsMenu = find.byKey(const ValueKey('wallet-actions-menu'));
      expect(actionsMenu, findsOneWidget);
      await tapWalletDetailsAction(tester, WalletTileAction.delete);

      expect(find.byType(BottomSheet), findsNothing);
      final dialog = find.byType(AppDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(
          of: dialog,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(WalletStrings.cannotDeleteWallet),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.textContaining('1 transaction'),
        ),
        findsOneWidget,
      );
      final notNow = find.descendant(
        of: dialog,
        matching: find.widgetWithText(AppButton, WalletStrings.notNow),
      );
      expect(notNow, findsOneWidget);
      final notNowButton = tester.widget<AppButton>(notNow);
      expect(notNowButton.type, AppButtonType.outlined);
      expect(notNowButton.variant, AppButtonVariant.secondary);
      expect(notNowButton.radius, AppDim.rM);

      final deactivateAction = find.descendant(
        of: dialog,
        matching: find.widgetWithText(AppButton, WalletStrings.deactivate),
      );
      expect(deactivateAction, findsOneWidget);
      final deactivateButton = tester.widget<AppButton>(deactivateAction);
      expect(deactivateButton.type, AppButtonType.filled);
      expect(deactivateButton.variant, AppButtonVariant.primary);
      expect(deactivateButton.radius, AppDim.rM);

      await tapVisible(tester, deactivateAction);
      final deactivated = await wallets.getById(cash.id);
      expect(deactivated, isNotNull);
      expect(deactivated!.isActive, isFalse);
      expect(find.text(FinanceStrings.inactive), findsOneWidget);
      expect(find.text(WalletStrings.activateWallet), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wallet-activate-button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('wallet-state-note')), findsNothing);
      expect(actionsMenu, findsOneWidget);

      await tapWalletDetailsAction(tester, WalletTileAction.delete);
      final secondDialog = find.byType(AppDialog);
      expect(secondDialog, findsOneWidget);
      expect(
        find.descendant(
          of: secondDialog,
          matching: find.text(WalletStrings.cannotDeleteWallet),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: secondDialog,
          matching: find.text(WalletStrings.deactivate),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: secondDialog,
          matching: find.textContaining(
            WalletStrings.walletHasHistoryInactiveBody,
          ),
        ),
        findsOneWidget,
      );
      final secondNotNow = find.descendant(
        of: secondDialog,
        matching: find.widgetWithText(AppButton, WalletStrings.notNow),
      );
      expect(secondNotNow, findsOneWidget);
      final secondNotNowButton = tester.widget<AppButton>(secondNotNow);
      expect(secondNotNowButton.type, AppButtonType.outlined);
      expect(secondNotNowButton.variant, AppButtonVariant.secondary);
      await tapVisible(
        tester,
        find.widgetWithText(AppButton, WalletStrings.notNow),
      );
      expect(find.byType(AppDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets(
    'wallet details financial summary shows empty state and zero amounts cleanly',
    (tester) async {
      final cash = await createWallet(
        name: 'Idle Cash',
        openingBalance: 100000,
        description: 'Short note',
      );

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      final summary = find.byKey(const ValueKey('financial-summary-card'));
      expect(summary, findsOneWidget);
      final heading = tester.widget<Text>(
        find.byKey(const ValueKey('financial-summary-heading')),
      );
      expect(heading.data, WalletStrings.financialSummary);
      expect(heading.style?.letterSpacing, 0);
      final emptyBar = find.byKey(const ValueKey('financial-empty-bar'));
      expect(find.descendant(of: summary, matching: emptyBar), findsOneWidget);
      expect(
        tester.widget<Container>(emptyBar).color,
        AppPalette.light.progressTrack,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-money-in-bar')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-money-out-bar')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.noActivityYet),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹0')),
        findsNWidgets(6),
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹0.00')),
        findsNothing,
      );
      for (final label in [
        WalletStrings.incomeTile,
        WalletStrings.expensesTile,
        WalletStrings.transfersIn,
        WalletStrings.transfersOut,
      ]) {
        expect(
          find.descendant(of: summary, matching: find.text(label)),
          findsOneWidget,
        );
      }

      expect(find.text('Short note'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wallet-description-toggle')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'wallet details financial summary splits money in and out with tinted tiles',
    (tester) async {
      final cash = await createWallet(
        name: 'Flow Cash',
        openingBalance: 1000000,
      );
      final bank = await createWallet(
        name: 'Flow Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final salary = await createCategory('Salary', CategoryType.income);
      final food = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: cash,
        category: salary,
        type: TransactionType.income,
        amount: 500000,
        title: 'Salary',
      );
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 200000,
        title: 'Groceries',
      );
      await addTransfer(from: bank, to: cash, amount: 100000);
      await addTransfer(from: cash, to: bank, amount: 100000);

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      final summary = find.byKey(const ValueKey('financial-summary-card'));
      expect(summary, findsOneWidget);
      expect(
        tester.widget<WalletCard>(summary).padding,
        EdgeInsets.all(AppDim.m),
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyIn),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyOut),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹6k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹3k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹5k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹2k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹1k')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.noActivityYet),
        ),
        findsNothing,
      );

      final inBar = find.byKey(const ValueKey('financial-money-in-bar'));
      final outBar = find.byKey(const ValueKey('financial-money-out-bar'));
      expect(inBar, findsOneWidget);
      expect(outBar, findsOneWidget);
      expect(tester.widget<Container>(inBar).color, AppPalette.light.success);
      expect(tester.widget<Container>(outBar).color, AppPalette.light.error);
      expect(tester.getSize(inBar).height, AppDim.progressBarHeight);
      final barGap = find.byKey(const ValueKey('financial-bar-gap'));
      expect(barGap, findsOneWidget);
      expect(tester.getSize(barGap).width, AppDim.summaryBarGap);
      final inWidth = tester.getSize(inBar).width;
      final outWidth = tester.getSize(outBar).width;
      expect(inWidth / outWidth, closeTo(2, 0.02));

      final moneyIn = tester.widget<Text>(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyIn),
        ),
      );
      final moneyOut = tester.widget<Text>(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyOut),
        ),
      );
      expect(moneyIn.style?.fontSize, AppTextStyle.bodyCompact.fontSize);
      expect(moneyIn.style?.fontWeight, FontWeight.w700);
      expect(moneyIn.style?.color, AppPalette.light.success);
      expect(moneyOut.style?.fontSize, AppTextStyle.bodyCompact.fontSize);
      expect(moneyOut.style?.fontWeight, FontWeight.w700);
      expect(moneyOut.style?.color, AppPalette.light.error);

      final tiles = <String, ({Color color, IconData icon})>{
        'financial-tile-income': (
          color: AppPalette.light.success,
          icon: Icons.south_west_rounded,
        ),
        'financial-tile-expenses': (
          color: AppPalette.light.error,
          icon: Icons.north_east_rounded,
        ),
        'financial-tile-transfers-in': (
          color: AppPalette.light.info,
          icon: Icons.download_rounded,
        ),
        'financial-tile-transfers-out': (
          color: AppPalette.light.summaryTransferOut,
          icon: Icons.upload_rounded,
        ),
      };
      for (final entry in tiles.entries) {
        final tile = find.byKey(ValueKey(entry.key));
        expect(tile, findsOneWidget);
        final container = tester.widget<Container>(
          find.descendant(of: tile, matching: find.byType(Container)).first,
        );
        final decoration = container.decoration! as BoxDecoration;
        expect(
          decoration.color,
          entry.value.color.withValues(alpha: AppPalette.alphaFinancialTile),
        );
        expect(
          decoration.color,
          AppPalette.light.financialTileBackground(entry.value.color),
        );
        expect(decoration.borderRadius, BorderRadius.circular(AppDim.rM));
        expect(container.padding, EdgeInsets.all(AppDim.summaryTilePadding));
        final badge = tester.widget<AppIconBadge>(
          find.descendant(of: tile, matching: find.byType(AppIconBadge)),
        );
        expect(badge.circle, isTrue);
        expect(badge.color, entry.value.color);
        expect(badge.icon, entry.value.icon);
        expect(badge.size, AppDim.summaryTileIconSize);
        expect(
          badge.background,
          entry.value.color.withValues(
            alpha: AppPalette.alphaFinancialTileIcon,
          ),
        );
      }
      final transferOutLabel = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('financial-tile-transfers-out')),
          matching: find.text(WalletStrings.transfersOut),
        ),
      );
      expect(transferOutLabel.style?.fontSize, 11);
      expect(transferOutLabel.style?.color, AppPalette.light.textSecondary);
      final incomeAmount = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('financial-tile-income')),
          matching: find.text('₹5k'),
        ),
      );
      expect(incomeAmount.style?.fontSize, 15);
      expect(incomeAmount.style?.fontWeight, FontWeight.w700);
      expect(incomeAmount.style?.color, AppPalette.light.textPrimary);
      expect(find.text(WalletStrings.currentBalance), findsNothing);
      expect(find.text(WalletStrings.outstandingLiability), findsNothing);
    },
  );

  testWidgets(
    'wallet details credit card financial summary omits income and transfer out',
    (tester) async {
      final bank = await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
      );
      final food = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: card,
        category: food,
        type: TransactionType.expense,
        amount: 300000,
        title: 'Purchase',
      );
      await addTransfer(from: bank, to: card, amount: 100000);

      await pumpApp(tester, initialLocation: '/wallets/${card.id}');

      final summary = find.byKey(const ValueKey('financial-summary-card'));
      expect(summary, findsOneWidget);
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.creditCardMoneyIn),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.creditCardMoneyOut),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyIn),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.moneyOut),
        ),
        findsNothing,
      );
      final inBar = find.descendant(
        of: summary,
        matching: find.byKey(const ValueKey('financial-money-in-bar')),
      );
      final outBar = find.descendant(
        of: summary,
        matching: find.byKey(const ValueKey('financial-money-out-bar')),
      );
      expect(tester.widget<Container>(inBar).color, AppPalette.light.success);
      expect(tester.widget<Container>(outBar).color, AppPalette.light.error);
      expect(
        tester.getSize(inBar).width / tester.getSize(outBar).width,
        closeTo(1 / 3, 0.02),
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-tile-expenses')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-tile-transfers-in')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-tile-income')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-tile-transfers-out')),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.incomeTile),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.text(WalletStrings.transfersOut),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹3k')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: summary, matching: find.text('₹1k')),
        findsNWidgets(2),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details gradient card shows four evenly spaced normal actions',
    (tester) async {
      final wallet = await createWallet(
        name: 'Main Cash',
        openingBalance: 100000,
        color: '#16A34A',
      );
      await createWallet(
        name: 'Main Bank',
        type: WalletType.bank,
        openingBalance: 50000,
      );
      await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');

      final detailsCard = find.byKey(const ValueKey('wallet-details-card'));
      final headerFinder = find.byKey(const ValueKey('wallet-details-header'));
      expect(
        find.byKey(const ValueKey('wallet-quick-actions-card')),
        findsNothing,
      );
      final cards = tester.widget<WalletCard>(detailsCard);
      expect(cards.borderRadiusGeometry, BorderRadius.circular(AppDim.rM));
      expect(cards.clipBehavior, Clip.antiAlias);

      final header = tester.widget<Container>(headerFinder);
      final gradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors, const [Color(0xFF15803D), Color(0xFF166534)]);

      final decor = find.descendant(
        of: headerFinder,
        matching: find.byKey(const ValueKey('wallet-header-decor-circle')),
      );
      expect(decor, findsOneWidget);
      final decorDecoration =
          tester.widget<Container>(decor).decoration! as BoxDecoration;
      expect(decorDecoration.shape, BoxShape.circle);
      expect(
        decorDecoration.color,
        AppColors.white.withValues(alpha: AppPalette.alphaWalletHeaderCircle),
      );
      expect(decorDecoration.color, AppColors.white.withValues(alpha: 0.08));
      expect(AppPalette.alphaWalletHeaderCircle, 0.08);
      expect(tester.getSize(decor), Size.square(AppDim.walletHeaderCircleSize));
      expect(AppDim.walletHeaderCircleSize, 200);
      final headerRect = tester.getRect(headerFinder);
      final decorRect = tester.getRect(decor);
      expect(decorRect.right, greaterThan(headerRect.right));
      expect(decorRect.top, lessThan(headerRect.top));
      final headerStack = tester.widget<Stack>(
        find.ancestor(of: decor, matching: find.byType(Stack)).first,
      );
      expect(headerStack.clipBehavior, Clip.hardEdge);

      final expected = <({String key, String label, IconData icon})>[
        (
          key: 'wallet-quick-action-income',
          label: AppStrings.income,
          icon: Icons.south_west_rounded,
        ),
        (
          key: 'wallet-quick-action-expense',
          label: AppStrings.expense,
          icon: Icons.north_east_rounded,
        ),
        (
          key: 'wallet-quick-action-transferIn',
          label: WalletStrings.transferIn,
          icon: Icons.download_rounded,
        ),
        (
          key: 'wallet-quick-action-transferOut',
          label: WalletStrings.transferOut,
          icon: Icons.upload_rounded,
        ),
      ];

      final pillWrap = find.descendant(
        of: headerFinder,
        matching: find.byType(Wrap),
      );
      expect(pillWrap, findsOneWidget);
      final pillBottom = tester.getRect(pillWrap).bottom;
      final centers = <double>[];
      Rect? firstRect;
      for (final entry in expected) {
        final buttonFinder = find.descendant(
          of: headerFinder,
          matching: find.byKey(ValueKey(entry.key)),
        );
        expect(buttonFinder, findsOneWidget);
        final button = tester.widget<AppButton>(buttonFinder);
        expect(button.type, AppButtonType.filled);
        expect(button.label, isNull);
        expect(button.onPressed, isNotNull);
        expect(button.height, AppDim.walletActionCircleSize);
        expect(button.radius, AppDim.rFull);
        expect(button.backgroundColor, AppColors.white);
        expect(button.foregroundColor, const Color(0xFF15803D));
        expect(
          button.backgroundColor,
          AppPalette.light.gradientActionBackground,
        );
        final iconFinder = find.descendant(
          of: buttonFinder,
          matching: find.byIcon(entry.icon),
        );
        expect(iconFinder, findsOneWidget);
        expect(tester.widget<Icon>(iconFinder).color, const Color(0xFF15803D));

        final rect = tester.getRect(buttonFinder);
        expect(rect.width, closeTo(AppDim.walletActionCircleSize, 0.01));
        expect(rect.height, closeTo(AppDim.walletActionCircleSize, 0.01));
        expect(rect.width, closeTo(rect.height, 0.01));
        expect(rect.width, closeTo(46, 0.01));
        expect(
          rect.top - pillBottom,
          closeTo(AppDim.walletActionsTopGap, 0.01),
        );
        expect(AppDim.walletActionsTopGap, 14);
        firstRect ??= rect;
        expect(rect.top, closeTo(firstRect.top, 0.01));
        centers.add(rect.center.dx);

        final labelFinder = find.descendant(
          of: headerFinder,
          matching: find.text(entry.label),
        );
        expect(labelFinder, findsOneWidget);
        final label = tester.widget<Text>(labelFinder);
        expect(label.style?.fontSize, 11);
        expect(label.style?.fontWeight, FontWeight.w600);
        expect(label.style?.color, AppColors.white);
        expect(
          tester.getRect(labelFinder).top,
          greaterThanOrEqualTo(rect.bottom),
        );
      }
      for (var i = 1; i < centers.length; i++) {
        expect(
          centers[i] - centers[i - 1],
          closeTo(centers[1] - centers[0], 0.01),
        );
      }
      expect(
        find.byKey(const ValueKey('pay-credit-card-button')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details zero balance disables outflow actions and shows hint',
    (tester) async {
      final wallet = await createWallet(
        name: 'Empty Bank',
        type: WalletType.bank,
        openingBalance: 0,
      );
      await createWallet(name: 'Funded Cash', openingBalance: 50000);
      await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');

      final header = find.byKey(const ValueKey('wallet-details-header'));
      Finder action(String name) => find.descendant(
        of: header,
        matching: find.byKey(ValueKey('wallet-quick-action-$name')),
      );
      final income = tester.widget<AppButton>(action('income'));
      final expense = tester.widget<AppButton>(action('expense'));
      final transferIn = tester.widget<AppButton>(action('transferIn'));
      final transferOut = tester.widget<AppButton>(action('transferOut'));

      expect(income.onPressed, isNotNull);
      expect(transferIn.onPressed, isNotNull);
      expect(expense.onPressed, isNull);
      expect(transferOut.onPressed, isNull);
      expect(
        expense.disabledBackgroundColor,
        AppPalette.light.gradientActionMutedBackground,
      );
      expect(
        expense.disabledForegroundColor,
        AppPalette.light.gradientActionDisabledForeground,
      );
      expect(
        transferOut.disabledBackgroundColor,
        AppPalette.light.gradientActionMutedBackground,
      );
      expect(
        transferOut.disabledForegroundColor,
        AppPalette.light.gradientActionDisabledForeground,
      );

      final expenseLabel = tester.widget<Text>(
        find.descendant(of: header, matching: find.text(AppStrings.expense)),
      );
      final transferInLabel = tester.widget<Text>(
        find.descendant(
          of: header,
          matching: find.text(WalletStrings.transferIn),
        ),
      );
      expect(
        expenseLabel.style?.color,
        AppPalette.light.gradientActionDisabledForeground,
      );
      expect(transferInLabel.style?.color, AppPalette.light.onGradient);

      final hint = find.byKey(const ValueKey('wallet-zero-balance-hint'));
      expect(hint, findsOneWidget);
      expect(
        find.descendant(
          of: hint,
          matching: find.text(WalletStrings.zeroBalanceHint('₹0')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: hint,
          matching: find.byIcon(Icons.info_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: hint, matching: find.byIcon(Icons.lock_rounded)),
        findsNothing,
      );

      await tester.tap(action('expense'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(TransactionFormPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details disables transfer actions when only one wallet exists',
    (tester) async {
      final wallet = await createWallet(
        name: 'Solo Cash',
        openingBalance: 100000,
      );
      await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');

      final header = find.byKey(const ValueKey('wallet-details-header'));
      Finder action(String name) => find.descendant(
        of: header,
        matching: find.byKey(ValueKey('wallet-quick-action-$name')),
      );

      expect(tester.widget<AppButton>(action('income')).onPressed, isNotNull);
      expect(tester.widget<AppButton>(action('expense')).onPressed, isNotNull);
      final transferIn = tester.widget<AppButton>(action('transferIn'));
      final transferOut = tester.widget<AppButton>(action('transferOut'));
      expect(transferIn.onPressed, isNull);
      expect(transferOut.onPressed, isNull);
      expect(
        transferIn.disabledBackgroundColor,
        AppPalette.light.gradientActionMutedBackground,
      );
      expect(
        transferOut.disabledForegroundColor,
        AppPalette.light.gradientActionDisabledForeground,
      );

      final hint = find.byKey(
        const ValueKey('wallet-transfer-unavailable-hint'),
      );
      expect(hint, findsOneWidget);
      expect(
        find.descendant(
          of: hint,
          matching: find.text(WalletStrings.onlyOneWalletTransferHint),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('wallet-zero-balance-hint')),
        findsNothing,
      );

      await tester.tap(action('transferIn'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(TransferFormPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details disables transfer actions when currency is unique',
    (tester) async {
      final inr = await createWallet(name: 'INR Cash', openingBalance: 100000);
      await createWallet(
        name: 'USD Cash',
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Paused INR',
        openingBalance: 50000,
        isActive: false,
      );

      await pumpApp(tester, initialLocation: '/wallets/${inr.id}');

      final header = find.byKey(const ValueKey('wallet-details-header'));
      Finder action(String name) => find.descendant(
        of: header,
        matching: find.byKey(ValueKey('wallet-quick-action-$name')),
      );

      expect(tester.widget<AppButton>(action('income')).onPressed, isNotNull);
      expect(tester.widget<AppButton>(action('expense')).onPressed, isNotNull);
      expect(tester.widget<AppButton>(action('transferIn')).onPressed, isNull);
      expect(tester.widget<AppButton>(action('transferOut')).onPressed, isNull);

      final hint = find.byKey(
        const ValueKey('wallet-transfer-unavailable-hint'),
      );
      expect(hint, findsOneWidget);
      expect(
        find.descendant(
          of: hint,
          matching: find.text(WalletStrings.uniqueCurrencyTransferHint('INR')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details disables transfer in when only same-currency peer is a credit card',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        openingBalance: 50000,
        creditLimit: 500000,
      );

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      final header = find.byKey(const ValueKey('wallet-details-header'));
      Finder action(String name) => find.descendant(
        of: header,
        matching: find.byKey(ValueKey('wallet-quick-action-$name')),
      );

      expect(tester.widget<AppButton>(action('transferIn')).onPressed, isNull);
      expect(
        tester.widget<AppButton>(action('transferOut')).onPressed,
        isNotNull,
      );
      final hint = find.byKey(
        const ValueKey('wallet-transfer-unavailable-hint'),
      );
      expect(hint, findsOneWidget);
      expect(
        find.descendant(
          of: hint,
          matching: find.text(WalletStrings.noTransferSourceHint('INR')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details keeps transfer in enabled for an empty wallet with a funded peer',
    (tester) async {
      final funded = await createWallet(name: 'Funded', openingBalance: 100000);
      final empty = await createWallet(name: 'Empty', openingBalance: 0);

      await pumpApp(tester, initialLocation: '/wallets/${funded.id}');
      var header = find.byKey(const ValueKey('wallet-details-header'));
      Finder action(String name) => find.descendant(
        of: header,
        matching: find.byKey(ValueKey('wallet-quick-action-$name')),
      );

      // Funded wallet cannot receive because the other wallet has no money.
      expect(tester.widget<AppButton>(action('transferIn')).onPressed, isNull);
      expect(
        tester.widget<AppButton>(action('transferOut')).onPressed,
        isNotNull,
      );
      var hint = find.byKey(const ValueKey('wallet-transfer-unavailable-hint'));
      expect(hint, findsOneWidget);
      expect(
        find.descendant(
          of: hint,
          matching: find.text(WalletStrings.noTransferSourceHint('INR')),
        ),
        findsOneWidget,
      );

      await pumpApp(tester, initialLocation: '/wallets/${empty.id}');
      header = find.byKey(const ValueKey('wallet-details-header'));

      // Empty wallet can still receive from the funded wallet.
      expect(
        tester.widget<AppButton>(action('transferIn')).onPressed,
        isNotNull,
      );
      expect(tester.widget<AppButton>(action('transferOut')).onPressed, isNull);
      expect(
        find.byKey(const ValueKey('wallet-transfer-unavailable-hint')),
        findsNothing,
      );
      final zeroHint = find.byKey(const ValueKey('wallet-zero-balance-hint'));
      expect(zeroHint, findsOneWidget);
      expect(
        find.descendant(
          of: zeroHint,
          matching: find.text(WalletStrings.zeroBalanceHint('₹0')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details inactive quick actions show full-width activate button',
    (tester) async {
      final wallet = await createWallet(
        name: 'Paused Cash',
        openingBalance: 100000,
        isActive: false,
      );
      await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');

      final headerFinder = find.byKey(const ValueKey('wallet-details-header'));
      expect(
        find.byKey(const ValueKey('wallet-quick-actions-card')),
        findsNothing,
      );
      for (final name in const [
        'income',
        'expense',
        'transferIn',
        'transferOut',
      ]) {
        expect(find.byKey(ValueKey('wallet-quick-action-$name')), findsNothing);
      }
      expect(
        find.byKey(const ValueKey('pay-credit-card-button')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('wallet-state-note')), findsNothing);
      expect(find.byKey(const ValueKey('wallet-inactive-title')), findsNothing);
      expect(find.byKey(const ValueKey('wallet-inactive-body')), findsNothing);

      final activate = find.descendant(
        of: headerFinder,
        matching: find.byKey(const ValueKey('wallet-activate-button')),
      );
      expect(activate, findsOneWidget);
      final activateButton = tester.widget<AppButton>(activate);
      expect(activateButton.label, WalletStrings.activateWallet);
      expect(activateButton.icon, Icons.power_settings_new_rounded);
      expect(activateButton.height, AppDim.walletActionButtonHeight);
      expect(activateButton.radius, AppDim.rM);
      expect(activateButton.backgroundColor, AppColors.white);
      expect(activateButton.foregroundColor, const Color(0xFF374151));
      expect(
        activateButton.foregroundColor,
        AppPalette.light.walletActivateForeground,
      );
      expect(activateButton.onPressed, isNotNull);
      final activateRect = tester.getRect(activate);
      final headerRect = tester.getRect(headerFinder);
      expect(activateRect.left, closeTo(headerRect.left + AppDim.m, 0.01));
      expect(activateRect.right, closeTo(headerRect.right - AppDim.m, 0.01));
      expect(activateRect.height, closeTo(46, 0.01));

      await tapVisible(tester, activate);
      expect(
        find.text(WalletStrings.activateWalletTitle('Paused Cash')),
        findsOneWidget,
      );
      final dialogActivate = find.descendant(
        of: find.byType(AppDialog),
        matching: find.widgetWithText(AppButton, WalletStrings.activate),
      );
      await tapVisible(tester, dialogActivate);
      expect((await wallets.getById(wallet.id))?.isActive, isTrue);
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.byKey(const ValueKey('wallet-quick-action-income')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details bank, credit, inactive and excluded states match in both themes',
    (tester) async {
      final themeCases = [
        (name: 'light', theme: AppTheme.light, palette: AppPalette.light),
        (name: 'dark', theme: AppTheme.dark, palette: AppPalette.dark),
      ];
      for (final entry in themeCases) {
        final bank = await createWallet(
          name: 'Bank ${entry.name}',
          type: WalletType.bank,
          openingBalance: 1000000,
          color: '#0EA5E9',
          includeInTotal: false,
        );
        await createWallet(
          name: 'Savings ${entry.name}',
          type: WalletType.bank,
          openingBalance: 50000,
        );
        await pumpApp(
          tester,
          initialLocation: '/wallets/${bank.id}',
          theme: entry.theme,
        );

        final bankHeader = find.byKey(const ValueKey('wallet-details-header'));
        final bankDetails = find.byKey(const ValueKey('wallet-details-card'));
        expect(
          find.descendant(
            of: bankDetails,
            matching: find.text(WalletStrings.excludedFromTotalPill),
          ),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('wallet-state-note')), findsNothing);
        final decor = find.descendant(
          of: bankHeader,
          matching: find.byKey(const ValueKey('wallet-header-decor-circle')),
        );
        expect(decor, findsOneWidget);
        expect(
          (tester.widget<Container>(decor).decoration! as BoxDecoration).color,
          AppColors.white.withValues(alpha: 0.08),
        );
        for (final action in const [
          ('income', Icons.south_west_rounded),
          ('expense', Icons.north_east_rounded),
          ('transferIn', Icons.download_rounded),
          ('transferOut', Icons.upload_rounded),
        ]) {
          final buttonFinder = find.descendant(
            of: bankHeader,
            matching: find.byKey(ValueKey('wallet-quick-action-${action.$1}')),
          );
          expect(buttonFinder, findsOneWidget);
          final button = tester.widget<AppButton>(buttonFinder);
          expect(button.backgroundColor, AppColors.white);
          expect(button.foregroundColor, const Color(0xFF0369A1));
          expect(button.radius, AppDim.rFull);
          expect(button.height, 46);
          expect(
            tester
                .widget<Icon>(
                  find.descendant(
                    of: buttonFinder,
                    matching: find.byIcon(action.$2),
                  ),
                )
                .color,
            const Color(0xFF0369A1),
          );
        }

        final food = await createCategory(
          'Food ${entry.name}',
          CategoryType.expense,
        );
        final card = await createWallet(
          name: 'Card ${entry.name}',
          type: WalletType.creditCard,
          creditLimit: 1000000,
          color: '#EF4444',
        );
        await addTransaction(
          wallet: card,
          category: food,
          type: TransactionType.expense,
          amount: 300000,
          title: 'Purchase',
        );
        await addTransfer(from: bank, to: card, amount: 100000);
        await pumpApp(
          tester,
          initialLocation: '/wallets/${card.id}',
          theme: entry.theme,
        );

        final cardHeader = find.byKey(const ValueKey('wallet-details-header'));
        final expenseFinder = find.descendant(
          of: cardHeader,
          matching: find.byKey(const ValueKey('wallet-quick-action-expense')),
        );
        final payFinder = find.descendant(
          of: cardHeader,
          matching: find.byKey(const ValueKey('pay-credit-card-button')),
        );
        expect(expenseFinder, findsOneWidget);
        expect(payFinder, findsOneWidget);
        final expense = tester.widget<AppButton>(expenseFinder);
        final pay = tester.widget<AppButton>(payFinder);
        expect(expense.backgroundColor, AppColors.white.withValues(alpha: 0.2));
        expect(expense.foregroundColor, AppColors.white);
        expect(expense.radius, AppDim.rM);
        expect(pay.backgroundColor, AppColors.white);
        expect(pay.foregroundColor, const Color(0xFFDC2626));
        expect(pay.radius, AppDim.rM);
        expect(pay.onPressed, isNotNull);
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: expenseFinder,
                  matching: find.byIcon(Icons.north_east_rounded),
                ),
              )
              .color,
          AppColors.white,
        );
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: payFinder,
                  matching: find.byIcon(Icons.payments_outlined),
                ),
              )
              .color,
          const Color(0xFFDC2626),
        );

        final summary = find.byKey(const ValueKey('financial-summary-card'));
        expect(summary, findsOneWidget);
        final inBar = find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-money-in-bar')),
        );
        final outBar = find.descendant(
          of: summary,
          matching: find.byKey(const ValueKey('financial-money-out-bar')),
        );
        expect(tester.widget<Container>(inBar).color, entry.palette.success);
        expect(tester.widget<Container>(outBar).color, entry.palette.error);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: summary,
                  matching: find.text(WalletStrings.creditCardMoneyIn),
                ),
              )
              .style
              ?.color,
          entry.palette.success,
        );
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: summary,
                  matching: find.text(WalletStrings.creditCardMoneyOut),
                ),
              )
              .style
              ?.color,
          entry.palette.error,
        );
        expect(
          find.descendant(
            of: summary,
            matching: find.byKey(const ValueKey('financial-tile-expenses')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: summary,
            matching: find.byKey(const ValueKey('financial-tile-transfers-in')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: summary,
            matching: find.byKey(const ValueKey('financial-tile-income')),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: summary,
            matching: find.byKey(
              const ValueKey('financial-tile-transfers-out'),
            ),
          ),
          findsNothing,
        );
        for (final tile in <({String key, Color color})>[
          (key: 'financial-tile-expenses', color: entry.palette.error),
          (key: 'financial-tile-transfers-in', color: entry.palette.info),
        ]) {
          final tileFinder = find.descendant(
            of: summary,
            matching: find.byKey(ValueKey(tile.key)),
          );
          final container = tester.widget<Container>(
            find
                .descendant(of: tileFinder, matching: find.byType(Container))
                .first,
          );
          expect(
            (container.decoration! as BoxDecoration).color,
            entry.palette.financialTileBackground(tile.color),
          );
          final badge = tester.widget<AppIconBadge>(
            find.descendant(
              of: tileFinder,
              matching: find.byType(AppIconBadge),
            ),
          );
          expect(badge.color, tile.color);
          expect(
            badge.background,
            tile.color.withValues(alpha: AppPalette.alphaFinancialTileIcon),
          );
        }
        expect(
          find.descendant(of: summary, matching: find.text('₹3k')),
          findsNWidgets(2),
        );
        expect(
          find.descendant(of: summary, matching: find.text('₹1k')),
          findsNWidgets(2),
        );
        expect(
          find.descendant(
            of: summary,
            matching: find.text(WalletStrings.noActivityYet),
          ),
          findsNothing,
        );

        final paused = await createWallet(
          name: 'Paused ${entry.name}',
          openingBalance: 100000,
          isActive: false,
        );
        await pumpApp(
          tester,
          initialLocation: '/wallets/${paused.id}',
          theme: entry.theme,
        );
        final pausedHeader = find.byKey(
          const ValueKey('wallet-details-header'),
        );
        final activateFinder = find.descendant(
          of: pausedHeader,
          matching: find.byKey(const ValueKey('wallet-activate-button')),
        );
        expect(activateFinder, findsOneWidget);
        final activate = tester.widget<AppButton>(activateFinder);
        expect(activate.label, WalletStrings.activateWallet);
        expect(activate.backgroundColor, AppColors.white);
        expect(activate.foregroundColor, const Color(0xFF374151));
        expect(activate.radius, AppDim.rM);
        expect(activate.height, 46);
        expect(find.byKey(const ValueKey('wallet-state-note')), findsNothing);
        for (final name in const [
          'income',
          'expense',
          'transferIn',
          'transferOut',
        ]) {
          expect(
            find.byKey(ValueKey('wallet-quick-action-$name')),
            findsNothing,
          );
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'wallet details normal quick actions navigate with locked wallets',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 50000,
      );
      await createWallet(
        name: 'USD Cash',
        openingBalance: 10000,
        currencyCode: 'USD',
      );

      await pumpApp(tester, initialLocation: '/wallets/${cash.id}');

      Future<void> expectLockedWallet(
        String selectorKey, {
        required String walletName,
        required String helperText,
      }) async {
        final selector = find.byKey(ValueKey(selectorKey));
        expect(selector, findsOneWidget);
        expect(
          find.descendant(of: selector, matching: find.text(walletName)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: selector,
            matching: find.byIcon(Icons.lock_outline_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: selector,
            matching: find.byIcon(Icons.expand_more_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(of: selector, matching: find.text(helperText)),
          findsOneWidget,
        );
        final field = tester.widget<AppSelectField>(selector);
        expect(field.enabled, isFalse);
        expect(field.onTap, isNull);
        expect(field.fillColor, AppPalette.light.mutedFieldBackground);
        final inkWell = tester.widget<InkWell>(
          find.descendant(of: selector, matching: find.byType(InkWell)).first,
        );
        expect(inkWell.onTap, isNull);
        await tester.tap(selector, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
      }

      Future<void> expectLockedType(TransactionType selected) async {
        final selector = find.byKey(
          const ValueKey('transaction-type-selector'),
        );
        expect(selector, findsOneWidget);
        final segmented = tester.widget<SegmentedButton<TransactionType>>(
          selector,
        );
        expect(segmented.selected, {selected});
        expect(segmented.onSelectionChanged, isNull);
        final opposite = selected == TransactionType.income
            ? TransactionType.expense
            : TransactionType.income;
        final oppositeLabel = opposite == TransactionType.income
            ? AppStrings.income
            : AppStrings.expense;
        await tester.tap(
          find.descendant(of: selector, matching: find.text(oppositeLabel)),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        final after = tester.widget<SegmentedButton<TransactionType>>(selector);
        expect(after.selected, {selected});
        expect(
          find.text(
            selected == TransactionType.income
                ? AppStrings.addIncome
                : AppStrings.addExpense,
          ),
          findsOneWidget,
        );
      }

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-quick-action-income')),
      );
      expect(find.byType(TransactionFormPage), findsOneWidget);
      expect(find.text(AppStrings.addIncome), findsOneWidget);
      await expectLockedWallet(
        'transaction-wallet-selector',
        walletName: 'Cash',
        helperText: FinanceStrings.walletLockedFromDetails,
      );
      expect(find.text(FinanceStrings.addNewWallet), findsNothing);
      await expectLockedType(TransactionType.income);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-quick-action-expense')),
      );
      expect(find.byType(TransactionFormPage), findsOneWidget);
      expect(find.text(AppStrings.addExpense), findsOneWidget);
      await expectLockedWallet(
        'transaction-wallet-selector',
        walletName: 'Cash',
        helperText: FinanceStrings.walletLockedFromDetails,
      );
      expect(find.text(FinanceStrings.addNewWallet), findsNothing);
      await expectLockedType(TransactionType.expense);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-quick-action-transferIn')),
      );
      expect(find.byType(TransferFormPage), findsOneWidget);
      await expectLockedWallet(
        'transfer-to-selector',
        walletName: 'Cash',
        helperText: FinanceStrings.toWalletLockedForTransfer,
      );
      final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
      expect(tester.widget<AppSelectField>(fromSelector).enabled, isTrue);
      expect(
        find.descendant(
          of: fromSelector,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, fromSelector);
      expect(find.byType(BottomSheet), findsOneWidget);
      final fromSheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: fromSheet, matching: find.text('Bank')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fromSheet, matching: find.text('USD Cash')),
        findsNothing,
      );
      expect(
        find.descendant(of: fromSheet, matching: find.text('Cash')),
        findsNothing,
      );
      await tapVisible(
        tester,
        find.descendant(of: fromSheet, matching: find.text('Bank')),
      );
      expect(
        find.descendant(of: fromSelector, matching: find.text('Bank')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transfer-to-selector')),
          matching: find.text('Cash'),
        ),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-quick-action-transferOut')),
      );
      expect(find.byType(TransferFormPage), findsOneWidget);
      await expectLockedWallet(
        'transfer-from-selector',
        walletName: 'Cash',
        helperText: FinanceStrings.fromWalletLockedForTransfer,
      );
      final toSelector = find.byKey(const ValueKey('transfer-to-selector'));
      expect(tester.widget<AppSelectField>(toSelector).enabled, isTrue);
      expect(
        find.descendant(
          of: toSelector,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, toSelector);
      expect(find.byType(BottomSheet), findsOneWidget);
      final toSheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: toSheet, matching: find.text('Bank')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: toSheet, matching: find.text('USD Cash')),
        findsNothing,
      );
      expect(
        find.descendant(of: toSheet, matching: find.text('Cash')),
        findsNothing,
      );
      await tapVisible(
        tester,
        find.descendant(of: toSheet, matching: find.text('Bank')),
      );
      expect(
        find.descendant(of: toSelector, matching: find.text('Bank')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'prefilled quick action wallets stay locked without explicit lock flags',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 50000,
      );

      await pumpApp(
        tester,
        initialLocation: '${AppRoutes.transferNew}?fromWalletId=${cash.id}',
      );
      final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
      expect(
        find.descendant(of: fromSelector, matching: find.text('Cash')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: fromSelector,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppSelectField>(fromSelector).enabled, isFalse);
      expect(tester.widget<AppSelectField>(fromSelector).onTap, isNull);
      await tester.tap(fromSelector, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      final toSelector = find.byKey(const ValueKey('transfer-to-selector'));
      expect(tester.widget<AppSelectField>(toSelector).enabled, isTrue);

      await pumpApp(
        tester,
        initialLocation:
            '${AppRoutes.transactionNew}?type=expense&walletId=${cash.id}',
      );
      final walletSelector = find.byKey(
        const ValueKey('transaction-wallet-selector'),
      );
      expect(
        find.descendant(of: walletSelector, matching: find.text('Cash')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: walletSelector,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppSelectField>(walletSelector).enabled, isFalse);
      final typeSelector = tester.widget<SegmentedButton<TransactionType>>(
        find.byKey(const ValueKey('transaction-type-selector')),
      );
      expect(typeSelector.selected, {TransactionType.expense});
      expect(typeSelector.onSelectionChanged, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details edit locks currency/type with history and saves',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final food = await createCategory('Food', CategoryType.expense);
      final tx = await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 5000,
        title: 'Lunch',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      await tapVisible(tester, walletTile('Cash'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-edit-button')),
      );

      expect(find.text(WalletStrings.currencyLockedByHistory), findsOneWidget);
      expect(find.text(WalletStrings.typeLockedByHistory), findsOneWidget);

      await enterField(tester, WalletStrings.walletName, 'Cash Updated');
      await enterField(tester, WalletStrings.openingBalance, '1500');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.text('Cash Updated'), findsWidgets);
      final stored = await wallets.getById(cash.id);
      expect(stored?.name, 'Cash Updated');
      expect(stored?.openingBalance, 150000);
      expect(stored?.currencyCode, 'INR');

      // Historical transaction is untouched.
      final storedTx = await transactions.getById(tx.id);
      expect(storedTx?.amount, 5000);
      expect(storedTx?.title, 'Lunch');
      expect(storedTx?.currencyCode, 'INR');
    },
  );

  testWidgets(
    'transaction wallet picker hides inactive and quick-add selects new wallet',
    (tester) async {
      await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Archived',
        openingBalance: 5000,
        isActive: false,
      );
      await createCategory('Food', CategoryType.expense);

      await pumpApp(tester);
      await openFromLauncher(tester, '/transactions/new?type=expense');

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transaction-wallet-selector')),
          matching: find.text(FinanceStrings.selectWallet),
        ),
        findsOneWidget,
      );
      expect(find.text('Cash'), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transaction-wallet-selector')),
      );

      expect(find.text(FinanceStrings.selectWallet), findsWidgets);
      expect(find.text('Archived'), findsNothing);
      // The transaction picker keeps its flat list without transfer cues.
      expect(
        find.byKey(const ValueKey('wallet-picker-currency-INR')),
        findsNothing,
      );
      expect(
        find.text(FinanceStrings.pickerClearsWallet(FinanceStrings.fromWallet)),
        findsNothing,
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-picker-add-button')),
      );

      expect(find.byType(WalletFormPage), findsOneWidget);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsNothing,
      );
      await enterField(tester, WalletStrings.walletName, 'Travel');
      await enterField(tester, WalletStrings.openingBalance, '250');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.text('Travel'), findsOneWidget);

      await enterField(tester, AppStrings.title, 'Taxi');
      await enterField(tester, AppStrings.amount, '12.50');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transaction-category-selector')),
      );
      await tapVisible(tester, find.text('Food').last);
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Travel',
      );
      final storedTx = (await transactions.getAll()).single;
      expect(storedTx.walletId, created.id);
      expect(storedTx.amount, 1250);
      expect((await wallets.getBalance(created.id))?.balance, 23750);

      // Reopen the form: no wallet is auto-selected.
      await openFromLauncher(tester, '/transactions/new?type=expense');
      expect(find.text('Travel'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transaction-wallet-selector')),
          matching: find.text(FinanceStrings.selectWallet),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'transaction category picker searches and quick-adds categories',
    (tester) async {
      await createWallet(name: 'Cash', openingBalance: 100000);
      await createCategory('Food', CategoryType.expense);
      await createCategory('Transport', CategoryType.expense);

      await pumpApp(tester);
      await openFromLauncher(tester, '/transactions/new?type=expense');

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transaction-category-selector')),
      );
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(CategoryStrings.selectCategory),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-picker-search')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-picker-add-button')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Food')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Transport')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('category-picker-search')),
        'trans',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sheet, matching: find.text('Transport')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Food')),
        findsNothing,
      );

      await tapVisible(tester, find.byIcon(Icons.close_rounded));
      await tapVisible(
        tester,
        find.descendant(of: sheet, matching: find.text('Food')),
      );
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transaction-category-selector')),
          matching: find.text('Food'),
        ),
        findsOneWidget,
      );

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transaction-category-selector')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-picker-add-button')),
      );
      expect(
        find.byKey(const ValueKey('category-form-dialog')),
        findsOneWidget,
      );
      expect(find.text(CategoryStrings.addExpenseCategory), findsOneWidget);
      await enterField(tester, CategoryStrings.categoryName, 'Pets');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-save-button')),
      );

      expect(find.byType(Dialog), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transaction-category-selector')),
          matching: find.text('Pets'),
        ),
        findsOneWidget,
      );
      final stored = await categories.getAll(type: CategoryType.expense);
      expect(stored.any((category) => category.name == 'Pets'), isTrue);
    },
  );

  testWidgets(
    'transaction form requires a category before selecting a subcategory',
    (tester) async {
      await createWallet(name: 'Cash', openingBalance: 100000);
      final food = await createCategory('Food', CategoryType.expense);
      final groceries = await categories.create(
        Category(
          name: 'Groceries',
          type: CategoryType.expense,
          parentId: food.id,
        ),
      );

      await pumpApp(tester);
      await openFromLauncher(tester, '/transactions/new?type=expense');

      final categorySelector = find.byKey(
        const ValueKey('transaction-category-selector'),
      );
      final subcategorySelector = find.byKey(
        const ValueKey('transaction-subcategory-selector'),
      );

      expect(
        tester.widget<AppDropdownField<String>>(subcategorySelector).enabled,
        isFalse,
      );
      expect(
        find.descendant(
          of: subcategorySelector,
          matching: find.text(CategoryStrings.selectCategoryFirst),
        ),
        findsOneWidget,
      );

      await tapVisible(tester, categorySelector);
      final categorySheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: categorySheet, matching: find.text('Food')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('category-picker-option-${groceries.id}')),
        findsNothing,
      );
      await tapVisible(
        tester,
        find.descendant(of: categorySheet, matching: find.text('Food')),
      );

      expect(
        tester.widget<AppDropdownField<String>>(subcategorySelector).enabled,
        isTrue,
      );
      await tapVisible(tester, subcategorySelector);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Food'), findsOneWidget);
      await tapVisible(tester, find.text('Groceries'));
      expect(
        find.descendant(
          of: subcategorySelector,
          matching: find.text('Groceries'),
        ),
        findsOneWidget,
      );

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transaction-wallet-selector')),
      );
      await tapVisible(tester, find.text('Cash').last);
      await enterField(tester, AppStrings.title, 'Weekly groceries');
      await enterField(tester, AppStrings.amount, '25');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      final stored = (await transactions.getAll()).single;
      expect(stored.categoryId, groceries.id);
    },
  );

  testWidgets('transaction picker keeps the sole selected wallet selectable', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 100000);
    await createCategory('Food', CategoryType.expense);

    await pumpApp(tester);
    await openFromLauncher(tester, '/transactions/new?type=expense');

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-wallet-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-wallet-selector')),
    );
    final sheet = find.byType(BottomSheet);
    final cashInSheet = find.descendant(of: sheet, matching: find.text('Cash'));
    expect(cashInSheet, findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );

    await tapVisible(tester, cashInSheet);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Cash'), findsWidgets);
  });

  testWidgets('transfer form lists eligible wallet currencies and saves', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 50000,
    );
    await createWallet(
      name: 'USD Wallet',
      openingBalance: 1000,
      currencyCode: 'USD',
    );

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    expect(find.textContaining('Cash ·'), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    expect(find.byKey(const ValueKey('wallet-picker-search')), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget); // only the from selector behind
    expect(find.text('Bank'), findsOneWidget);
    expect(find.text('USD Wallet'), findsOneWidget);
    await tapVisible(tester, find.text('Bank').last);
    expect(find.textContaining('Bank ·'), findsOneWidget);

    await enterField(tester, AppStrings.amount, '10');
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = (await transfers.getAll()).single;
    expect(stored.fromWalletId, cash.id);
    expect(stored.toWalletId, bank.id);
    expect(stored.amount, 1000);
    expect((await wallets.getBalance(cash.id))?.balance, 99000);
    expect((await wallets.getBalance(bank.id))?.balance, 51000);
  });

  testWidgets('transfer form explains when no active wallets exist', (
    tester,
  ) async {
    await createWallet(name: 'Archived', isActive: false);

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    final banner = find.byKey(const ValueKey('transfer-availability-banner'));
    expect(banner, findsOneWidget);
    expect(
      find.descendant(
        of: banner,
        matching: find.text(FinanceStrings.noActiveWallets),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('transfer form explains that one active wallet cannot transfer', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 100000);

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    final banner = find.byKey(const ValueKey('transfer-availability-banner'));
    expect(banner, findsOneWidget);
    expect(
      find.descendant(
        of: banner,
        matching: find.text(TransferStrings.onlyOneWalletForTransfer),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('transfer form explains when all active currencies are unique', (
    tester,
  ) async {
    await createWallet(name: 'Rupee Cash', openingBalance: 100000);
    await createWallet(
      name: 'Dollar Bank',
      type: WalletType.bank,
      openingBalance: 50000,
      currencyCode: 'USD',
    );
    await createWallet(
      name: 'Euro Cash',
      openingBalance: 20000,
      currencyCode: 'EUR',
    );

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    final banner = find.byKey(const ValueKey('transfer-availability-banner'));
    expect(banner, findsOneWidget);
    expect(
      find.descendant(
        of: banner,
        matching: find.text(TransferStrings.uniqueCurrenciesForTransfer),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'transfer form explains when same-currency wallets have no money to send',
    (tester) async {
      await createWallet(name: 'Empty Cash', openingBalance: 0);
      await createWallet(name: 'Empty Bank', type: WalletType.bank);

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      final banner = find.byKey(const ValueKey('transfer-availability-banner'));
      expect(banner, findsOneWidget);
      expect(
        find.descendant(
          of: banner,
          matching: find.text(TransferStrings.noTransferSource),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transfer form allows a zero-outstanding card as an overpayment destination',
    (tester) async {
      await createWallet(name: 'Funded', openingBalance: 50000);
      await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        openingBalance: 0,
        creditLimit: 200000,
      );

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      expect(
        find.byKey(const ValueKey('transfer-availability-banner')),
        findsNothing,
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      await tapVisible(tester, find.text('Funded').last);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      final cardTile = find.ancestor(
        of: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Card'),
        ),
        matching: find.byType(WalletOptionTile),
      );
      expect(tester.widget<WalletOptionTile>(cardTile).enabled, isTrue);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Card'),
        ),
      );
      await enterField(tester, AppStrings.amount, '100');
      expect(
        find.byKey(const ValueKey('transfer-overpayment-warning')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transfer form hides availability banner when a valid pair exists',
    (tester) async {
      await createWallet(name: 'Funded', openingBalance: 100000);
      await createWallet(name: 'Empty', openingBalance: 0);

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      expect(
        find.byKey(const ValueKey('transfer-availability-banner')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transfer From picker shows zero balance wallets as unselectable',
    (tester) async {
      await createWallet(name: 'Empty', openingBalance: 0);
      await createWallet(name: 'Funded', openingBalance: 10000);

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
      await tapVisible(tester, fromSelector);
      final sheet = find.byType(BottomSheet);
      Finder inSheet(String text) =>
          find.descendant(of: sheet, matching: find.text(text));

      expect(inSheet('Empty'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wallet-picker-unavailable-section')),
        findsOneWidget,
      );
      expect(inSheet(FinanceStrings.noBalance.toUpperCase()), findsOneWidget);
      final emptyTile = find.ancestor(
        of: inSheet('Empty'),
        matching: find.byType(WalletOptionTile),
      );
      expect(tester.widget<WalletOptionTile>(emptyTile).enabled, isFalse);

      await tester.tap(inSheet('Empty'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.descendant(of: fromSelector, matching: find.text('Empty')),
        findsNothing,
      );

      await tapVisible(tester, inSheet('Funded'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(of: fromSelector, matching: find.text('Funded')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'transfer picker searches and To-first flow filters compatible wallets',
    (tester) async {
      final usdBank = await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      final usdCash = await createWallet(
        name: 'Dollar Cash',
        openingBalance: 20000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Card',
        type: WalletType.creditCard,
        creditLimit: 100000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Archived Dollar',
        openingBalance: 5000,
        currencyCode: 'USD',
        isActive: false,
      );
      await createWallet(name: 'Rupee Cash', openingBalance: 10000);

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      // Add New Wallet lives inside the picker sheet only, not under the fields.
      expect(find.text(FinanceStrings.addNewWallet), findsNothing);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );

      // Select To first while neither side has a selection.
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      expect(
        find.byKey(const ValueKey('wallet-picker-search')),
        findsOneWidget,
      );
      final pickerSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
      expect(
        pickerSheet.shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
        ),
      );
      expect(find.byKey(const ValueKey('wallet-picker-close')), findsNothing);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
        findsOneWidget,
      );
      expect(inSheet('Rupee Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Card'), findsOneWidget);
      expect(inSheet('Archived Dollar'), findsNothing);
      expect(
        find.byKey(const ValueKey('wallet-picker-unavailable-section')),
        findsNothing,
      );
      final dollarCardTile = find.ancestor(
        of: inSheet('Dollar Card'),
        matching: find.byType(WalletOptionTile),
      );
      expect(tester.widget<WalletOptionTile>(dollarCardTile).enabled, isTrue);

      await tester.enterText(
        find.byKey(const ValueKey('wallet-picker-search')),
        'dollar',
      );
      await tester.pumpAndSettle();
      expect(inSheet('Rupee Cash'), findsNothing);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Dollar Card'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('wallet-picker-search')),
        'not a wallet',
      );
      await tester.pumpAndSettle();
      expect(find.text(FinanceStrings.noWalletsFound), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('wallet-picker-search')),
        '',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, inSheet('Dollar Bank'));
      expect(find.text('Dollar Bank'), findsOneWidget);

      // From now lists all eligible active non-card wallets across currencies,
      // excluding only the selected To wallet.
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet('Dollar Card'), findsNothing);
      expect(inSheet('Rupee Cash'), findsOneWidget);
      expect(inSheet('Archived Dollar'), findsNothing);
      await tapVisible(tester, inSheet('Dollar Cash'));

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, usdCash.id);
      expect(stored.toWalletId, usdBank.id);
      expect(stored.currencyCode, 'USD');
      expect(stored.amount, 1000);
    },
  );

  testWidgets('transfer changes both fields after both are selected', (
    tester,
  ) async {
    final cash = await createWallet(
      name: 'Cash',
      openingBalance: 20000,
      currencyCode: 'USD',
    );
    await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 50000,
      currencyCode: 'USD',
    );
    final savings = await createWallet(
      name: 'Savings',
      type: WalletType.savings,
      openingBalance: 30000,
      currencyCode: 'USD',
    );

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );
    final fromField = find.byKey(const ValueKey('transfer-from-selector'));
    final toField = find.byKey(const ValueKey('transfer-to-selector'));

    await tapVisible(tester, fromField);
    await tapVisible(tester, inSheet('Cash'));
    await tapVisible(tester, toField);
    await tapVisible(tester, inSheet('Bank'));
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);

    // Change From Cash -> Savings; To must remain Bank.
    await tapVisible(tester, fromField);
    expect(find.byKey(const ValueKey('wallet-picker-search')), findsOneWidget);
    expect(inSheet('Cash'), findsOneWidget);
    expect(inSheet('Savings'), findsOneWidget);
    expect(inSheet('Bank'), findsNothing);
    await tapVisible(tester, inSheet('Savings'));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);

    // Change To Bank -> Cash; From must remain Savings.
    await tapVisible(tester, toField);
    expect(find.byKey(const ValueKey('wallet-picker-search')), findsOneWidget);
    expect(inSheet('Bank'), findsOneWidget);
    expect(inSheet('Cash'), findsOneWidget);
    expect(inSheet('Savings'), findsNothing);
    await tapVisible(tester, inSheet('Cash'));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);

    await enterField(tester, AppStrings.amount, '10');
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
    final stored = (await transfers.getAll()).single;
    expect(stored.fromWalletId, savings.id);
    expect(stored.toWalletId, cash.id);
    expect(stored.currencyCode, 'USD');
  });

  testWidgets('transfer fields stay editable after both wallets are selected', (
    tester,
  ) async {
    final usdCash = await createWallet(
      name: 'Dollar Cash',
      openingBalance: 20000,
      currencyCode: 'USD',
    );
    final usdBank = await createWallet(
      name: 'Dollar Bank',
      type: WalletType.bank,
      openingBalance: 50000,
      currencyCode: 'USD',
    );
    final usdWallet = await createWallet(
      name: 'Dollar Wallet',
      openingBalance: 30000,
      currencyCode: 'USD',
    );
    await createWallet(
      name: 'Dollar Savings',
      type: WalletType.savings,
      openingBalance: 40000,
      currencyCode: 'USD',
    );
    await createWallet(name: 'Rupee Cash', openingBalance: 10000);

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    await tapVisible(tester, inSheet('Dollar Cash'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    await tapVisible(tester, inSheet('Dollar Bank'));
    expect(find.text('Dollar Cash'), findsOneWidget);
    expect(find.text('Dollar Bank'), findsOneWidget);

    // Changing From after both are selected lists alternatives across
    // currencies while excluding the selected To wallet.
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    expect(find.byKey(const ValueKey('wallet-picker-search')), findsOneWidget);
    expect(inSheet('Rupee Cash'), findsOneWidget);
    expect(inSheet('Dollar Bank'), findsNothing);
    expect(inSheet('Dollar Cash'), findsOneWidget);
    expect(inSheet('Dollar Wallet'), findsOneWidget);
    expect(inSheet('Dollar Savings'), findsOneWidget);
    await tapVisible(tester, inSheet('Dollar Wallet'));
    expect(find.text('Dollar Wallet'), findsOneWidget);
    expect(find.text('Dollar Bank'), findsOneWidget);

    // Changing To after both are selected lists alternatives across currencies
    // while excluding the selected From wallet.
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    expect(inSheet('Dollar Wallet'), findsNothing);
    expect(inSheet('Rupee Cash'), findsOneWidget);
    expect(inSheet('Dollar Cash'), findsOneWidget);
    expect(inSheet('Dollar Bank'), findsOneWidget);
    expect(inSheet('Dollar Savings'), findsOneWidget);
    await tapVisible(tester, inSheet('Dollar Cash'));
    expect(find.text('Dollar Wallet'), findsOneWidget);
    expect(find.text('Dollar Cash'), findsOneWidget);

    await enterField(tester, AppStrings.amount, '10');
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
    final stored = (await transfers.getAll()).single;
    expect(stored.fromWalletId, usdWallet.id);
    expect(stored.toWalletId, usdCash.id);
    expect(stored.fromWalletId, isNot(usdBank.id));
    expect(stored.toWalletId, isNot(usdBank.id));
    expect(stored.currencyCode, 'USD');
  });

  testWidgets('wallet picker title and tiles match wallet sheets', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 10000);
    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    final sheet = find.byType(BottomSheet);
    final sheetRect = tester.getRect(sheet);

    final title = find.descendant(
      of: sheet,
      matching: find.text(FinanceStrings.fromWallet),
    );
    expect(title, findsOneWidget);
    expect(tester.widget<Text>(title).textAlign, TextAlign.start);
    expect(
      tester.getRect(title).left,
      lessThan(sheetRect.left + sheetRect.width / 2),
    );

    final tile = find.ancestor(
      of: find.descendant(of: sheet, matching: find.text('Cash')),
      matching: find.byType(AppCard),
    );
    expect(tester.getRect(title).left, closeTo(tester.getRect(tile).left, 1));
    final card = tester.widget<AppCard>(tile);
    expect(card.color, AppPalette.light.surfaceVariant);
    expect(
      card.border,
      Border.all(color: AppPalette.light.border, width: AppDim.borderWidth),
    );
    expect(card.boxShadow, isEmpty);

    // Picker tiles use vertical padding equal to 75% of horizontal padding.
    expect(
      find.descendant(
        of: tile,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Padding &&
              widget.padding ==
                  EdgeInsets.symmetric(
                    horizontal: AppDim.m,
                    vertical: AppDim.m * 0.75,
                  ),
        ),
      ),
      findsOneWidget,
    );

    final iconFinder = find.descendant(
      of: tile,
      matching: find.byType(WalletIconBadge),
    );
    final icon = tester.getRect(iconFinder);
    final titleRect = tester.getRect(
      find.descendant(of: tile, matching: find.text('Cash')),
    );
    final subtitleRect = tester.getRect(
      find.descendant(
        of: tile,
        matching: find.text(
          FinanceStrings.walletMeta(WalletType.cash.label, 'INR'),
        ),
      ),
    );
    expect(
      (icon.height - (subtitleRect.bottom - titleRect.top)).abs(),
      lessThan(1),
    );
    expect(subtitleRect.top - titleRect.bottom, lessThanOrEqualTo(0.5));

    // Icon backgrounds use the stronger badge tint in light theme.
    final iconContainer = tester.widget<Container>(
      find.descendant(of: iconFinder, matching: find.byType(Container)).first,
    );
    expect(
      (iconContainer.decoration! as BoxDecoration).color,
      AppPalette.light.badgeTint(walletColorFor(cash)),
    );
    expect(
      (iconContainer.decoration! as BoxDecoration).color,
      isNot(AppPalette.light.tint(walletColorFor(cash))),
    );
  });

  testWidgets(
    'transfer selected wallet field matches icon height and compact padding',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 10000);
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));

      // Empty selectors keep the default field padding.
      expect(tester.widget<AppSelectField>(fromField).contentPadding, isNull);
      expect(tester.widget<AppSelectField>(toField).contentPadding, isNull);

      await tapVisible(tester, fromField);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Cash'),
        ),
      );

      expect(
        tester.widget<AppSelectField>(fromField).contentPadding,
        EdgeInsets.symmetric(horizontal: AppDim.m, vertical: AppDim.m),
      );
      expect(tester.widget<AppSelectField>(toField).contentPadding, isNull);

      final iconFinder = find.descendant(
        of: fromField,
        matching: find.byType(WalletIconBadge),
      );
      final iconRect = tester.getRect(iconFinder);
      final nameRect = tester.getRect(
        find.descendant(of: fromField, matching: find.text('Cash')),
      );
      final subtitleRect = tester.getRect(
        find.descendant(
          of: fromField,
          matching: find.text(
            FinanceStrings.walletSelectorSubtitle(
              type: WalletType.cash.label,
              amount: formatWalletAmount(cash, 10000),
              outstanding: false,
            ),
          ),
        ),
      );
      expect(iconRect.height, greaterThan(AppDim.largeIconSize));
      expect(
        (iconRect.height - (subtitleRect.bottom - nameRect.top)).abs(),
        lessThan(1),
      );
      expect(subtitleRect.top - nameRect.bottom, lessThanOrEqualTo(0.5));

      final iconContainer = tester.widget<Container>(
        find.descendant(of: iconFinder, matching: find.byType(Container)).first,
      );
      expect(
        (iconContainer.decoration! as BoxDecoration).color,
        AppPalette.light.badgeTint(walletColorFor(cash)),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transfer picker keeps selected wallet with no compatible alternatives',
    (tester) async {
      await createWallet(
        name: 'Dollar One',
        openingBalance: 10000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Two',
        openingBalance: 10000,
        currencyCode: 'USD',
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
      final toSelector = find.byKey(const ValueKey('transfer-to-selector'));

      await tapVisible(tester, fromSelector);
      await tapVisible(tester, inSheet('Dollar One'));
      await tapVisible(tester, toSelector);
      await tapVisible(tester, inSheet('Dollar Two'));

      // From keeps its selected wallet visible, excludes the opposite wallet,
      // and explains why no alternative is listed.
      await tapVisible(tester, fromSelector);
      expect(inSheet(FinanceStrings.noCompatibleAlternatives), findsOneWidget);
      expect(inSheet('Dollar One'), findsOneWidget);
      expect(inSheet('Dollar Two'), findsNothing);
      final selectedFromTile = find.ancestor(
        of: inSheet('Dollar One'),
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(
          of: selectedFromTile,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
        findsOneWidget,
      );

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      // To behaves the same way with the opposite wallet excluded.
      await tapVisible(tester, toSelector);
      expect(inSheet(FinanceStrings.noCompatibleAlternatives), findsOneWidget);
      expect(inSheet('Dollar Two'), findsOneWidget);
      expect(inSheet('Dollar One'), findsNothing);
      final selectedToTile = find.ancestor(
        of: inSheet('Dollar Two'),
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(
          of: selectedToTile,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
      );
      expect(find.byType(WalletFormPage), findsOneWidget);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsOneWidget,
      );
      expect(find.text(FinanceStrings.currencyLockedForTransfer), findsNothing);
    },
  );

  testWidgets(
    'transfer changes selection and adds wallet with two compatible wallets',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 20000,
        currencyCode: 'USD',
      );
      final dollarBank = await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Euro Cash',
        openingBalance: 10000,
        currencyCode: 'EUR',
      );

      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);
      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));

      // With two compatible wallets, reopen From before To is selected and
      // switch to the other compatible wallet.
      await tapVisible(tester, fromField);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Euro Cash'), findsOneWidget);
      await tapVisible(tester, inSheet('Dollar Cash'));

      await tapVisible(tester, fromField);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      await tapVisible(tester, inSheet('Dollar Bank'));
      expect(find.text('Dollar Bank'), findsOneWidget);

      // Once To is selected too, each picker shows its own selected wallet,
      // excludes the opposite wallet, and still offers the EUR wallet as a
      // cross-currency alternative.
      await tapVisible(tester, toField);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Euro Cash'), findsOneWidget);
      await tapVisible(tester, inSheet('Dollar Cash'));

      await tapVisible(tester, fromField);
      expect(inSheet(FinanceStrings.noCompatibleAlternatives), findsNothing);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsNothing);
      expect(inSheet('Euro Cash'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tapVisible(tester, toField);
      expect(inSheet(FinanceStrings.noCompatibleAlternatives), findsNothing);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet('Euro Cash'), findsOneWidget);

      // Add New Wallet from the To picker creates a USD wallet, selects it as
      // To, and keeps the already selected USD Bank as From.
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
      );
      expect(find.byType(WalletFormPage), findsOneWidget);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsOneWidget,
      );
      expect(find.text(FinanceStrings.currencyLockedForTransfer), findsNothing);
      await enterField(tester, WalletStrings.walletName, 'Dollar New');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Dollar Bank'), findsOneWidget);
      expect(find.text('Dollar New'), findsOneWidget);

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Dollar New',
      );
      expect(created.currencyCode, 'USD');
      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, dollarBank.id);
      expect(stored.toWalletId, created.id);
      expect(stored.currencyCode, 'USD');
    },
  );

  testWidgets(
    'transfer add wallet from From picker selects created wallet and keeps To',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 20000,
        currencyCode: 'USD',
      );
      final dollarBank = await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);
      await tapVisible(tester, inSheet('Dollar Bank'));

      await tapVisible(tester, fromField);
      expect(inSheet(FinanceStrings.noCompatibleAlternatives), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
      );

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(WalletFormPage), findsOneWidget);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsOneWidget,
      );
      expect(find.text(FinanceStrings.currencyLockedForTransfer), findsNothing);

      await enterField(tester, WalletStrings.walletName, 'Dollar Savings');
      await enterField(tester, WalletStrings.openingBalance, '100');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Dollar Savings'), findsOneWidget);
      expect(find.text('Dollar Bank'), findsOneWidget);

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Dollar Savings',
      );
      expect(created.currencyCode, 'USD');
      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, created.id);
      expect(stored.toWalletId, dollarBank.id);
      expect(stored.currencyCode, 'USD');
    },
  );

  testWidgets(
    'transfer picker search hides opposite wallet and finds any currency',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 20000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Savings',
        type: WalletType.savings,
        openingBalance: 30000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Euro Cash',
        openingBalance: 10000,
        currencyCode: 'EUR',
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));
      final search = find.byKey(const ValueKey('wallet-picker-search'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);
      expect(inSheet('Dollar Cash'), findsNothing);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Dollar Savings'), findsOneWidget);
      expect(inSheet('Euro Cash'), findsOneWidget);
      await tapVisible(tester, inSheet('Dollar Bank'));

      // Changing From keeps the selected wallet searchable and selectable.
      await tapVisible(tester, fromField);
      await tester.enterText(search, 'dollar cash');
      await tester.pumpAndSettle();
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      final selectedTile = find.ancestor(
        of: inSheet('Dollar Cash'),
        matching: find.byType(AppCard),
      );
      final selectedCard = tester.widget<AppCard>(selectedTile);
      expect(selectedCard.color, AppPalette.light.surface);
      expect(selectedCard.color, isNot(AppPalette.light.surfaceVariant));
      expect(
        selectedCard.border,
        Border.all(
          color: AppPalette.light.primaryText,
          width: AppDim.emphasisBorderWidth,
        ),
      );
      expect(selectedCard.boxShadow, isNotEmpty);
      final checkIcon = find.descendant(
        of: selectedTile,
        matching: find.byIcon(Icons.check_circle_rounded),
      );
      expect(checkIcon, findsOneWidget);
      expect(
        tester.widget<Icon>(checkIcon).color,
        AppPalette.light.primaryText,
      );

      // The opposite To wallet is excluded even when searched by name.
      await tester.enterText(search, 'bank');
      await tester.pumpAndSettle();
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet(FinanceStrings.noWalletsFound), findsOneWidget);

      // A different-currency wallet is searchable because users can switch
      // currencies from the picker.
      await tester.enterText(search, 'euro');
      await tester.pumpAndSettle();
      expect(inSheet('Euro Cash'), findsOneWidget);
      expect(inSheet(FinanceStrings.noWalletsFound), findsNothing);

      // A same-currency alternative is searchable and selectable.
      await tester.enterText(search, 'savings');
      await tester.pumpAndSettle();
      expect(inSheet('Dollar Savings'), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsNothing);
      expect(inSheet('Dollar Bank'), findsNothing);
      await tapVisible(tester, inSheet('Dollar Savings'));

      expect(find.text('Dollar Savings'), findsOneWidget);
      expect(find.text('Dollar Bank'), findsOneWidget);
    },
  );

  testWidgets('selected wallet picker card omits glow in dark theme', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 10000);
    await pumpApp(tester, theme: AppTheme.dark);
    await openFromLauncher(tester, AppRoutes.transferNew);

    Finder inSheet(String text) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(text),
    );
    final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
    await tapVisible(tester, fromSelector);
    await tapVisible(tester, inSheet('Cash'));
    await tapVisible(tester, fromSelector);

    final selectedTile = find.ancestor(
      of: inSheet('Cash'),
      matching: find.byType(AppCard),
    );
    final selectedCard = tester.widget<AppCard>(selectedTile);
    expect(selectedCard.color, AppPalette.dark.surface);
    expect(
      selectedCard.border,
      Border.all(
        color: AppPalette.dark.primaryText,
        width: AppDim.emphasisBorderWidth,
      ),
    );
    expect(selectedCard.boxShadow, isEmpty);
  });

  testWidgets(
    'transfer picker groups currencies with selection cues and search headers',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 20000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Euro Cash',
        openingBalance: 10000,
        currencyCode: 'EUR',
      );
      await createWallet(name: 'Rupee Cash', openingBalance: 30000);
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));
      final search = find.byKey(const ValueKey('wallet-picker-search'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);

      final usdHeader = find.byKey(
        const ValueKey('wallet-picker-currency-USD'),
      );
      final eurHeader = find.byKey(
        const ValueKey('wallet-picker-currency-EUR'),
      );
      final inrHeader = find.byKey(
        const ValueKey('wallet-picker-currency-INR'),
      );
      expect(usdHeader, findsOneWidget);
      expect(eurHeader, findsOneWidget);
      expect(inrHeader, findsOneWidget);

      // Search-to-first-section spacing matches the spacing between sections.
      final searchRect = tester.getRect(search);
      final usdLabel = find.descendant(
        of: usdHeader,
        matching: find.text('USD'),
      );
      final eurLabel = find.descendant(
        of: eurHeader,
        matching: find.text('EUR'),
      );
      final usdTile = find.ancestor(
        of: inSheet('Dollar Bank'),
        matching: find.byType(AppCard),
      );
      final searchToFirstSection =
          tester.getRect(usdLabel).top - searchRect.bottom;
      final firstSectionToNext =
          tester.getRect(eurLabel).top - tester.getRect(usdTile).bottom;
      expect(searchToFirstSection, closeTo(AppDim.s * 2, 0.5));
      expect(firstSectionToNext, closeTo(searchToFirstSection, 0.5));

      // The reference (From) currency is listed first and marked as matching.
      expect(
        tester.getTopLeft(usdHeader).dy,
        lessThan(tester.getTopLeft(eurHeader).dy),
      );
      expect(
        tester.getTopLeft(usdHeader).dy,
        lessThan(tester.getTopLeft(inrHeader).dy),
      );
      expect(
        find.descendant(
          of: usdHeader,
          matching: find.text(
            FinanceStrings.pickerMatchesWallet(FinanceStrings.fromWallet),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: eurHeader,
          matching: find.text(
            FinanceStrings.pickerClearsWallet(FinanceStrings.fromWallet),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: eurHeader,
          matching: find.byIcon(Icons.swap_horiz_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: inrHeader,
          matching: find.text(
            FinanceStrings.pickerClearsWallet(FinanceStrings.fromWallet),
          ),
        ),
        findsOneWidget,
      );

      // Searching across currencies keeps the matching currency header/cue.
      await tester.enterText(search, 'euro');
      await tester.pumpAndSettle();
      expect(inSheet('Euro Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet('Rupee Cash'), findsNothing);
      expect(usdHeader, findsNothing);
      expect(eurHeader, findsOneWidget);
      expect(
        find.descendant(
          of: eurHeader,
          matching: find.text(
            FinanceStrings.pickerClearsWallet(FinanceStrings.fromWallet),
          ),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'transfer From currency switch clears To and allows compatible replacement',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      final inrSavings = await createWallet(
        name: 'Rupee Savings',
        type: WalletType.savings,
        openingBalance: 80000,
      );
      final inrCash = await createWallet(
        name: 'Rupee Cash',
        openingBalance: 40000,
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);
      await tapVisible(tester, inSheet('Dollar Bank'));
      expect(find.text('Dollar Cash'), findsOneWidget);
      expect(find.text('Dollar Bank'), findsOneWidget);

      // Opening From shows the selected wallet and wallets of every currency,
      // excluding only the selected To wallet.
      await tapVisible(tester, fromField);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet('Rupee Savings'), findsOneWidget);
      expect(inSheet('Rupee Cash'), findsOneWidget);
      final selectedTile = find.ancestor(
        of: inSheet('Dollar Cash'),
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(
          of: selectedTile,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );

      // Switching From to INR clears the incompatible USD To wallet.
      await tapVisible(tester, inSheet('Rupee Savings'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Rupee Savings'), findsOneWidget);
      expect(find.text('Dollar Bank'), findsNothing);
      expect(
        find.text(TransferStrings.transferToClearedCurrencyMismatch),
        findsOneWidget,
      );

      // To can now select a compatible INR replacement while continuing to
      // exclude the selected From wallet.
      await tapVisible(tester, toField);
      expect(inSheet('Rupee Savings'), findsNothing);
      expect(inSheet('Rupee Cash'), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsOneWidget);
      await tapVisible(tester, inSheet('Rupee Cash'));
      expect(
        find.text(TransferStrings.transferToClearedCurrencyMismatch),
        findsNothing,
      );
      expect(find.text('Rupee Savings'), findsOneWidget);
      expect(find.text('Rupee Cash'), findsOneWidget);

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, inrSavings.id);
      expect(stored.toWalletId, inrCash.id);
      expect(stored.currencyCode, 'INR');
      expect(stored.amount, 1000);
    },
  );

  testWidgets(
    'transfer To currency switch clears From and supports multiple changes',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      final inrSavings = await createWallet(
        name: 'Rupee Savings',
        type: WalletType.savings,
        openingBalance: 80000,
      );
      final inrBank = await createWallet(
        name: 'Rupee Bank',
        type: WalletType.bank,
        openingBalance: 60000,
      );
      await createWallet(
        name: 'Euro Cash',
        openingBalance: 70000,
        currencyCode: 'EUR',
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);
      await tapVisible(tester, inSheet('Dollar Bank'));

      // Switching To from USD to INR clears the incompatible USD From wallet.
      await tapVisible(tester, toField);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      expect(inSheet('Dollar Cash'), findsNothing);
      expect(inSheet('Rupee Savings'), findsOneWidget);
      await tapVisible(tester, inSheet('Rupee Savings'));
      expect(find.text('Rupee Savings'), findsOneWidget);
      expect(find.text('Dollar Cash'), findsNothing);
      expect(
        find.text(TransferStrings.transferFromClearedCurrencyMismatch),
        findsOneWidget,
      );

      // Switching From to EUR clears the incompatible INR To wallet.
      await tapVisible(tester, fromField);
      expect(inSheet('Rupee Savings'), findsNothing);
      expect(inSheet('Euro Cash'), findsOneWidget);
      expect(inSheet('Rupee Bank'), findsOneWidget);
      await tapVisible(tester, inSheet('Euro Cash'));
      expect(find.text('Euro Cash'), findsOneWidget);
      expect(find.text('Rupee Savings'), findsNothing);
      expect(
        find.text(TransferStrings.transferToClearedCurrencyMismatch),
        findsOneWidget,
      );
      expect(
        find.text(TransferStrings.transferFromClearedCurrencyMismatch),
        findsNothing,
      );

      // Switching To back to INR clears From again.
      await tapVisible(tester, toField);
      expect(inSheet('Euro Cash'), findsNothing);
      expect(inSheet('Rupee Savings'), findsOneWidget);
      await tapVisible(tester, inSheet('Rupee Savings'));
      expect(find.text('Rupee Savings'), findsOneWidget);
      expect(find.text('Euro Cash'), findsNothing);
      expect(
        find.text(TransferStrings.transferFromClearedCurrencyMismatch),
        findsOneWidget,
      );

      // Selecting a same-currency From preserves To and allows saving.
      await tapVisible(tester, fromField);
      expect(inSheet('Rupee Savings'), findsNothing);
      expect(inSheet('Rupee Bank'), findsOneWidget);
      await tapVisible(tester, inSheet('Rupee Bank'));
      expect(find.text('Rupee Bank'), findsOneWidget);
      expect(find.text('Rupee Savings'), findsOneWidget);
      expect(
        find.text(TransferStrings.transferFromClearedCurrencyMismatch),
        findsNothing,
      );

      // The opposite wallet remains excluded and the selection is still shown.
      await tapVisible(tester, fromField);
      expect(inSheet('Rupee Savings'), findsNothing);
      expect(inSheet('Rupee Bank'), findsOneWidget);
      final selectedFromTile = find.ancestor(
        of: inSheet('Rupee Bank'),
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(
          of: selectedFromTile,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, inrBank.id);
      expect(stored.toWalletId, inrSavings.id);
      expect(stored.currencyCode, 'INR');
      expect(stored.amount, 1000);
    },
  );

  testWidgets(
    'transfer clearing notice offers choose action and undo restores selection',
    (tester) async {
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 50000,
        currencyCode: 'USD',
      );
      await createWallet(name: 'Rupee Cash', openingBalance: 80000);
      await createWallet(
        name: 'Rupee Savings',
        type: WalletType.savings,
        openingBalance: 60000,
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      final fromField = find.byKey(const ValueKey('transfer-from-selector'));
      final toField = find.byKey(const ValueKey('transfer-to-selector'));
      final chooseButton = find.byKey(
        const ValueKey('transfer-currency-choose-button'),
      );
      final undoButton = find.byKey(
        const ValueKey('transfer-currency-undo-button'),
      );

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Dollar Cash'));
      await tapVisible(tester, toField);
      await tapVisible(tester, inSheet('Dollar Bank'));

      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Rupee Cash'));
      expect(
        find.text(TransferStrings.transferToClearedCurrencyMismatch),
        findsOneWidget,
      );
      expect(chooseButton, findsOneWidget);
      expect(undoButton, findsOneWidget);
      expect(
        find.descendant(
          of: chooseButton,
          matching: find.text(
            FinanceStrings.chooseWallet(FinanceStrings.toWallet),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transfer-currency-notice')),
          matching: find.byIcon(Icons.info_outline_rounded),
        ),
        findsOneWidget,
      );

      // Undo restores the previous compatible pair and dismisses the notice.
      await tapVisible(tester, undoButton);
      expect(
        find.byKey(const ValueKey('transfer-currency-notice')),
        findsNothing,
      );
      expect(find.text('Dollar Cash'), findsOneWidget);
      expect(find.text('Dollar Bank'), findsOneWidget);
      expect(find.text('Rupee Cash'), findsNothing);

      // Switching currency again exposes a one-tap picker for the cleared side.
      await tapVisible(tester, fromField);
      await tapVisible(tester, inSheet('Rupee Cash'));
      await tapVisible(tester, chooseButton);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(inSheet('Rupee Cash'), findsNothing);
      expect(inSheet('Rupee Savings'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsOneWidget);
      await tapVisible(tester, inSheet('Rupee Savings'));
      expect(
        find.byKey(const ValueKey('transfer-currency-notice')),
        findsNothing,
      );
      expect(find.text('Rupee Cash'), findsOneWidget);
      expect(find.text('Rupee Savings'), findsOneWidget);
    },
  );

  testWidgets('wallet picker stays above the keyboard and clips the list', (
    tester,
  ) async {
    for (var i = 0; i < 8; i++) {
      await createWallet(name: 'Wallet $i', openingBalance: 100000);
    }
    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    const keyboardTop = 640.0 - 280.0;
    final search = find.byKey(const ValueKey('wallet-picker-search'));
    final add = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byKey(const ValueKey('wallet-picker-add-button')),
    );
    expect(search, findsOneWidget);
    expect(tester.getRect(search).top, greaterThanOrEqualTo(0));
    expect(tester.getRect(search).bottom, lessThanOrEqualTo(keyboardTop));
    expect(tester.getRect(add).bottom, lessThanOrEqualTo(keyboardTop));

    await tester.enterText(search, 'Wallet');
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(ListView),
        )
        .first;
    await tester.drag(list, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final listRect = tester.getRect(list);
    final searchRect = tester.getRect(search);
    expect(listRect.top, greaterThanOrEqualTo(searchRect.bottom));
    expect(listRect.bottom, lessThanOrEqualTo(keyboardTop));
  });

  testWidgets('transfer form clears incompatible preselected wallet', (
    tester,
  ) async {
    final inr = await createWallet(name: 'Rupee Cash', openingBalance: 100000);
    final usd = await createWallet(
      name: 'Dollar Cash',
      openingBalance: 100000,
      currencyCode: 'USD',
    );

    await pumpApp(
      tester,
      initialLocation:
          '${AppRoutes.transferNew}?fromWalletId=${inr.id}&toWalletId=${usd.id}',
    );
    await tester.pumpAndSettle();

    expect(find.text('Rupee Cash'), findsOneWidget);
    expect(find.text('Dollar Cash'), findsNothing);
    expect(
      find.text(TransferStrings.transferToClearedCurrencyMismatch),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('transfer-currency-notice')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('transfer-to-selector')),
        matching: find.byIcon(Icons.error_outline_rounded),
      ),
      findsNothing,
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Dollar Cash')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Rupee Cash')),
      findsNothing,
    );
  });

  testWidgets(
    'transfer add wallet prefills compatible currency and selects the new wallet',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Euro Wallet',
        openingBalance: 50000,
        currencyCode: 'EUR',
      );
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Cash'),
        ),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      final sheetAdd = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byKey(const ValueKey('wallet-picker-add-button')),
      );
      expect(sheetAdd, findsOneWidget);
      await tapVisible(tester, sheetAdd);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(WalletFormPage), findsOneWidget);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsOneWidget,
      );
      expect(find.text(FinanceStrings.currencyLockedForTransfer), findsNothing);
      final inr = Currency.fromCode('INR');
      expect(
        find.text(CurrencyStrings.currencyCodeName(inr.code, inr.name)),
        findsOneWidget,
      );

      await enterField(tester, WalletStrings.walletName, 'Travel Wallet');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Travel Wallet'), findsOneWidget);
      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Travel Wallet',
      );
      expect(created.currencyCode, 'INR');
      expect(created.isActive, isTrue);
      expect(
        (walletCubit.state as WalletLoaded).walletById(created.id),
        isNotNull,
      );

      await enterField(tester, AppStrings.amount, '10');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));
      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, cash.id);
      expect(stored.toWalletId, created.id);
      expect(stored.amount, 1000);
    },
  );

  testWidgets(
    'transfer add wallet without opposite selection allows any currency',
    (tester) async {
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
      );

      expect(find.byType(WalletFormPage), findsOneWidget);
      expect(find.text(FinanceStrings.currencyLockedForTransfer), findsNothing);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      await tapVisible(tester, currencyField);

      final dialog = find.byType(CurrencyPickerDialog);
      expect(dialog, findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        'USD',
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dialog, matching: find.text('USD')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(CurrencyStrings.applyCurrency('USD')));
      await tester.pumpAndSettle();

      final usd = Currency.fromCode('USD');
      expect(
        find.text(CurrencyStrings.currencyCodeName(usd.code, usd.name)),
        findsOneWidget,
      );
      await enterField(tester, WalletStrings.walletName, 'Dollar Wallet');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.text('Dollar Wallet'), findsOneWidget);
      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Dollar Wallet',
      );
      expect(created.currencyCode, 'USD');
    },
  );

  testWidgets(
    'transfer add wallet with changed currency clears opposite and can undo',
    (tester) async {
      await createWallet(name: 'Rupee Cash', openingBalance: 100000);
      await pumpApp(tester);
      await openFromLauncher(tester, AppRoutes.transferNew);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Rupee Cash'),
        ),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byKey(const ValueKey('wallet-picker-add-button')),
        ),
      );

      expect(find.byType(WalletFormPage), findsOneWidget);
      final currencyField = find.byType(AppSelectField);
      expect(tester.widget<AppSelectField>(currencyField).enabled, isTrue);
      expect(
        find.text(FinanceStrings.currencyPrefilledForTransfer),
        findsOneWidget,
      );
      await tapVisible(tester, currencyField);
      final dialog = find.byType(CurrencyPickerDialog);
      expect(dialog, findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        'USD',
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('currency-picker-search')),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dialog, matching: find.text('USD')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(CurrencyStrings.applyCurrency('USD')));
      await tester.pumpAndSettle();

      final usd = Currency.fromCode('USD');
      expect(
        find.text(CurrencyStrings.currencyCodeName(usd.code, usd.name)),
        findsOneWidget,
      );
      await enterField(tester, WalletStrings.walletName, 'Dollar New');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.text('Dollar New'), findsOneWidget);
      expect(find.text('Rupee Cash'), findsNothing);
      expect(
        find.text(TransferStrings.transferFromClearedCurrencyMismatch),
        findsOneWidget,
      );
      final created = (await wallets.getAll()).firstWhere(
        (wallet) => wallet.name == 'Dollar New',
      );
      expect(created.currencyCode, 'USD');

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-currency-undo-button')),
      );
      expect(
        find.byKey(const ValueKey('transfer-currency-notice')),
        findsNothing,
      );
      expect(find.text('Rupee Cash'), findsOneWidget);
      expect(find.text('Dollar New'), findsNothing);
    },
  );

  testWidgets('rapid duplicate transfer submissions record one transfer', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 0,
    );

    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.transferNew);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-from-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transfer-to-selector')),
    );
    await tapVisible(tester, find.text('Bank').last);
    await enterField(tester, AppStrings.amount, '100');

    final save = find.widgetWithText(AppButton, AppStrings.save);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(await transfers.getAll(), hasLength(1));
    expect((await wallets.getBalance(cash.id))?.balance, 90000);
    expect((await wallets.getBalance(bank.id))?.balance, 10000);
  });

  testWidgets(
    'credit card details show limit/available credit and payment flow validates',
    (tester) async {
      final bank = await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      await createWallet(
        name: 'Dollar Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
        currencyCode: 'USD',
      );
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        description: 'Payment card note',
      );
      final category = await createCategory('Shopping', CategoryType.expense);
      await addTransaction(
        wallet: card,
        category: category,
        type: TransactionType.expense,
        amount: 300000,
        title: 'Laptop',
      );

      await pumpApp(tester, initialLocation: '/wallets/${card.id}');

      final detailsCard = find.byKey(const ValueKey('wallet-details-card'));
      expect(find.text(FinanceStrings.outstanding), findsOneWidget);
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹3k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('Available')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹7k')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(WalletStrings.openingBalance),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹0')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: detailsCard,
          matching: find.text(FinanceStrings.limit),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('₹10k')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: detailsCard, matching: find.text('30% used')),
        findsOneWidget,
      );
      expect(find.text(FinanceStrings.creditLimit), findsNothing);
      expect(find.text(FinanceStrings.availableCredit), findsNothing);
      final detailsProgress = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: find.byType(WalletDetailsPage),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(detailsProgress.value, closeTo(0.3, 0.001));
      expect(detailsProgress.color, AppPalette.light.successBar);
      expect(detailsProgress.minHeight, AppDim.walletDetailBarHeight);
      final usedLabel = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-details-card')),
          matching: find.text('30% used'),
        ),
      );
      expect(usedLabel.style?.color, AppPalette.light.success);

      final openingStat = find.byKey(
        const ValueKey('wallet-opening-balance-stat'),
      );
      final limitStat = find.byKey(const ValueKey('wallet-limit-stat'));
      final openingLabel = find.descendant(
        of: openingStat,
        matching: find.text(WalletStrings.openingBalance),
      );
      final openingValue = find.descendant(
        of: openingStat,
        matching: find.text('₹0'),
      );
      final limitLabel = find.descendant(
        of: limitStat,
        matching: find.text(FinanceStrings.limit),
      );
      final limitValue = find.descendant(
        of: limitStat,
        matching: find.text('₹10k'),
      );
      final openingLabelRect = tester.getRect(openingLabel);
      final openingValueRect = tester.getRect(openingValue);
      final limitLabelRect = tester.getRect(limitLabel);
      final limitValueRect = tester.getRect(limitValue);
      expect(openingLabelRect.right, lessThan(openingValueRect.left));
      expect(limitLabelRect.right, lessThan(limitValueRect.left));
      expect(openingLabelRect.top, closeTo(limitLabelRect.top, 0.01));
      expect(openingValueRect.top, closeTo(limitValueRect.top, 0.01));

      final openingStatRect = tester.getRect(openingStat);
      final limitStatRect = tester.getRect(limitStat);
      final cardRect = tester.getRect(detailsCard);
      expect(openingStatRect.left, closeTo(cardRect.left + AppDim.m, 0.01));
      expect(limitStatRect.right, closeTo(cardRect.right - AppDim.m, 0.01));
      expect(openingStatRect.right, lessThan(limitStatRect.left));

      final progressRect = tester.getRect(
        find.descendant(
          of: detailsCard,
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(
        openingStatRect.top - progressRect.bottom,
        closeTo(AppDim.m, 0.01),
      );
      final noteBoxRect = tester.getRect(
        find.byKey(const ValueKey('wallet-description-box')),
      );
      expect(noteBoxRect.top - openingStatRect.bottom, closeTo(AppDim.m, 0.01));

      final payButton = find.byKey(const ValueKey('pay-credit-card-button'));
      expect(payButton, findsOneWidget);

      await tapVisible(tester, payButton);
      expect(find.text(FinanceStrings.creditCardPayment), findsWidgets);
      expect(find.text(FinanceStrings.creditCardPurchase), findsNothing);

      final toSelector = find.byKey(const ValueKey('transfer-to-selector'));
      expect(
        find.descendant(of: toSelector, matching: find.text('Card')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: toSelector,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: toSelector,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: toSelector,
          matching: find.text("Paying this card's bill"),
        ),
        findsOneWidget,
      );
      final lockedSelector = tester.widget<AppSelectField>(toSelector);
      expect(lockedSelector.fillColor, AppPalette.light.mutedFieldBackground);
      expect(lockedSelector.fillColor, isNot(AppPalette.light.surfaceVariant));
      expect(lockedSelector.helperStyle?.fontSize, AppTextStyle.xxs.fontSize);
      expect(lockedSelector.helperStyle?.color, AppPalette.light.textSecondary);
      final lockedDecorator = tester.widget<InputDecorator>(
        find.descendant(of: toSelector, matching: find.byType(InputDecorator)),
      );
      expect(
        lockedDecorator.decoration.fillColor,
        AppPalette.light.mutedFieldBackground,
      );
      final helperText = tester.widget<Text>(
        find.descendant(
          of: toSelector,
          matching: find.text("Paying this card's bill"),
        ),
      );
      expect(helperText.style?.fontSize, AppTextStyle.xxs.fontSize);
      expect(helperText.style?.color, AppPalette.light.textSecondary);
      final lockedCardName = tester.widget<Text>(
        find.descendant(of: toSelector, matching: find.text('Card')),
      );
      expect(lockedCardName.style?.color, AppPalette.light.textPrimary);
      final toInkWell = tester.widget<InkWell>(
        find.descendant(of: toSelector, matching: find.byType(InkWell)).first,
      );
      expect(toInkWell.onTap, isNull);
      await tester.tap(toSelector, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      expect(inSheet('Bank'), findsOneWidget);
      expect(inSheet('Dollar Bank'), findsNothing);
      expect(inSheet('Card'), findsNothing);
      await tapVisible(tester, inSheet('Bank'));
      expect(
        find.descendant(of: toSelector, matching: find.text('Card')),
        findsOneWidget,
      );
      await enterField(tester, AppStrings.amount, '4000');
      expect(
        find.byKey(const ValueKey('transfer-overpayment-warning')),
        findsOneWidget,
      );
      expect(
        find.text(TransferStrings.paymentExceedsOverpaymentWarning),
        findsOneWidget,
      );
      expect(
        find.text(TransferStrings.paymentExceedsOutstanding),
        findsNothing,
      );
      expect(await transfers.getAll(), isEmpty);

      await enterField(tester, AppStrings.amount, '1000');
      expect(
        find.byKey(const ValueKey('transfer-overpayment-warning')),
        findsNothing,
      );
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      final stored = (await transfers.getAll()).single;
      expect(stored.fromWalletId, bank.id);
      expect(stored.toWalletId, card.id);
      expect(stored.amount, 100000);
      expect((await wallets.getBalance(bank.id))?.balance, 900000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 200000);
      expect((await wallets.getBalance(card.id))?.availableCredit, 800000);
    },
  );

  testWidgets(
    'wallet details credit card quick actions show expense and pay bill with locks',
    (tester) async {
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        openingBalance: 300000,
        creditLimit: 1000000,
        color: '#EF4444',
      );

      await pumpApp(tester, initialLocation: '/wallets/${card.id}');

      final headerFinder = find.byKey(const ValueKey('wallet-details-header'));
      expect(
        find.byKey(const ValueKey('wallet-quick-actions-card')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.text(AppStrings.expense),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.text(WalletStrings.payBill),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.text(AppStrings.income),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.text(WalletStrings.transferIn),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: headerFinder,
          matching: find.text(WalletStrings.transferOut),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-quick-action-income')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-quick-action-transferIn')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('wallet-quick-action-transferOut')),
        findsNothing,
      );

      final expense = find.descendant(
        of: headerFinder,
        matching: find.byKey(const ValueKey('wallet-quick-action-expense')),
      );
      final pay = find.descendant(
        of: headerFinder,
        matching: find.byKey(const ValueKey('pay-credit-card-button')),
      );
      expect(expense, findsOneWidget);
      expect(pay, findsOneWidget);
      final expenseButton = tester.widget<AppButton>(expense);
      final payButton = tester.widget<AppButton>(pay);
      expect(expenseButton.label, AppStrings.expense);
      expect(expenseButton.icon, Icons.north_east_rounded);
      expect(expenseButton.height, AppDim.walletActionButtonHeight);
      expect(expenseButton.onPressed, isNotNull);
      expect(expenseButton.foregroundColor, AppColors.white);
      expect(
        expenseButton.backgroundColor,
        AppColors.white.withValues(alpha: 0.2),
      );
      expect(
        expenseButton.backgroundColor,
        AppPalette.light.gradientActionMutedBackground,
      );
      expect(expenseButton.radius, AppDim.rM);
      expect(payButton.label, WalletStrings.payBill);
      expect(payButton.icon, Icons.payments_outlined);
      expect(payButton.height, AppDim.walletActionButtonHeight);
      expect(payButton.onPressed, isNotNull);
      expect(payButton.foregroundColor, const Color(0xFFDC2626));
      expect(payButton.backgroundColor, AppColors.white);
      expect(payButton.radius, AppDim.rM);
      final expenseIcon = tester.widget<Icon>(
        find.descendant(
          of: expense,
          matching: find.byIcon(Icons.north_east_rounded),
        ),
      );
      final payIcon = tester.widget<Icon>(
        find.descendant(
          of: pay,
          matching: find.byIcon(Icons.payments_outlined),
        ),
      );
      expect(expenseIcon.color, AppColors.white);
      expect(payIcon.color, const Color(0xFFDC2626));
      final expenseRect = tester.getRect(expense);
      final payRect = tester.getRect(pay);
      expect(expenseRect.top, closeTo(payRect.top, 0.01));
      expect(expenseRect.height, closeTo(46, 0.01));
      expect(payRect.height, closeTo(46, 0.01));
      expect(expenseRect.width, closeTo(payRect.width, 0.01));
      expect(payRect.left - expenseRect.right, closeTo(AppDim.s, 0.01));
      expect(expenseRect.right, lessThan(payRect.left));
      expect(expenseRect.width, greaterThan(expenseRect.height));

      await tapVisible(tester, expense);
      expect(find.byType(TransactionFormPage), findsOneWidget);
      expect(find.text(AppStrings.addExpense), findsOneWidget);
      final selector = find.byKey(
        const ValueKey('transaction-wallet-selector'),
      );
      expect(
        find.descendant(of: selector, matching: find.text('Card')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: selector,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      final field = tester.widget<AppSelectField>(selector);
      expect(field.enabled, isFalse);
      expect(field.onTap, isNull);
      expect(field.fillColor, AppPalette.light.mutedFieldBackground);
      expect(find.text(FinanceStrings.walletLockedFromDetails), findsOneWidget);
      expect(find.text(FinanceStrings.addNewWallet), findsNothing);
      final typeSelector = tester.widget<SegmentedButton<TransactionType>>(
        find.byKey(const ValueKey('transaction-type-selector')),
      );
      expect(typeSelector.selected, {TransactionType.expense});
      expect(typeSelector.onSelectionChanged, isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapVisible(tester, pay);
      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(find.text(FinanceStrings.creditCardPayment), findsWidgets);
      final toSelector = find.byKey(const ValueKey('transfer-to-selector'));
      expect(
        find.descendant(of: toSelector, matching: find.text('Card')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: toSelector,
          matching: find.byIcon(Icons.lock_outline_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: toSelector,
          matching: find.text(FinanceStrings.toWalletLockedForPayment),
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppSelectField>(toSelector).enabled, isFalse);
      final fromSelector = find.byKey(const ValueKey('transfer-from-selector'));
      expect(tester.widget<AppSelectField>(fromSelector).enabled, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wallet details credit card allows pay bill without outstanding for overpayment',
    (tester) async {
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final card = await createWallet(
        name: 'Empty Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        color: '#EF4444',
      );
      await pumpApp(tester, initialLocation: '/wallets/${card.id}');

      final expense = find.byKey(const ValueKey('wallet-quick-action-expense'));
      final pay = find.byKey(const ValueKey('pay-credit-card-button'));
      final expenseButton = tester.widget<AppButton>(expense);
      final payButton = tester.widget<AppButton>(pay);
      expect(expenseButton.onPressed, isNotNull);
      expect(payButton.onPressed, isNotNull);
      expect(payButton.label, WalletStrings.payBill);
      expect(payButton.foregroundColor, const Color(0xFFDC2626));
      expect(payButton.backgroundColor, AppColors.white);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: pay,
                matching: find.byIcon(Icons.payments_outlined),
              ),
            )
            .color,
        const Color(0xFFDC2626),
      );
      await tapVisible(tester, pay);
      expect(find.byType(TransferFormPage), findsOneWidget);
      await enterField(tester, AppStrings.amount, '100');
      expect(
        find.byKey(const ValueKey('transfer-overpayment-warning')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'transfer flow hides card sources and syncs wallet, overview and history tabs',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 5000000,
      );
      final category = await createCategory('Shopping', CategoryType.expense);
      await addTransaction(
        wallet: card,
        category: category,
        type: TransactionType.expense,
        amount: 300000,
        title: 'Laptop',
      );

      await pumpApp(tester, initialLocation: AppRoutes.home);
      await tester.tap(find.byTooltip(AppStrings.wallets));
      await tester.pumpAndSettle();
      expect(walletTile('Cash'), findsOneWidget);
      expect(find.text('Card'), findsOneWidget);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-transfer-button')),
      );

      // Credit cards cannot be selected as a transfer source.
      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-from-selector')),
      );
      expect(find.text('Card'), findsNothing);
      await tapVisible(tester, find.text('Cash').last);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('transfer-to-selector')),
      );
      expect(find.text('Card'), findsOneWidget);
      await tapVisible(tester, find.text('Card').last);

      await enterField(tester, AppStrings.amount, '1000');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect((await transfers.getAll()).length, 1);
      expect((await wallets.getBalance(cash.id))?.balance, 900000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 200000);
      // Wallet list refreshed through the shared cubit.
      expect(find.textContaining('9k'), findsWidgets);
      expect(find.textContaining('2k'), findsWidgets);

      await tester.tap(find.byTooltip(AppStrings.overview));
      await tester.pumpAndSettle();
      expect(find.text(FinanceStrings.myWallet), findsOneWidget);
      expect(find.textContaining('9k'), findsWidgets);
      expect(find.textContaining(FinanceStrings.outstanding), findsWidgets);

      await tester.tap(find.byTooltip(AppStrings.transactions));
      await tester.pumpAndSettle();
      expect(find.text('Credit card payment: Cash → Card'), findsOneWidget);
      expect(find.textContaining('Credit card payment ·'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);
      // The card payment is shown as a transfer, not an expense.
      expect(find.textContaining('Shopping ·'), findsOneWidget);

      await tapVisible(tester, find.text('Credit card payment: Cash → Card'));
      final paymentDialog = find.byKey(
        const ValueKey('transfer-details-dialog'),
      );
      expect(paymentDialog, findsOneWidget);
      expect(find.text(FinanceStrings.creditCardPayment), findsWidgets);

      await tapVisible(
        tester,
        find.descendant(
          of: paymentDialog,
          matching: find.widgetWithText(AppButton, AppStrings.delete),
        ),
      );
      expect(find.text(TransferStrings.deleteTransferTitle), findsOneWidget);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(AppDialog),
          matching: find.widgetWithText(AppButton, AppStrings.delete),
        ),
      );

      expect(find.text('Credit card payment: Cash → Card'), findsNothing);
      expect(find.text('Laptop'), findsOneWidget);
      expect(await transfers.getAll(), isEmpty);
      expect(await transfers.getAll(includeDeleted: true), hasLength(1));
      expect((await wallets.getBalance(cash.id))?.balance, 1000000);
      expect((await wallets.getBalance(card.id))?.liabilityBalance, 300000);

      await tester.tap(find.byTooltip(AppStrings.overview));
      await tester.pumpAndSettle();
      expect(find.textContaining('10k'), findsWidgets);
      expect(find.textContaining('3k'), findsWidgets);
    },
  );

  testWidgets('overview shows wallet summary and refreshes after expense', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    await createWallet(
      name: 'Card',
      type: WalletType.creditCard,
      openingBalance: 50000,
      creditLimit: 1000000,
      currencyCode: 'USD',
    );
    await createCategory('Food', CategoryType.expense);

    await pumpApp(tester, initialLocation: '/overview');

    expect(find.text(FinanceStrings.myWallet), findsOneWidget);
    expect(find.textContaining('10k'), findsWidgets);
    expect(find.text('Cash'), findsNothing);
    expect(find.text(WalletStrings.walletsActive), findsOneWidget);
    expect(find.text(WalletStrings.walletActivityCount(2, 2)), findsOneWidget);
    expect(find.text(FinanceStrings.outstanding.toUpperCase()), findsNothing);
    expect(find.text('USD'), findsNothing);

    await tapVisible(tester, find.text(AppStrings.addExpense));
    await enterField(tester, AppStrings.title, 'Groceries');
    await enterField(tester, AppStrings.amount, '50');
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-wallet-selector')),
    );
    await tapVisible(tester, find.text('Cash').last);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-category-selector')),
    );
    await tapVisible(tester, find.text('Food').last);
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final balance = await wallets.getBalance(cash.id);
    expect(find.text(FinanceStrings.myWallet), findsOneWidget);
    expect(find.textContaining('9.95k'), findsWidgets);
    expect(balance?.balance, 995000);
  });

  testWidgets(
    'overview credit summary calculates utilization from stored balances',
    (tester) async {
      await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        openingBalance: 6000000,
        creditLimit: 5000000,
      );

      await pumpApp(tester, initialLocation: '/overview');

      final summaryCard = find.byType(WalletSummaryCard);
      expect(
        find.descendant(of: summaryCard, matching: find.text('120% used')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(FinanceStrings.overLimit),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('-₹10k')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text('Outstanding ₹60k'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('Limit ₹50k')),
        findsOneWidget,
      );
      final progress = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: summaryCard,
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(progress.value, 1.0);
      expect(progress.color, AppPalette.light.creditDanger);
    },
  );

  testWidgets(
    'overview shows only selected currency without wallet or currency lists',
    (tester) async {
      await createWallet(name: 'INR Cash', openingBalance: 1000000);
      await createWallet(
        name: 'USD Cash',
        openingBalance: 100000,
        currencyCode: 'USD',
      );

      await pumpApp(tester, initialLocation: '/overview');
      expect(find.byType(OverviewPage), findsOneWidget);
      expect(find.byType(WalletSummaryCard), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wallet-all-currencies-button')),
        findsNothing,
      );
      expect(find.text(FinanceStrings.myWallet), findsOneWidget);
      expect(find.text('₹10k'), findsWidgets);
      expect(find.text('INR Cash'), findsNothing);
      expect(find.text('USD Cash'), findsNothing);
      expect(find.text('USD'), findsNothing);
      expect(find.text('View All'), findsNothing);
    },
  );

  testWidgets('overview places transfer and currency selector in the card', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 100000);

    await pumpApp(tester, initialLocation: '/overview');

    final card = find.byType(WalletSummaryCard);
    final cardRect = tester.getRect(card);
    final currency = find.byKey(const ValueKey('wallet-currencies-button'));
    final transfer = find.byKey(const ValueKey('wallet-transfer-button'));
    expect(find.descendant(of: card, matching: currency), findsOneWidget);
    expect(find.descendant(of: card, matching: transfer), findsOneWidget);

    final currencyRect = tester.getRect(currency);
    final transferRect = tester.getRect(transfer);
    expect(currencyRect.top, greaterThanOrEqualTo(cardRect.top));
    expect(currencyRect.bottom, lessThanOrEqualTo(cardRect.bottom));
    expect(transferRect.top, greaterThanOrEqualTo(cardRect.top));
    expect(transferRect.bottom, lessThanOrEqualTo(cardRect.bottom));
    expect(transferRect.left, greaterThan(currencyRect.right));
    expect(transferRect.top, closeTo(currencyRect.top, 1));
  });

  testWidgets('tapping overview wallet card opens the wallet tab', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 100000);

    await pumpApp(tester, initialLocation: AppRoutes.home);

    expect(
      tester.widget<AppBottomNav>(find.byType(AppBottomNav)).currentIndex,
      0,
    );

    final overviewCard = find.descendant(
      of: find.byType(OverviewPage),
      matching: find.byType(WalletSummaryCard),
    );
    expect(overviewCard.hitTestable(), findsOneWidget);

    await tester.tap(overviewCard.hitTestable());
    await tester.pumpAndSettle();

    expect(
      tester.widget<AppBottomNav>(find.byType(AppBottomNav)).currentIndex,
      3,
    );
    expect(
      find.byKey(const ValueKey('wallet-transfer-button')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets(
    'wallet tab shows the currency trigger and opens available dialog',
    (tester) async {
      await createWallet(name: 'INR Cash', openingBalance: 1000000);
      await createWallet(
        name: 'USD Cash',
        openingBalance: 100000,
        currencyCode: 'USD',
      );
      await createWallet(
        name: 'EUR Cash',
        openingBalance: 200000,
        currencyCode: 'EUR',
      );
      await createWallet(
        name: 'GBP Cash',
        openingBalance: 300000,
        currencyCode: 'GBP',
      );
      await createWallet(
        name: 'JPY Cash',
        openingBalance: 400000,
        currencyCode: 'JPY',
      );
      await createWallet(
        name: 'AUD Cash',
        openingBalance: 500000,
        currencyCode: 'AUD',
      );
      // Zero balance currencies are still available while a wallet uses them.
      await createWallet(name: 'CHF Empty', currencyCode: 'CHF');

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      final summaryCard = find.byType(WalletSummaryCard);
      final trigger = find.byKey(const ValueKey('wallet-currencies-button'));
      final inr = Currency.fromCode('INR');
      final inrAmount = formatMinorUnits(1000000, inr);

      expect(summaryCard, findsOneWidget);
      expect(trigger, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: trigger),
        findsNothing,
      );
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(of: summaryCard, matching: trigger),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('INR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('USD')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(CurrencyStrings.currencyAll),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text(inrAmount)),
        findsNWidgets(2),
      );

      // The footer selector shows the default currency and its balance.
      expect(
        find.descendant(of: trigger, matching: find.text('INR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trigger, matching: find.text(inrAmount)),
        findsOneWidget,
      );
      final triggerRect = tester.getRect(trigger);
      expect(
        tester.widget<InkWell>(trigger).borderRadius,
        BorderRadius.circular(AppDim.rM),
      );
      final triggerInk = tester.widget<Ink>(
        find.descendant(of: trigger, matching: find.byType(Ink)),
      );
      expect(
        (triggerInk.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(AppDim.rM),
      );
      expect(
        triggerRect.height,
        greaterThanOrEqualTo(AppDim.mediumButtonHeight),
      );
      expect(
        triggerRect.right,
        lessThanOrEqualTo(tester.view.physicalSize.width),
      );

      await tester.tap(trigger);
      await tester.pumpAndSettle();

      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      expect(find.byType(CurrencyPickerDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(WalletStrings.yourCurrencies),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(WalletStrings.tapToSetDefaultCurrency),
        ),
        findsOneWidget,
      );
      // The dialog close button matches the filter overlay close button.
      final closeTooltip = find.descendant(
        of: dialog,
        matching: find.byTooltip(AppStrings.close),
      );
      expect(closeTooltip, findsOneWidget);
      final closeBadge = tester.widget<AppIconBadge>(
        find.ancestor(of: closeTooltip, matching: find.byType(AppIconBadge)),
      );
      expect(closeBadge.size, AppDim.smallIconButtonSize);
      expect(closeBadge.iconSize, AppDim.mediumIconSize);
      expect(closeBadge.circle, isTrue);
      expect(
        tester.getSize(closeTooltip),
        Size.square(AppDim.smallIconButtonSize),
      );
      expect(
        find.byKey(const ValueKey('currency-picker-search')),
        findsNothing,
      );
      expect(
        find.descendant(of: dialog, matching: find.byType(AppButton)),
        findsNothing,
      );
      expect(find.text(CurrencyStrings.currencyPopular), findsNothing);
      expect(find.text(CurrencyStrings.currencyAll), findsNothing);

      const balances = <String, int>{
        'INR': 1000000,
        'USD': 100000,
        'EUR': 200000,
        'GBP': 300000,
        'JPY': 400000,
        'AUD': 500000,
        'CHF': 0,
      };
      for (final entry in balances.entries) {
        final currency = Currency.fromCode(entry.key);
        expect(
          find.descendant(of: dialog, matching: find.text(entry.key)),
          findsWidgets,
        );
        expect(
          find.descendant(
            of: dialog,
            matching: find.text(formatMinorUnits(entry.value, currency)),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: dialog, matching: find.text('AED')),
        findsNothing,
      );

      // The selected tile uses the app primary tint and a primary dot mark,
      // not a check icon.
      final selectedTile = find.byKey(
        const ValueKey('wallet-currency-option-INR'),
      );
      final usdTile = find.byKey(const ValueKey('wallet-currency-option-USD'));
      expect(
        tester.widget<Material>(selectedTile).color,
        AppPalette.light.primaryContainer,
      );
      expect(tester.widget<Material>(usdTile).color, Colors.transparent);
      final selectedMark = find.descendant(
        of: selectedTile,
        matching: find.byKey(const ValueKey('wallet-currency-selected-mark')),
      );
      expect(selectedMark, findsOneWidget);
      expect(
        (tester.widget<Container>(selectedMark).decoration! as BoxDecoration)
            .color,
        AppPalette.light.primary,
      );
      expect(
        tester.widget<Material>(selectedTile).borderRadius,
        BorderRadius.circular(AppDim.rL),
      );
      expect(
        find.descendant(
          of: usdTile,
          matching: find.byKey(const ValueKey('wallet-currency-selected-mark')),
        ),
        findsNothing,
      );
      // Name sits above the currency code, with the amount on the trailing
      // side and the selected dot at the far right.
      final dialogNameRect = tester.getRect(
        find.descendant(of: selectedTile, matching: find.text('Indian Rupee')),
      );
      final dialogAmountRect = tester.getRect(
        find.descendant(of: selectedTile, matching: find.text(inrAmount)),
      );
      final dialogCodeRect = tester.getRect(
        find.descendant(of: selectedTile, matching: find.text('INR')),
      );
      final dialogMarkRect = tester.getRect(selectedMark);
      expect(dialogCodeRect.left, closeTo(dialogNameRect.left, 0.01));
      expect(dialogCodeRect.top, greaterThan(dialogNameRect.bottom));
      expect(dialogAmountRect.left, greaterThan(dialogNameRect.right));
      expect(dialogAmountRect.right, lessThan(dialogMarkRect.left));
      expect(
        find.descendant(of: dialog, matching: find.byIcon(Icons.check_rounded)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNothing,
      );

      // Tapping a currency changes the default immediately without a button.
      await tester.tap(usdTile);
      await tester.pumpAndSettle();

      final usdAmount = formatMinorUnits(100000, Currency.fromCode('USD'));
      expect(find.byType(WalletCurrenciesDialog), findsNothing);
      expect(currencyCubit.state?.code, 'USD');
      expect(summaryCard, findsOneWidget);
      expect(trigger, findsOneWidget);
      expect(
        find.descendant(of: trigger, matching: find.text('USD')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trigger, matching: find.text(usdAmount)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text(usdAmount)),
        findsNWidgets(2),
      );
    },
  );

  testWidgets(
    'empty wallet currencies dialog stays compact instead of filling screen',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.wallets);

      await tester.tap(find.byKey(const ValueKey('wallet-currencies-button')));
      await tester.pumpAndSettle();

      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(WalletStrings.noCurrenciesWithBalance),
        ),
        findsOneWidget,
      );
      final dialogSurface = find.descendant(
        of: dialog,
        matching: find.byType(AppCard),
      );
      final dialogRect = tester.getRect(dialogSurface);
      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(dialogRect.height, lessThan(screenHeight * 0.5));
      expect(dialogRect.width, lessThanOrEqualTo(AppDim.maxContentWidth));

      await tester.tap(find.byTooltip(AppStrings.close));
      await tester.pumpAndSettle();
      expect(find.byType(WalletCurrenciesDialog), findsNothing);
    },
  );

  testWidgets(
    'wallet currency trigger matches total balance when credit card shares currency',
    (tester) async {
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 150000,
        currencyCode: 'INR',
      );
      await createWallet(
        name: 'Cash',
        openingBalance: 50000,
        currencyCode: 'INR',
      );
      await createWallet(
        name: 'Credit Card',
        type: WalletType.creditCard,
        openingBalance: 200000,
        creditLimit: 1000000,
        currencyCode: 'INR',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      final totalAssets = formatMinorUnits(200000, Currency.fromCode('INR'));

      final trigger = find.byKey(const ValueKey('wallet-currencies-button'));
      expect(
        find.descendant(of: trigger, matching: find.text('INR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: trigger, matching: find.text(totalAssets)),
        findsOneWidget,
      );
      final summaryCard = find.byType(WalletSummaryCard);
      expect(
        find.descendant(of: summaryCard, matching: find.text(totalAssets)),
        findsNWidgets(2),
      );

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text(totalAssets)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'deleting the last wallet of the default currency switches to a remaining currency',
    (tester) async {
      await createWallet(
        name: 'Rupee Cash',
        openingBalance: 100000,
        currencyCode: 'INR',
      );
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 500000,
        currencyCode: 'USD',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      expect(currencyCubit.state?.code, 'INR');

      await openWalletMenu(tester, 'Rupee Cash');
      await tapVisible(tester, find.text(AppStrings.delete));
      await tapVisible(
        tester,
        find.widgetWithText(AppButton, AppStrings.delete),
      );
      await tester.pumpAndSettle();

      // The default moves to the remaining USD wallet immediately.
      expect(currencyCubit.state?.code, 'USD');
      final usd = Currency.fromCode('USD');
      final usdAmount = formatMinorUnits(500000, usd);
      final summaryCard = find.byType(WalletSummaryCard);
      expect(
        find.descendant(of: summaryCard, matching: find.text('INR')),
        findsNothing,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text('USD')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summaryCard, matching: find.text(usdAmount)),
        findsNWidgets(2),
      );

      // The removed currency is gone from the dialog and its amount is gone.
      await tester.tap(find.byKey(const ValueKey('wallet-currencies-button')));
      await tester.pumpAndSettle();
      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.byKey(const ValueKey('wallet-currency-option-USD')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('wallet-currency-option-INR')),
        findsNothing,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('INR')),
        findsNothing,
      );
      final inr = Currency.fromCode('INR');
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(formatMinorUnits(0, inr)),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'deleting one wallet keeps a currency that another wallet still uses',
    (tester) async {
      await createWallet(
        name: 'Rupee Cash',
        openingBalance: 100000,
        currencyCode: 'INR',
      );
      await createWallet(
        name: 'Rupee Bank',
        openingBalance: 200000,
        currencyCode: 'INR',
      );
      await createWallet(
        name: 'Dollar Cash',
        openingBalance: 500000,
        currencyCode: 'USD',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      await openWalletMenu(tester, 'Rupee Cash');
      await tapVisible(tester, find.text(AppStrings.delete));
      await tapVisible(
        tester,
        find.widgetWithText(AppButton, AppStrings.delete),
      );
      await tester.pumpAndSettle();

      expect(currencyCubit.state?.code, 'INR');
      final summaryCard = find.byType(WalletSummaryCard);
      final inr = Currency.fromCode('INR');
      expect(
        find.descendant(
          of: summaryCard,
          matching: find.text(formatMinorUnits(200000, inr)),
        ),
        findsNWidgets(2),
      );

      await tester.tap(find.byKey(const ValueKey('wallet-currencies-button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('wallet-currency-option-INR')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'zero balance wallet currency appears in the card coins and currencies dialog',
    (tester) async {
      await createWallet(
        name: 'Rupee Cash',
        openingBalance: 100000,
        currencyCode: 'INR',
      );
      await createWallet(name: 'Yen Cash', currencyCode: 'JPY');

      await pumpApp(tester, initialLocation: AppRoutes.wallets);

      final coin = find.byKey(const ValueKey('wallet-currency-coin-JPY'));
      expect(coin, findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('wallet-currencies-button')));
      await tester.pumpAndSettle();

      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      final jpyTile = find.byKey(const ValueKey('wallet-currency-option-JPY'));
      expect(jpyTile, findsOneWidget);
      final jpy = Currency.fromCode('JPY');
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(formatMinorUnits(0, jpy)),
        ),
        findsOneWidget,
      );

      await tester.tap(jpyTile);
      await tester.pumpAndSettle();
      expect(find.byType(WalletCurrenciesDialog), findsNothing);
      expect(currencyCubit.state?.code, 'JPY');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-currencies-button')),
          matching: find.text('JPY'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'summary footer coin colors follow each currency wallet with the largest balance',
    (tester) async {
      await createWallet(
        name: 'Small Green',
        openingBalance: 100000,
        currencyCode: 'INR',
        color: '#16A34A',
      );
      await createWallet(
        name: 'Large Red',
        type: WalletType.bank,
        openingBalance: 500000,
        currencyCode: 'INR',
        color: '#EF4444',
      );
      await createWallet(
        name: 'Dollar Blue',
        type: WalletType.bank,
        openingBalance: 100000,
        currencyCode: 'USD',
        color: '#0EA5E9',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);

      Container coinContainer(String code) => tester.widget<Container>(
        find.descendant(
          of: find.byKey(ValueKey('wallet-currency-coin-$code')),
          matching: find.byType(Container),
        ),
      );

      expect(
        (coinContainer('INR').decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#EF4444']!.light,
      );
      expect(
        (coinContainer('USD').decoration! as BoxDecoration).color,
        AppColors.walletDisplayColors['#0EA5E9']!.light,
      );
    },
  );

  testWidgets(
    'wallet currency trigger and available dialog fit a small screen with large text',
    (tester) async {
      await createWallet(name: 'INR Cash', openingBalance: 1000000);
      await createWallet(
        name: 'A long USD wallet name that must not overflow',
        openingBalance: 100000,
        currencyCode: 'USD',
      );

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final trigger = find.byKey(const ValueKey('wallet-currencies-button'));
      final triggerRect = tester.getRect(trigger);
      expect(triggerRect.left, greaterThanOrEqualTo(0));
      expect(triggerRect.right, lessThanOrEqualTo(320));
      expect(triggerRect.top, greaterThanOrEqualTo(0));
      expect(triggerRect.bottom, lessThanOrEqualTo(568));

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final dialog = find.byType(WalletCurrenciesDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.byType(AppButton)),
        findsNothing,
      );
      final dialogRect = tester.getRect(dialog);
      expect(dialogRect.left, greaterThanOrEqualTo(0));
      expect(dialogRect.right, lessThanOrEqualTo(320));
      expect(dialogRect.top, greaterThanOrEqualTo(0));
      expect(dialogRect.bottom, lessThanOrEqualTo(568));

      final selectedTile = find.byKey(
        const ValueKey('wallet-currency-option-INR'),
      );
      expect(selectedTile, findsOneWidget);
      final selectedRect = tester.getRect(selectedTile);
      expect(selectedRect.left, greaterThanOrEqualTo(0));
      expect(selectedRect.right, lessThanOrEqualTo(320));
      expect(selectedRect.bottom, lessThanOrEqualTo(568));
      expect(tester.takeException(), isNull);

      final usdTile = find.byKey(const ValueKey('wallet-currency-option-USD'));
      await tester.ensureVisible(usdTile);
      await tester.pumpAndSettle();
      await tester.tap(usdTile);
      await tester.pumpAndSettle();
      expect(find.byType(WalletCurrenciesDialog), findsNothing);
      expect(currencyCubit.state?.code, 'USD');
    },
  );

  testWidgets('overview adds a wallet and shows My Wallet section', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: '/overview');
    expect(find.text(FinanceStrings.noWalletsTitle), findsOneWidget);

    await tapVisible(
      tester,
      find.widgetWithText(AppButton, FinanceStrings.addWallet),
    );
    expect(find.text(FinanceStrings.addWallet), findsOneWidget);
    await enterField(tester, WalletStrings.walletName, 'Savings');
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    expect(find.text(FinanceStrings.myWallet), findsOneWidget);
    expect(find.text('Savings'), findsNothing);
    expect(
      find.byKey(const ValueKey('wallet-currencies-button')),
      findsOneWidget,
    );
    expect(find.text('View All'), findsNothing);
  });

  testWidgets(
    'wallet transfer sits in the summary card footer and add opens its form',
    (tester) async {
      await createWallet(name: 'Cash', openingBalance: 100000);
      await createWallet(
        name: 'Bank',
        type: WalletType.bank,
        openingBalance: 50000,
      );
      await createWallet(name: 'Archived', isActive: false);

      await pumpApp(tester, initialLocation: AppRoutes.wallets);

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(WalletStrings.walletsActive), findsOneWidget);
      expect(
        find.text(WalletStrings.walletActivityCount(2, 3)),
        findsOneWidget,
      );

      final card = find.byType(WalletSummaryCard);
      final summaryRect = tester.getRect(card);
      final searchRect = tester.getRect(
        appFieldByHint(FinanceStrings.searchWalletsHint),
      );
      final currency = find.byKey(const ValueKey('wallet-currencies-button'));
      final transfer = find.byKey(const ValueKey('wallet-transfer-button'));
      final add = find.byKey(const ValueKey('wallet-add-button'));
      expect(currency, findsOneWidget);
      expect(transfer, findsOneWidget);
      expect(add, findsOneWidget);
      final transferButton = tester.widget<AppButton>(transfer);
      expect(transferButton.type, AppButtonType.filled);
      expect(transferButton.variant, AppButtonVariant.primary);
      expect(transferButton.backgroundColor, isNull);
      expect(transferButton.foregroundColor, isNull);
      expect(find.descendant(of: card, matching: currency), findsOneWidget);
      expect(find.descendant(of: card, matching: transfer), findsOneWidget);
      expect(find.descendant(of: card, matching: add), findsNothing);

      final currencyRect = tester.getRect(currency);
      final transferRect = tester.getRect(transfer);
      final addRect = tester.getRect(add);
      // Selector and transfer share the card footer; add sits beside search.
      expect(currencyRect.top, greaterThanOrEqualTo(summaryRect.top));
      expect(currencyRect.bottom, lessThanOrEqualTo(summaryRect.bottom));
      expect(transferRect.top, greaterThanOrEqualTo(summaryRect.top));
      expect(transferRect.bottom, lessThanOrEqualTo(summaryRect.bottom));
      expect(transferRect.top, closeTo(currencyRect.top, 1));
      expect(transferRect.left, greaterThan(currencyRect.right));
      expect(addRect.top, greaterThan(summaryRect.bottom));
      expect(addRect.left, greaterThan(searchRect.right));
      expect(addRect.top, closeTo(searchRect.top, 1));
      expect(addRect.bottom, closeTo(searchRect.bottom, 1));

      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.byType(WalletFormPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(WalletListPage), findsOneWidget);

      await tester.tap(transfer);
      await tester.pumpAndSettle();
      expect(find.byType(TransferFormPage), findsOneWidget);
    },
  );

  testWidgets('wallet management lives in the bottom nav wallet tab', (
    tester,
  ) async {
    expect(AppNavItems.finance.map((item) => item.label).toList(), [
      AppStrings.overview,
      AppStrings.transactions,
      AppStrings.analytics,
      AppStrings.wallets,
    ]);

    await pumpApp(tester, initialLocation: AppRoutes.home);
    expect(find.text(FinanceStrings.noWalletsTitle), findsOneWidget);
    expect(find.byTooltip(AppStrings.calculators), findsNothing);

    await tester.tap(find.byTooltip(AppStrings.wallets));
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(AppBar, FinanceStrings.myWallet),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const ValueKey('wallet-currencies-button')),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(WalletSummaryCard),
        matching: find.byKey(const ValueKey('wallet-currencies-button')),
      ),
      findsOneWidget,
    );
    expect(find.text('Wallet Management'), findsNothing);
  });

  testWidgets('settings no longer shows wallet management', (tester) async {
    await pumpApp(tester);
    await openFromLauncher(tester, AppRoutes.settings);

    expect(find.text(AppStrings.settings), findsOneWidget);
    expect(find.text('Wallet Management'), findsNothing);
    expect(find.text('Add, edit and manage your wallets'), findsNothing);
  });

  testWidgets('wallet tile keeps long titles and details contained', (
    tester,
  ) async {
    await createWallet(
      name: 'A very long wallet name that should never overflow the tile ' * 4,
      type: WalletType.creditCard,
      openingBalance: 250000,
      creditLimit: 1000000,
      includeInTotal: false,
    );

    await pumpApp(tester, initialLocation: AppRoutes.wallets);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();

    final tile = find.byType(WalletListTile);
    expect(tile, findsOneWidget);
    final title = tester.widget<Text>(
      find.descendant(
        of: tile,
        matching: find.textContaining('A very long wallet name'),
      ),
    );
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
    // The meta line carries type, currency and active status without chips.
    expect(
      find.descendant(of: tile, matching: find.text('Credit card · INR')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text(FinanceStrings.active)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text(FinanceStrings.inactive)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: tile,
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsNothing,
    );

    // Credit card balances stay visible in the new detail rows with symbols.
    expect(
      find.descendant(
        of: tile,
        matching: find.text(FinanceStrings.availableCredit),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('Outstanding ₹2.5k')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('Limit ₹10k')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('₹2.5k')),
      findsNothing,
    );
    expect(
      find.descendant(of: tile, matching: find.text('₹7.5k')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('25% used')),
      findsOneWidget,
    );
    final progress = tester.widget<LinearProgressIndicator>(
      find.descendant(of: tile, matching: find.byType(LinearProgressIndicator)),
    );
    expect(progress.value, closeTo(0.25, 0.001));
    expect(progress.color, AppPalette.light.successBar);
    expect(
      find.descendant(of: tile, matching: find.text(FinanceStrings.overLimit)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  for (final legacyColor in const ['#2563EB', '#8B5CF6']) {
    testWidgets(
      'editing a wallet with saved legacy color $legacyColor shows and keeps it',
      (tester) async {
        final wallet = await createWallet(
          name: 'Legacy ${legacyColor.substring(1)}',
          type: WalletType.cash,
          openingBalance: 100000,
          color: legacyColor,
        );

        await pumpApp(tester, initialLocation: AppRoutes.wallets);
        await tapVisible(tester, walletTile(wallet.name));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('wallet-edit-button')),
        );

        expect(find.widgetWithText(AppButton, legacyColor), findsOneWidget);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('wallet-color-field')),
        );

        final selectedSwatch = find.byKey(
          ValueKey('wallet-color-$legacyColor'),
        );
        expect(selectedSwatch, findsOneWidget);
        expect(
          find.descendant(
            of: selectedSwatch,
            matching: find.byIcon(Icons.check_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('wallet-color-default')),
            matching: find.byIcon(Icons.check_rounded),
          ),
          findsNothing,
        );

        // Re-selecting the saved swatch keeps the legacy color on save.
        await tapVisible(tester, selectedSwatch);
        await tapVisible(
          tester,
          find.widgetWithText(AppButton, AppStrings.save),
        );
        expect((await wallets.getById(wallet.id))?.color, legacyColor);
      },
    );
  }

  testWidgets('new wallet color picker excludes saved legacy colors', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.walletNew);
    await tapVisible(tester, find.byKey(const ValueKey('wallet-color-field')));

    expect(find.byKey(const ValueKey('wallet-color-default')), findsOneWidget);
    for (final hex in colorHexOptions) {
      expect(find.byKey(ValueKey('wallet-color-$hex')), findsOneWidget);
    }
    for (final legacyColor in const ['#2563EB', '#8B5CF6']) {
      expect(find.byKey(ValueKey('wallet-color-$legacyColor')), findsNothing);
    }
  });

  testWidgets('wallet icon picker marks the selected icon with a check mark', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 1000);

    await pumpApp(tester, initialLocation: AppRoutes.wallets);
    await tapVisible(tester, walletTile('Cash'));
    await tapVisible(tester, find.byKey(const ValueKey('wallet-edit-button')));
    await tapVisible(tester, find.byKey(const ValueKey('wallet-icon-field')));

    final defaultIcon = find.byKey(const ValueKey('wallet-icon-default'));
    expect(
      find.descendant(
        of: defaultIcon,
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('wallet-icon-star')),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsNothing,
    );

    await tapVisible(tester, find.byKey(const ValueKey('wallet-icon-star')));
    await tapVisible(tester, find.byKey(const ValueKey('wallet-icon-field')));
    final starIcon = find.byKey(const ValueKey('wallet-icon-star'));
    expect(
      find.descendant(of: starIcon, matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    await tapVisible(tester, starIcon);
  });

  testWidgets(
    'shell, wallet lists and sheets fit a small screen with large text',
    (tester) async {
      final longName =
          'A very long wallet name that must stay readable on a small screen '
          'with large text';
      await createWallet(
        name: longName,
        type: WalletType.creditCard,
        openingBalance: 250000,
        creditLimit: 1000000,
        color: '#2563EB',
        icon: 'credit_card',
      );

      await pumpApp(tester, initialLocation: AppRoutes.home);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final navCard = find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.byType(AppCard),
      );
      expect(navCard, findsOneWidget);
      final navRect = tester.getRect(navCard);
      expect(navRect.left, greaterThanOrEqualTo(0));
      expect(navRect.right, lessThanOrEqualTo(320));
      expect(navRect.top, greaterThanOrEqualTo(0));
      expect(navRect.bottom, lessThanOrEqualTo(568));

      final overviewList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(OverviewPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(overviewList.clipBehavior, Clip.none);
      expect(
        find.descendant(
          of: find.byType(OverviewPage),
          matching: find.byKey(const ValueKey('wallet-all-currencies-button')),
        ),
        findsNothing,
      );

      await tester.tap(find.byTooltip(AppStrings.wallets));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final walletList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(WalletListPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(walletList.clipBehavior, Clip.none);

      final walletScroll = find
          .descendant(
            of: find.byType(WalletListPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final filterButton = find.byKey(const ValueKey('wallet-filter-button'));
      await revealInList(tester, filterButton, walletScroll);
      await tapVisible(tester, filterButton);
      expect(tester.takeException(), isNull);
      final filterCard = find
          .ancestor(
            of: find.byKey(const ValueKey('wallet-filter-apply')),
            matching: find.byType(AppCard),
          )
          .first;
      final filterCardRect = tester.getRect(filterCard);
      expect(filterCardRect.top, greaterThanOrEqualTo(0));
      expect(filterCardRect.bottom, lessThanOrEqualTo(568));
      expect(filterCardRect.left, greaterThanOrEqualTo(0));
      expect(filterCardRect.right, lessThanOrEqualTo(320));
      final applyRect = tester.getRect(
        find.byKey(const ValueKey('wallet-filter-apply')),
      );
      expect(applyRect.top, greaterThanOrEqualTo(0));
      expect(applyRect.bottom, lessThanOrEqualTo(568));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('wallet-filter-apply')),
      );
      expect(tester.takeException(), isNull);

      final tile = walletTile(longName);
      await revealInList(tester, tile, walletScroll);
      await tapVisible(tester, tile);
      expect(tester.takeException(), isNull);
      final detailsList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(WalletDetailsPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(detailsList.clipBehavior, Clip.none);

      final editButton = find.byKey(const ValueKey('wallet-edit-button'));
      final detailsScroll = find
          .descendant(
            of: find.byType(WalletDetailsPage),
            matching: find.byType(Scrollable),
          )
          .first;
      await revealInList(tester, editButton, detailsScroll);
      await tapVisible(tester, editButton);
      expect(tester.takeException(), isNull);
      final formList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(WalletFormPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(formList.clipBehavior, Clip.none);

      final colorField = find.byKey(const ValueKey('wallet-color-field'));
      final formScroll = find
          .descendant(
            of: find.byType(WalletFormPage),
            matching: find.byType(Scrollable),
          )
          .first;
      await revealInList(tester, colorField, formScroll);
      await tapVisible(tester, colorField);
      expect(tester.takeException(), isNull);
      final swatch = find.byKey(const ValueKey('wallet-color-#2563EB'));
      expect(swatch, findsOneWidget);
      await tapVisible(tester, swatch);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wallet picker sheet fits a small screen with large text', (
    tester,
  ) async {
    await createWallet(
      name: 'A very long credit card wallet name for picker layout',
      type: WalletType.creditCard,
      openingBalance: 250000,
      creditLimit: 1000000,
      color: '#8B5CF6',
      icon: 'credit_card',
    );
    for (var i = 0; i < 6; i++) {
      await createWallet(
        name: 'Long destination wallet $i with extra words',
        type: WalletType.bank,
        openingBalance: 100000 + (i * 50000),
      );
    }

    await pumpApp(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    await openFromLauncher(tester, '/transactions/new?type=expense');
    expect(tester.takeException(), isNull);
    final selector = find.byKey(const ValueKey('transaction-wallet-selector'));
    final formScroll = find
        .descendant(
          of: find.byType(TransactionFormPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await revealInList(tester, selector, formScroll);
    await tapVisible(tester, selector);
    expect(tester.takeException(), isNull);

    final pickerList = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(ListView),
        )
        .first;
    expect(tester.widget<ListView>(pickerList).clipBehavior, Clip.hardEdge);
    final pickerScroll = find
        .descendant(of: pickerList, matching: find.byType(Scrollable))
        .first;

    final addButton = find.byKey(const ValueKey('wallet-picker-add-button'));
    expect(addButton, findsOneWidget);
    final addRect = tester.getRect(addButton);
    expect(addRect.top, greaterThanOrEqualTo(0));
    expect(addRect.bottom, lessThanOrEqualTo(568));

    const lastWalletName = 'Long destination wallet 5 with extra words';
    final lastTile = find.text(lastWalletName);
    await tester.scrollUntilVisible(lastTile, 150, scrollable: pickerScroll);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final tileRect = tester.getRect(lastTile);
    expect(tileRect.top, greaterThanOrEqualTo(0));
    expect(tileRect.bottom, lessThanOrEqualTo(568));
    await tester.tap(lastTile);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(lastWalletName), findsWidgets);
  });

  testWidgets('last wallet tile actions stay reachable above the bottom nav', (
    tester,
  ) async {
    for (var i = 0; i < 10; i++) {
      await createWallet(name: 'Wallet $i', openingBalance: 1000000);
    }

    await pumpApp(tester, initialLocation: AppRoutes.home);
    await tester.tap(find.byTooltip(AppStrings.wallets));
    await tester.pumpAndSettle();

    final list = find.descendant(
      of: find.byType(WalletListPage),
      matching: find.byType(ListView),
    );
    await tester.drag(list, const Offset(0, -4000));
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -400));
    await tester.pumpAndSettle();

    final lastTile = walletTile('Wallet 9');
    final menu = find.descendant(
      of: lastTile,
      matching: find.byType(PopupMenuButton<WalletTileAction>),
    );
    final navRect = tester.getRect(find.byType(AppBottomNav));
    final tileRect = tester.getRect(lastTile);

    // The last tile clears the bottom nav by the standard page gap.
    expect(navRect.top - tileRect.bottom, closeTo(AppDim.m, 1));
    expect(navRect.overlaps(tester.getRect(menu)), isFalse);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.delete), findsOneWidget);
  });

  for (final entry in <String, (ThemeData, AppPalette)>{
    'light': (AppTheme.light, AppPalette.light),
    'dark': (AppTheme.dark, AppPalette.dark),
  }.entries) {
    testWidgets(
      'theme selector uses a tonal fill and check mark in ${entry.key} theme',
      (tester) async {
        final (theme, palette) = entry.value;
        await tester.pumpWidget(
          BlocProvider<ThemeCubit>.value(
            value: themeCubit,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: const Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(16),
                  child: ThemeSelector(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Finder option(String name) =>
            find.byKey(ValueKey('theme-option-$name'));
        Finder card(String name) =>
            find.descendant(of: option(name), matching: find.byType(AppCard));

        expect(
          tester.widget<AppCard>(card('system')).color,
          palette.primaryContainer,
        );
        expect(
          find.descendant(
            of: option('system'),
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsOneWidget,
        );
        expect(tester.widget<AppCard>(card('light')).color, isNull);
        expect(
          find.descendant(
            of: option('light'),
            matching: find.byIcon(Icons.radio_button_unchecked_rounded),
          ),
          findsOneWidget,
        );

        await tester.tap(option('light'));
        await tester.pumpAndSettle();
        expect(themeCubit.state, ThemeMode.light);
        expect(
          tester.widget<AppCard>(card('light')).color,
          palette.primaryContainer,
        );
        expect(
          find.descendant(
            of: option('light'),
            matching: find.byIcon(Icons.check_circle_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: option('system'),
            matching: find.byIcon(Icons.radio_button_unchecked_rounded),
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('transaction history keeps sign, icon and label beyond color', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 1000000,
    );
    final incomeCategory = await createCategory('Salary', CategoryType.income);
    final expenseCategory = await createCategory(
      'Groceries',
      CategoryType.expense,
      icon: 'groceries',
    );
    await addTransaction(
      wallet: cash,
      category: incomeCategory,
      type: TransactionType.income,
      amount: 500000,
      title: 'Monthly salary',
    );
    await addTransaction(
      wallet: cash,
      category: expenseCategory,
      type: TransactionType.expense,
      amount: 200000,
      title: 'Lunch',
    );
    await addTransfer(from: cash, to: bank, amount: 100000);

    await pumpApp(tester, initialLocation: AppRoutes.home);
    await tester.tap(find.byTooltip(AppStrings.transactions));
    await tester.pumpAndSettle();

    Finder rowFor(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(AppCard));

    final incomeRow = rowFor('Monthly salary');
    expect(incomeRow, findsOneWidget);
    expect(
      find.descendant(of: incomeRow, matching: find.textContaining('+₹5k')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: incomeRow,
        matching: find.byIcon(Icons.south_west_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: incomeRow, matching: find.textContaining('Salary ·')),
      findsOneWidget,
    );
    final incomeCard = tester.widget<WalletCard>(
      find.ancestor(
        of: find.text('Monthly salary'),
        matching: find.byType(WalletCard),
      ),
    );
    expect(incomeCard.borderRadiusGeometry, BorderRadius.circular(AppDim.rL));
    final incomeBadge = tester.widget<AppIconBadge>(
      find.descendant(of: incomeRow, matching: find.byType(AppIconBadge)),
    );
    expect(incomeBadge.size, AppDim.extraLargeBadgeSize);
    expect(incomeBadge.circle, isTrue);

    final expenseRow = rowFor('Lunch');
    expect(expenseRow, findsOneWidget);
    expect(
      find.descendant(of: expenseRow, matching: find.textContaining('-₹2k')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: expenseRow,
        matching: find.byIcon(Icons.local_grocery_store_outlined),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: expenseRow,
        matching: find.textContaining('Groceries ·'),
      ),
      findsOneWidget,
    );

    final transferRow = rowFor('Cash → Bank');
    expect(transferRow, findsOneWidget);
    expect(
      find.descendant(of: transferRow, matching: find.textContaining('₹1k')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transferRow,
        matching: find.byIcon(Icons.swap_horiz_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: transferRow,
        matching: find.textContaining('Transfer ·'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('global activity details dialog accents follow activity type', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 1000000,
    );
    final salary = await createCategory('Salary', CategoryType.income);
    final food = await createCategory('Food', CategoryType.expense);
    await addTransaction(
      wallet: cash,
      category: salary,
      type: TransactionType.income,
      amount: 500000,
      title: 'Monthly salary',
    );
    await addTransaction(
      wallet: cash,
      category: food,
      type: TransactionType.expense,
      amount: 200000,
      title: 'Lunch',
    );
    await addTransfer(from: cash, to: bank, amount: 100000);

    await pumpApp(tester, initialLocation: AppRoutes.home);
    await tester.tap(find.byTooltip(AppStrings.transactions));
    await tester.pumpAndSettle();

    Color headerAccent() {
      final header = tester.widget<Container>(
        find.byKey(const ValueKey('activity-details-header')),
      );
      final gradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      return gradient.colors.first;
    }

    Future<void> closeDialog() => tapVisible(
      tester,
      find.byKey(const ValueKey('activity-details-close')),
    );

    await tapVisible(tester, find.text('Monthly salary'));
    expect(
      find.byKey(const ValueKey('transaction-details-dialog')),
      findsOneWidget,
    );
    expect(headerAccent(), AppPalette.light.success);
    await closeDialog();

    await tapVisible(tester, find.text('Lunch'));
    expect(
      find.byKey(const ValueKey('transaction-details-dialog')),
      findsOneWidget,
    );
    expect(headerAccent(), AppPalette.light.error);
    await closeDialog();

    await tapVisible(tester, find.text(AppStrings.route('Cash', 'Bank')));
    expect(
      find.byKey(const ValueKey('transfer-details-dialog')),
      findsOneWidget,
    );
    expect(headerAccent(), AppPalette.light.info);
  });

  testWidgets('transactions tab applies type, transfer and category filters', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 1000000,
    );
    final salary = await createCategory('Salary', CategoryType.income);
    final food = await createCategory('Food', CategoryType.expense);
    final rent = await createCategory('Rent', CategoryType.expense);
    final groceries = await categories.create(
      Category(
        name: 'Groceries',
        type: CategoryType.expense,
        parentId: food.id,
      ),
    );
    await addTransaction(
      wallet: cash,
      category: salary,
      type: TransactionType.income,
      amount: 500000,
      title: 'Monthly salary',
    );
    await addTransaction(
      wallet: cash,
      category: groceries,
      type: TransactionType.expense,
      amount: 50000,
      title: 'Weekly groceries',
    );
    await addTransaction(
      wallet: cash,
      category: rent,
      type: TransactionType.expense,
      amount: 100000,
      title: 'Apartment rent',
    );
    await addTransfer(from: cash, to: bank, amount: 20000);

    await pumpApp(tester, initialLocation: AppRoutes.home);
    await tapVisible(tester, find.byTooltip(AppStrings.transactions));

    expect(find.text('Monthly salary'), findsOneWidget);
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Apartment rent'), findsOneWidget);
    expect(find.text(AppStrings.route('Cash', 'Bank')), findsOneWidget);

    Future<void> applyFilter(WalletActivityFilter filter) async {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-button')),
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('activity-filter-${filter.name}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-apply')),
      );
    }

    Future<void> resetFilter() async {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-button')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-reset')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-apply')),
      );
    }

    await applyFilter(WalletActivityFilter.expense);
    expect(find.text('Monthly salary'), findsNothing);
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Apartment rent'), findsOneWidget);
    expect(find.text(AppStrings.route('Cash', 'Bank')), findsNothing);

    await resetFilter();
    await applyFilter(WalletActivityFilter.transfers);
    expect(find.text('Monthly salary'), findsNothing);
    expect(find.text('Weekly groceries'), findsNothing);
    expect(find.text('Apartment rent'), findsNothing);
    expect(find.text(AppStrings.route('Cash', 'Bank')), findsOneWidget);

    await resetFilter();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-filter-button')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-filter-categories')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('activity-category-search')),
      'Food',
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(ValueKey('activity-category-${food.id}')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-category-apply')),
    );
    expect(find.text('Monthly salary'), findsNothing);
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Apartment rent'), findsNothing);
    expect(find.text(AppStrings.route('Cash', 'Bank')), findsNothing);
  });

  testWidgets('wallet transactions apply type, transfer and category filters', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    final bank = await createWallet(
      name: 'Bank',
      type: WalletType.bank,
      openingBalance: 1000000,
    );
    final salary = await createCategory('Salary', CategoryType.income);
    final food = await createCategory('Food', CategoryType.expense);
    final rent = await createCategory('Rent', CategoryType.expense);
    final groceries = await categories.create(
      Category(
        name: 'Groceries',
        type: CategoryType.expense,
        parentId: food.id,
      ),
    );
    await addTransaction(
      wallet: cash,
      category: salary,
      type: TransactionType.income,
      amount: 500000,
      title: 'Monthly salary',
    );
    await addTransaction(
      wallet: cash,
      category: groceries,
      type: TransactionType.expense,
      amount: 50000,
      title: 'Weekly groceries',
    );
    await addTransaction(
      wallet: cash,
      category: rent,
      type: TransactionType.expense,
      amount: 100000,
      title: 'Apartment rent',
    );
    await addTransfer(from: cash, to: bank, amount: 20000);

    await pumpApp(tester, initialLocation: '/wallets/${cash.id}/transactions');

    expect(find.text('Monthly salary'), findsOneWidget);
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Apartment rent'), findsOneWidget);
    expect(find.text('To Bank'), findsOneWidget);

    Future<void> applyFilter(WalletActivityFilter filter) async {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-button')),
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('activity-filter-${filter.name}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-apply')),
      );
    }

    Future<void> resetFilter() async {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-button')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-reset')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-filter-apply')),
      );
    }

    await applyFilter(WalletActivityFilter.income);
    expect(find.text('Monthly salary'), findsOneWidget);
    expect(find.text('Weekly groceries'), findsNothing);
    expect(find.text('Apartment rent'), findsNothing);
    expect(find.text('To Bank'), findsNothing);

    await resetFilter();
    await applyFilter(WalletActivityFilter.transfers);
    expect(find.text('Monthly salary'), findsNothing);
    expect(find.text('Weekly groceries'), findsNothing);
    expect(find.text('Apartment rent'), findsNothing);
    expect(find.text('To Bank'), findsOneWidget);

    await resetFilter();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-filter-button')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-filter-categories')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('activity-category-search')),
      'Groceries',
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(ValueKey('activity-category-${groceries.id}')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-category-apply')),
    );
    expect(find.text('Monthly salary'), findsNothing);
    expect(find.text('Weekly groceries'), findsOneWidget);
    expect(find.text('Apartment rent'), findsNothing);
    expect(find.text('To Bank'), findsNothing);
  });

  testWidgets(
    'transactions tab shows no matching results for out-of-period activity',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final food = await createCategory('Food', CategoryType.expense);
      final nowDate = DateTime.now();
      final olderDate = DateTime(
        nowDate.year,
        nowDate.month - 1,
        15,
        12,
      ).millisecondsSinceEpoch;
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 500,
        title: 'Older lunch',
        date: olderDate,
      );

      await pumpApp(tester, initialLocation: AppRoutes.home);
      await tapVisible(tester, find.byTooltip(AppStrings.transactions));

      expect(find.text('Older lunch'), findsNothing);
      expect(find.text(FinanceStrings.noMatchingTransactions), findsOneWidget);
      expect(find.text(FinanceStrings.noTransactionsYet), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-period-previous')),
      );
      expect(find.text('Older lunch'), findsOneWidget);
    },
  );

  testWidgets('transactions tab shows empty history on a fresh database', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: AppRoutes.home);
    await tapVisible(tester, find.byTooltip(AppStrings.transactions));

    expect(find.text(FinanceStrings.noTransactionsYet), findsOneWidget);
    expect(find.text(FinanceStrings.noMatchingTransactions), findsNothing);
  });

  testWidgets(
    'wallet history shows no matching results for out-of-period activity',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000);
      final food = await createCategory('Food', CategoryType.expense);
      final nowDate = DateTime.now();
      final olderDate = DateTime(
        nowDate.year,
        nowDate.month - 1,
        15,
        12,
      ).millisecondsSinceEpoch;
      await addTransaction(
        wallet: cash,
        category: food,
        type: TransactionType.expense,
        amount: 500,
        title: 'Older lunch',
        date: olderDate,
      );

      await pumpApp(
        tester,
        initialLocation: '/wallets/${cash.id}/transactions',
      );

      expect(find.text('Older lunch'), findsNothing);
      expect(find.text(FinanceStrings.noMatchingTransactions), findsOneWidget);
      expect(find.text(FinanceStrings.noWalletTransactions), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('activity-period-previous')),
      );
      expect(find.text('Older lunch'), findsOneWidget);
    },
  );

  testWidgets('wallet history shows empty state when wallet has no activity', (
    tester,
  ) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 100000);

    await pumpApp(
      tester,
      initialLocation: '/wallets/${cash.id}/transactions',
    );

    expect(find.text(FinanceStrings.noWalletTransactions), findsOneWidget);
    expect(find.text(FinanceStrings.noMatchingTransactions), findsNothing);
  });

  testWidgets('wallet activity details use the wallet color from both lists', (
    tester,
  ) async {
    final wallet = await createWallet(
      name: 'Cash',
      openingBalance: 1000000,
      color: '#2563EB',
    );
    final food = await createCategory('Food', CategoryType.expense);
    await addTransaction(
      wallet: wallet,
      category: food,
      type: TransactionType.expense,
      amount: 200000,
      title: 'Lunch',
    );

    await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');
    final expectedAccent = walletColorFor(wallet, isDark: false);

    Color headerAccent() {
      final header = tester.widget<Container>(
        find.byKey(const ValueKey('activity-details-header')),
      );
      final gradient =
          (header.decoration! as BoxDecoration).gradient! as LinearGradient;
      return gradient.colors.first;
    }

    await tapVisible(tester, find.text('Lunch'));
    expect(
      find.byKey(const ValueKey('transaction-details-dialog')),
      findsOneWidget,
    );
    expect(headerAccent(), expectedAccent);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('activity-details-close')),
    );

    await tapVisible(tester, find.text(WalletStrings.viewAll));
    expect(find.byType(WalletTransactionsPage), findsOneWidget);
    await tapVisible(tester, find.text('Lunch'));
    expect(
      find.byKey(const ValueKey('transaction-details-dialog')),
      findsOneWidget,
    );
    expect(headerAccent(), expectedAccent);
  });

  testWidgets('activity details expands long description and note', (
    tester,
  ) async {
    final wallet = await createWallet(name: 'Cash', openingBalance: 1000000);
    final food = await createCategory('Food', CategoryType.expense);
    final description = '${List.filled(12, 'WWWW').join(' ')}W';
    final note = '${List.filled(12, 'MMMM').join(' ')}M';
    expect(description.length, 60);
    expect(note.length, 60);
    await addTransaction(
      wallet: wallet,
      category: food,
      type: TransactionType.expense,
      amount: 200000,
      title: 'Long notes',
      description: description,
      notes: note,
    );

    await pumpApp(tester, initialLocation: '/wallets/${wallet.id}');
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();
    final detailsScroll = find
        .descendant(
          of: find.byType(WalletDetailsPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await revealInList(tester, find.text('Long notes'), detailsScroll);
    await tapVisible(tester, find.text('Long notes'));

    final dialog = find.byKey(const ValueKey('transaction-details-dialog'));
    expect(dialog, findsOneWidget);
    final descriptionText = find.descendant(
      of: dialog,
      matching: find.text(description),
    );
    expect(descriptionText, findsOneWidget);
    expect(tester.widget<Text>(descriptionText).maxLines, 2);
    expect(
      tester.widget<Text>(descriptionText).overflow,
      TextOverflow.ellipsis,
    );

    final descriptionToggle = find.byKey(
      const ValueKey('transaction-description-toggle'),
    );
    expect(descriptionToggle, findsOneWidget);
    expect(
      find.descendant(of: descriptionToggle, matching: find.text('Read more')),
      findsOneWidget,
    );
    await tapVisible(tester, descriptionToggle);
    expect(tester.widget<Text>(find.text(description)).maxLines, isNull);
    expect(
      find.descendant(of: descriptionToggle, matching: find.text('Show less')),
      findsOneWidget,
    );

    final detailScroll = find
        .descendant(of: dialog, matching: find.byType(Scrollable))
        .first;
    final noteToggle = find.byKey(const ValueKey('transaction-note-toggle'));
    await revealInList(tester, noteToggle, detailScroll);
    await tester.ensureVisible(noteToggle);
    await tester.pumpAndSettle();
    await tapVisible(tester, noteToggle);
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.text(note)).maxLines, isNull);
    expect(
      find.descendant(of: noteToggle, matching: find.text('Show less')),
      findsOneWidget,
    );
  });

  testWidgets('activity cards use dark surface without shadow', (tester) async {
    final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
    final groceries = await createCategory(
      'Groceries',
      CategoryType.expense,
      icon: 'groceries',
    );
    await addTransaction(
      wallet: cash,
      category: groceries,
      type: TransactionType.expense,
      amount: 85000,
      title: 'Vegetables and milk',
    );

    await pumpApp(
      tester,
      initialLocation: AppRoutes.home,
      theme: AppTheme.dark,
    );
    await tester.tap(find.byTooltip(AppStrings.transactions));
    await tester.pumpAndSettle();

    final card = tester.widget<WalletCard>(
      find.ancestor(
        of: find.text('Vegetables and milk'),
        matching: find.byType(WalletCard),
      ),
    );
    expect(card.borderless, isTrue);
    expect(card.color, AppPalette.dark.walletCard);
    expect(card.boxShadow, isEmpty);
    expect(card.borderRadiusGeometry, BorderRadius.circular(AppDim.rL));
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Vegetables and milk'),
          matching: find.byType(AppCard),
        ),
        matching: find.textContaining('Groceries ·'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('delete actions stay visually distinct from edit actions', (
    tester,
  ) async {
    final wallet = await createWallet(name: 'Cash', openingBalance: 1000000);
    final category = await createCategory('Food', CategoryType.expense);
    final transaction = await addTransaction(
      wallet: wallet,
      category: category,
      type: TransactionType.expense,
      amount: 25000,
      title: 'Lunch',
    );

    await pumpApp(
      tester,
      initialLocation: AppRoutes.transactionDetails(transaction.id),
    );

    OutlinedButton outlinedButtonFor(Finder finder) =>
        tester.widget<OutlinedButton>(
          find.descendant(of: finder, matching: find.byType(OutlinedButton)),
        );

    final editFinder = find.widgetWithText(
      AppButton,
      TransactionStrings.editTransaction,
    );
    final deleteFinder = find.widgetWithText(AppButton, AppStrings.delete);

    expect(
      tester.widget<AppButton>(editFinder).variant,
      AppButtonVariant.primary,
    );
    expect(
      tester.widget<AppButton>(deleteFinder).variant,
      AppButtonVariant.destructive,
    );
    expect(
      tester.widget<AppButton>(deleteFinder).icon,
      Icons.delete_outline_rounded,
    );
    expect(
      outlinedButtonFor(editFinder).style?.backgroundColor?.resolve({}),
      AppPalette.light.primaryContainer,
    );
    expect(
      outlinedButtonFor(deleteFinder).style?.backgroundColor?.resolve({}),
      AppPalette.light.errorBg,
    );
    expect(
      outlinedButtonFor(deleteFinder).style?.foregroundColor?.resolve({}),
      AppPalette.light.error,
    );

    await tapVisible(tester, deleteFinder);
    expect(
      find.text(TransactionStrings.deleteTransactionTitle),
      findsOneWidget,
    );
    final dialogDelete = find.descendant(
      of: find.byType(AppDialog),
      matching: find.widgetWithText(AppButton, AppStrings.delete),
    );
    expect(
      tester.widget<AppButton>(dialogDelete).variant,
      AppButtonVariant.destructive,
    );
    final elevatedDelete = tester.widget<ElevatedButton>(
      find.descendant(of: dialogDelete, matching: find.byType(ElevatedButton)),
    );
    expect(
      elevatedDelete.style?.backgroundColor?.resolve({}),
      AppPalette.light.error,
    );
    expect(
      elevatedDelete.style?.foregroundColor?.resolve({}),
      AppPalette.light.onError,
    );
  });

  testWidgets(
    'transaction history and detail fit a small screen with large text',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
      final bank = await createWallet(
        name: 'Bank with a long name',
        type: WalletType.bank,
        openingBalance: 1000000,
      );
      final category = await createCategory('Food', CategoryType.expense);
      await addTransaction(
        wallet: cash,
        category: category,
        type: TransactionType.expense,
        amount: 99999,
        title: 'A very long expense title for narrow layouts',
        notes: 'Team lunch after the quarterly review',
      );
      await addTransaction(
        wallet: cash,
        category: category,
        type: TransactionType.expense,
        amount: 88888,
        title: 'Second expense',
      );
      await addTransfer(from: cash, to: bank, amount: 77777);

      await pumpApp(tester, initialLocation: AppRoutes.home);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppStrings.transactions));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final pageList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(TransactionsPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(pageList.clipBehavior, Clip.none);
      final pageScroll = find
          .descendant(
            of: find.byType(TransactionsPage),
            matching: find.byType(Scrollable),
          )
          .first;

      final expenseAmount = find.text('-₹999.99');
      await revealInList(tester, expenseAmount, pageScroll);
      await tester.ensureVisible(expenseAmount);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.ancestor(of: expenseAmount, matching: find.byType(FittedBox)),
        findsNothing,
      );
      final expenseAmountRect = tester.getRect(expenseAmount);
      expect(expenseAmountRect.left, greaterThanOrEqualTo(0));
      expect(expenseAmountRect.right, lessThanOrEqualTo(320));
      expect(expenseAmountRect.top, greaterThanOrEqualTo(0));
      expect(expenseAmountRect.bottom, lessThanOrEqualTo(568));

      final transferAmount = find.text('₹777.77');
      await revealInList(tester, transferAmount, pageScroll);
      await tester.ensureVisible(transferAmount);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.ancestor(of: transferAmount, matching: find.byType(FittedBox)),
        findsNothing,
      );
      expect(tester.getRect(transferAmount).right, lessThanOrEqualTo(320));

      await tapVisible(
        tester,
        find.text('A very long expense title for narrow layouts'),
      );
      final detailDialog = find.byKey(
        const ValueKey('transaction-details-dialog'),
      );
      expect(detailDialog, findsOneWidget);
      expect(find.byType(TransactionDetailPage), findsNothing);
      expect(tester.takeException(), isNull);

      final detailAmount = find.descendant(
        of: detailDialog,
        matching: find.text('-₹999.99'),
      );
      expect(detailAmount, findsOneWidget);
      expect(
        find.ancestor(of: detailAmount, matching: find.byType(FittedBox)),
        findsNothing,
      );
      expect(tester.getRect(detailAmount).right, lessThanOrEqualTo(320));
      expect(
        find.descendant(
          of: detailDialog,
          matching: find.byIcon(Icons.north_east_rounded),
        ),
        findsOneWidget,
      );

      final detailScroll = find
          .descendant(of: detailDialog, matching: find.byType(Scrollable))
          .first;
      final noteText = find.text('Team lunch after the quarterly review');
      await revealInList(tester, noteText, detailScroll);
      await tester.ensureVisible(noteText);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final noteWidget = tester.widget<Text>(noteText);
      expect(noteWidget.maxLines, 2);
      expect(noteWidget.overflow, TextOverflow.ellipsis);
      expect(tester.getRect(noteText).right, lessThanOrEqualTo(320));
      final deleteButton = find.descendant(
        of: detailDialog,
        matching: find.widgetWithText(AppButton, AppStrings.delete),
      );
      expect(deleteButton, findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<AppButton>(deleteButton).variant,
        AppButtonVariant.destructive,
      );
      final deleteRect = tester.getRect(deleteButton);
      expect(deleteRect.left, greaterThanOrEqualTo(0));
      expect(deleteRect.right, lessThanOrEqualTo(320));
    },
  );

  testWidgets(
    'transfer history, detail and form fit a small screen with large text',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 100000000);
      final bank = await createWallet(
        name: 'Bank with a long name for layout',
        type: WalletType.bank,
        openingBalance: 0,
      );
      final transfer = await addTransfer(
        from: cash,
        to: bank,
        amount: 99999,
        note: 'Savings moved for the annual trip',
      );

      await pumpApp(
        tester,
        initialLocation: AppRoutes.transferDetails(transfer.id),
      );
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final detailList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(TransferDetailPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(detailList.clipBehavior, Clip.none);
      expect(find.text(AppStrings.transfer), findsWidgets);
      expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
      final amount = find.text('₹999.99');
      expect(amount, findsWidgets);
      for (final element in amount.evaluate()) {
        final finder = find.byElementPredicate(
          (candidate) => candidate == element,
        );
        expect(
          find.ancestor(of: finder, matching: find.byType(FittedBox)),
          findsNothing,
        );
        expect(tester.getRect(finder).right, lessThanOrEqualTo(320));
      }

      final detailScroll = find
          .descendant(
            of: find.byType(TransferDetailPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final noteText = find.text('Savings moved for the annual trip');
      await revealInList(tester, noteText, detailScroll);
      await tester.ensureVisible(noteText);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final noteWidget = tester.widget<Text>(noteText);
      expect(noteWidget.maxLines, 2);
      expect(noteWidget.overflow, TextOverflow.ellipsis);
      expect(tester.getRect(noteText).right, lessThanOrEqualTo(320));
      final deleteButton = find.widgetWithText(AppButton, AppStrings.delete);
      await revealInList(tester, deleteButton, detailScroll);
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<AppButton>(deleteButton).variant,
        AppButtonVariant.destructive,
      );
      final deleteRect = tester.getRect(deleteButton);
      expect(deleteRect.left, greaterThanOrEqualTo(0));
      expect(deleteRect.right, lessThanOrEqualTo(320));

      await pumpApp(tester, initialLocation: AppRoutes.transferNew);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(find.byType(TransferFormPage), findsOneWidget);
      expect(tester.takeException(), isNull);

      final formList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(TransferFormPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(formList.clipBehavior, Clip.none);
      final formScroll = find
          .descendant(
            of: find.byType(TransferFormPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final saveButton = find.widgetWithText(AppButton, AppStrings.save);
      await revealInList(tester, saveButton, formScroll);
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(saveButton).right, lessThanOrEqualTo(320));
    },
  );

  testWidgets('transaction form fits a small screen with large text', (
    tester,
  ) async {
    await createWallet(name: 'Cash', openingBalance: 1000000);
    await createCategory('Food', CategoryType.expense);

    await pumpApp(
      tester,
      initialLocation: '${AppRoutes.transactionNew}?type=expense',
    );
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final formList = tester.widget<ListView>(
      find
          .descendant(
            of: find.byType(TransactionFormPage),
            matching: find.byType(ListView),
          )
          .first,
    );
    expect(formList.clipBehavior, Clip.none);
    expect(find.text(AppStrings.expense), findsWidgets);
    expect(find.text(AppStrings.income), findsOneWidget);
    // The selected segment swaps its icon for the check mark; the unselected
    // segment keeps its direction icon, so neither is distinguished by color.
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.south_west_rounded), findsOneWidget);

    await tapVisible(tester, find.text(AppStrings.income));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);

    final formScroll = find
        .descendant(
          of: find.byType(TransactionFormPage),
          matching: find.byType(Scrollable),
        )
        .first;
    final dateLabel = find.text(AppStrings.date);
    await revealInList(tester, dateLabel, formScroll);
    await tester.ensureVisible(dateLabel);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(dateLabel).right, lessThanOrEqualTo(320));

    final saveButton = find.widgetWithText(AppButton, AppStrings.save);
    await revealInList(tester, saveButton, formScroll);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(saveButton).right, lessThanOrEqualTo(320));
  });

  testWidgets(
    'settings and theme selector fit a small screen with large text',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.settings);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final settingsList = tester.widget<ListView>(
        find
            .descendant(
              of: find.byType(SettingsPage),
              matching: find.byType(ListView),
            )
            .first,
      );
      expect(settingsList.clipBehavior, Clip.none);

      for (final name in const ['system', 'light', 'dark']) {
        final option = find.byKey(ValueKey('theme-option-$name'));
        expect(option, findsOneWidget);
        final rect = tester.getRect(option);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(568));
      }

      final systemCard = find.descendant(
        of: find.byKey(const ValueKey('theme-option-system')),
        matching: find.byType(AppCard),
      );
      expect(
        tester.widget<AppCard>(systemCard).color,
        AppPalette.light.primaryContainer,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('theme-option-system')),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );

      await tapVisible(tester, find.byKey(const ValueKey('theme-option-dark')));
      expect(tester.takeException(), isNull);
      final darkCard = find.descendant(
        of: find.byKey(const ValueKey('theme-option-dark')),
        matching: find.byType(AppCard),
      );
      expect(
        tester.widget<AppCard>(darkCard).color,
        AppPalette.light.primaryContainer,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('theme-option-dark')),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );

      final settingsScroll = find
          .descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final currencyTitle = find.text(AppStrings.currency);
      await revealInList(tester, currencyTitle, settingsScroll);
      await tester.ensureVisible(currencyTitle);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final currencyTile = find.ancestor(
        of: currencyTitle,
        matching: find.byType(SettingsTile),
      );
      final trailing = find.text(CurrencyStrings.currencyTrailing('INR', '₹'));
      expect(trailing, findsOneWidget);
      final titleRect = tester.getRect(currencyTitle);
      final trailingRect = tester.getRect(trailing);
      final tileRect = tester.getRect(currencyTile);
      expect(tileRect.left, greaterThanOrEqualTo(0));
      expect(tileRect.right, lessThanOrEqualTo(320));
      expect(titleRect.left, greaterThanOrEqualTo(0));
      expect(titleRect.right, lessThanOrEqualTo(320));
      expect(trailingRect.left, greaterThanOrEqualTo(0));
      expect(trailingRect.right, lessThanOrEqualTo(320));
      expect(titleRect.overlaps(trailingRect), isFalse);
    },
  );

  testWidgets(
    'credit card creation confirms an opening balance over the credit limit',
    (tester) async {
      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      await tapVisible(tester, find.text(WalletStrings.addFirstWallet));
      await enterField(tester, WalletStrings.walletName, 'Over Limit Card');

      final typeField = find.byWidgetPredicate(
        (widget) =>
            widget is AppDropdownField<WalletType> &&
            widget.label == WalletStrings.walletType,
      );
      await tapVisible(tester, typeField);
      await tapVisible(tester, find.text(FinanceStrings.creditCard).last);

      await enterField(tester, WalletStrings.openingBalance, '6000');
      await enterField(tester, FinanceStrings.creditLimit, '5000');
      await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

      expect(find.byType(AppDialog), findsOneWidget);
      expect(find.text(WalletStrings.openingExceedsLimitTitle), findsOneWidget);
      expect(await wallets.getAll(), isEmpty);

      await tapVisible(
        tester,
        find.widgetWithText(
          AppButton,
          WalletStrings.openingExceedsLimitConfirm,
        ),
      );

      final stored = (await wallets.getAll()).single;
      expect(stored.type, WalletType.creditCard);
      expect(stored.openingBalance, 600000);
      expect(stored.creditLimit, 500000);
    },
  );

  testWidgets('credit card expense over the limit warns but still saves', (
    tester,
  ) async {
    final card = await createWallet(
      name: 'Card',
      type: WalletType.creditCard,
      creditLimit: 100000,
      color: '#EF4444',
    );
    await createCategory('Shopping', CategoryType.expense);
    await pumpApp(tester);
    await openFromLauncher(tester, '/transactions/new?type=expense');

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-wallet-selector')),
    );
    await tapVisible(tester, find.text('Card').last);
    await enterField(tester, AppStrings.title, 'Laptop');
    await enterField(tester, AppStrings.amount, '500');
    expect(
      find.byKey(const ValueKey('transaction-overlimit-warning')),
      findsNothing,
    );
    await enterField(tester, AppStrings.amount, '1500');
    expect(
      find.byKey(const ValueKey('transaction-overlimit-warning')),
      findsOneWidget,
    );
    expect(
      find.text(TransactionStrings.overLimitExpenseWarning),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('transaction-category-selector')),
    );
    await tapVisible(tester, find.text('Shopping').last);
    await tapVisible(tester, find.widgetWithText(AppButton, AppStrings.save));

    final stored = (await transactions.getAll()).single;
    expect(stored.walletId, card.id);
    expect(stored.amount, 150000);
    final balance = await wallets.getBalance(card.id);
    expect(balance?.liabilityBalance, 150000);
    expect(balance?.availableCredit, -50000);
    expect(balance?.isCreditOverLimit, isTrue);
  });

  testWidgets(
    'credit card overpayment is shown on the wallet list and details',
    (tester) async {
      final cash = await createWallet(name: 'Cash', openingBalance: 1000000);
      final card = await createWallet(
        name: 'Card',
        type: WalletType.creditCard,
        creditLimit: 1000000,
        color: '#EF4444',
      );
      await addTransfer(from: cash, to: card, amount: 100000);

      await pumpApp(tester, initialLocation: AppRoutes.wallets);
      final tile = walletTile('Card');
      expect(tile, findsOneWidget);
      expect(
        find.descendant(
          of: tile,
          matching: find.byKey(const ValueKey('wallet-tile-overpayment')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text(
            FinanceStrings.overpaymentAmount(formatWalletAmount(card, 100000)),
          ),
        ),
        findsOneWidget,
      );

      await pumpApp(tester, initialLocation: '/wallets/${card.id}');
      expect(
        find.byKey(const ValueKey('wallet-header-overpayment')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('wallet-overpayment-stat')),
        findsOneWidget,
      );
      expect(find.text('0% used'), findsOneWidget);
      final progress = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: find.byKey(const ValueKey('wallet-details-card')),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(progress.value, 0.0);
      expect(
        find.byKey(const ValueKey('wallet-summary-overpayment')),
        findsNothing,
      );
    },
  );
}
