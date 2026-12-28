import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/notifications/presentation/pages/notifications_page.dart';
import 'package:avenlo/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/features/settings/presentation/pages/settings_page.dart';
import 'package:avenlo/features/shell/presentation/pages/main_screen.dart';
import 'package:avenlo/features/splash/presentation/pages/splash_page.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_detail_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_form_page.dart';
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
import 'package:avenlo/shared/finance/wallet_picker_sheet.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';

import '../helpers/in_memory_storage.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class GoldenSize {
  const GoldenSize(this.name, this.width, this.height);

  final String name;
  final double width;
  final double height;
}

const goldenSizes = <GoldenSize>[
  GoldenSize('360x690', 360, 690),
  GoldenSize('375x812', 375, 812),
  GoldenSize('430x932', 430, 932),
];

const goldenAssetPaths = <String>[
  'assets/Logo/main_logo.png',
  'assets/Images/onboarding1.png',
  'assets/Images/onboarding2.png',
  'assets/Images/onboarding3.png',
];

/// Loads real Roboto and MaterialIcons fonts so goldens include actual glyphs
/// and weight differences instead of the test-only placeholder font.
Future<void> loadGoldenFonts() async {
  Future<ByteData> bytes(String name) async {
    final data = await File('test/golden/fonts/$name').readAsBytes();
    return ByteData.sublistView(Uint8List.fromList(data));
  }

  final roboto = FontLoader('Roboto')
    ..addFont(bytes('Roboto-Regular.ttf'))
    ..addFont(bytes('Roboto-Medium.ttf'))
    ..addFont(bytes('Roboto-Bold.ttf'))
    ..addFont(bytes('Roboto-Black.ttf'));
  await roboto.load();
  AppTextStyle.debugFontFamily = 'Roboto';

  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('MaterialIcons-Regular.otf'));
  await icons.load();
}

class GoldenEnv {
  GoldenEnv._({
    required this.database,
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.transfers,
    required this.currencyCubit,
    required this.themeCubit,
    required this.walletCubit,
  });

  final AppDatabase database;
  final WalletRepository wallets;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final TransferRepository transfers;
  final CurrencyCubit currencyCubit;
  final ThemeCubit themeCubit;
  final WalletCubit walletCubit;

  late final Wallet bankWallet;
  late final Wallet cashWallet;
  late final Wallet creditWallet;
  late final Category foodCategory;
  late final Category salaryCategory;
  late final Category shoppingCategory;
  late final Category utilitiesCategory;
  late final TransactionRecord teamLunch;
  late final TransactionRecord salary;
  late final TransactionRecord groceries;
  late final TransactionRecord onlineOrder;
  late final TransactionRecord electricityBill;
  late final TransferRecord transfer;

  static const fixedTimestamp = 1693540800000; // 2023-09-01 12:00 local-ish

  static int _ms(DateTime date) => date.millisecondsSinceEpoch;

  static Future<GoldenEnv> create({
    required Brightness brightness,
    bool withCurrency = true,
  }) async {
    sqfliteFfiInit();
    final database = AppDatabase.forTesting(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    final wallets = WalletRepository(database);
    final categories = CategoryRepository(database);
    final transactions = TransactionRepository(database);
    final transfers = TransferRepository(database);

    HydratedBloc.storage = InMemoryStorage({
      if (withCurrency) 'CurrencyCubit': {'code': 'INR'},
      'ThemeCubit': {'mode': brightness == Brightness.dark ? 2 : 1},
    });
    final currencyCubit = CurrencyCubit();
    final themeCubit = ThemeCubit();
    final walletCubit = WalletCubit(wallets);

    final env = GoldenEnv._(
      database: database,
      wallets: wallets,
      categories: categories,
      transactions: transactions,
      transfers: transfers,
      currencyCubit: currencyCubit,
      themeCubit: themeCubit,
      walletCubit: walletCubit,
    );
    await env._seed();
    return env;
  }

  Future<void> _seed() async {
    bankWallet = await wallets.create(
      Wallet(
        id: '11111111-1111-4111-8111-111111111111',
        name: 'Bank Account',
        type: WalletType.bank,
        openingBalance: 1000000,
        currencyCode: 'INR',
        color: '#3B82F6',
        description: 'Salary account',
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    cashWallet = await wallets.create(
      Wallet(
        id: '22222222-2222-4222-8222-222222222222',
        name: 'Cash',
        type: WalletType.cash,
        openingBalance: 250000,
        currencyCode: 'INR',
        color: '#16A34A',
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    creditWallet = await wallets.create(
      Wallet(
        id: '33333333-3333-4333-8333-333333333333',
        name: 'Platinum Card',
        type: WalletType.creditCard,
        openingBalance: 0,
        creditLimit: 2000000,
        currencyCode: 'INR',
        color: '#6254E8',
        description: 'Everyday rewards card',
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );

    foodCategory = await categories.create(
      Category(
        id: '44444444-4444-4444-8444-444444444444',
        name: 'Food',
        type: CategoryType.expense,
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    salaryCategory = await categories.create(
      Category(
        id: '55555555-5555-4555-8555-555555555555',
        name: 'Salary',
        type: CategoryType.income,
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    shoppingCategory = await categories.create(
      Category(
        id: '66666666-6666-4666-8666-666666666666',
        name: 'Shopping',
        type: CategoryType.expense,
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    utilitiesCategory = await categories.create(
      Category(
        id: '77777777-7777-4777-8777-777777777777',
        name: 'Utilities',
        type: CategoryType.expense,
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );

    teamLunch = await transactions.create(
      TransactionRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        type: TransactionType.expense,
        title: 'Team Lunch',
        amount: 45000,
        currencyCode: 'INR',
        categoryId: foodCategory.id,
        walletId: cashWallet.id,
        paymentMethod: PaymentMethod.upi,
        transactionDate: _ms(DateTime(2023, 9, 15, 16, 30)),
        description: 'Friday lunch with the team',
        notes: 'Reimbursable',
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    salary = await transactions.create(
      TransactionRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaab',
        type: TransactionType.income,
        title: 'Monthly Salary',
        amount: 5000000,
        currencyCode: 'INR',
        categoryId: salaryCategory.id,
        walletId: bankWallet.id,
        paymentMethod: PaymentMethod.bankTransfer,
        transactionDate: _ms(DateTime(2023, 9, 1, 10)),
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    groceries = await transactions.create(
      TransactionRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaac',
        type: TransactionType.expense,
        title: 'Groceries',
        amount: 125000,
        currencyCode: 'INR',
        categoryId: foodCategory.id,
        walletId: cashWallet.id,
        paymentMethod: PaymentMethod.cash,
        transactionDate: _ms(DateTime(2023, 9, 10, 11, 15)),
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    onlineOrder = await transactions.create(
      TransactionRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaad',
        type: TransactionType.expense,
        title: 'Online Order',
        amount: 79900,
        currencyCode: 'INR',
        categoryId: shoppingCategory.id,
        walletId: creditWallet.id,
        paymentMethod: PaymentMethod.creditCard,
        transactionDate: _ms(DateTime(2023, 9, 12, 20, 5)),
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    electricityBill = await transactions.create(
      TransactionRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaae',
        type: TransactionType.expense,
        title: 'Electricity Bill',
        amount: 180000,
        currencyCode: 'INR',
        categoryId: utilitiesCategory.id,
        walletId: bankWallet.id,
        paymentMethod: PaymentMethod.upi,
        transactionDate: _ms(DateTime(2023, 9, 5, 9)),
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
    );
    transfer = await transfers.create(
      TransferRecord(
        id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        fromWalletId: bankWallet.id,
        toWalletId: cashWallet.id,
        amount: 200000,
        currencyCode: 'INR',
        transferDate: _ms(DateTime(2023, 9, 8, 9, 45)),
        note: 'ATM withdrawal',
        createdAt: fixedTimestamp,
        updatedAt: fixedTimestamp,
      ),
      allowOverdraft: true,
    );
  }

  Future<void> dispose() async {
    await walletCubit.close();
    await currencyCubit.close();
    await themeCubit.close();
    await database.close();
  }
}

GoRouter createGoldenRouter(GoldenEnv env, String initialLocation) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) =>
            const SplashPage(nextRoute: AppRoutes.home),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const MainScreen(),
      ),
      GoRoute(
        path: '/overview',
        builder: (context, state) => const OverviewPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsPage(),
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
      GoRoute(
        path: '/golden-wallet-picker',
        builder: (context, state) => const _WalletPickerLauncher(),
      ),
      GoRoute(
        path: '/golden-currency-picker',
        builder: (context, state) => const _CurrencyPickerLauncher(),
      ),
    ],
  );
}

class _WalletPickerLauncher extends StatefulWidget {
  const _WalletPickerLauncher();

  @override
  State<_WalletPickerLauncher> createState() => _WalletPickerLauncherState();
}

class _WalletPickerLauncherState extends State<_WalletPickerLauncher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<WalletCubit>();
      if (cubit.state is WalletInitial) {
        cubit.load(includeInactive: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.transactions)),
      body: Center(
        child: ElevatedButton(
          key: const ValueKey('golden-open-wallet-picker'),
          onPressed: () => pickWallet(
            context,
            title: FinanceStrings.selectWallet,
            selectedWalletId: null,
          ),
          child: const Text(FinanceStrings.selectWallet),
        ),
      ),
    );
  }
}

class _CurrencyPickerLauncher extends StatelessWidget {
  const _CurrencyPickerLauncher();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: Center(
        child: ElevatedButton(
          key: const ValueKey('golden-open-currency-picker'),
          onPressed: () => showCurrencyDialog(context, mandatory: false),
          child: const Text(AppStrings.currency),
        ),
      ),
    );
  }
}

Widget _wrapProviders(GoldenEnv env, Widget child) {
  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<WalletRepository>.value(value: env.wallets),
      RepositoryProvider<CategoryRepository>.value(value: env.categories),
      RepositoryProvider<TransactionRepository>.value(value: env.transactions),
      RepositoryProvider<TransferRepository>.value(value: env.transfers),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider<OnboardingCubit>(create: (_) => OnboardingCubit()),
        BlocProvider<WalletCubit>.value(value: env.walletCubit),
        BlocProvider<CurrencyCubit>.value(value: env.currencyCubit),
        BlocProvider<ThemeCubit>.value(value: env.themeCubit),
        BlocProvider(create: (_) => CategoryCubit(env.categories)),
        BlocProvider(create: (_) => TransactionCubit(env.transactions)),
        BlocProvider(create: (_) => TransferCubit(env.transfers)),
      ],
      child: child,
    ),
  );
}

class GoldenApp {
  GoldenApp({
    required this.router,
    required this.brightness,
    required this.size,
  });

  final GoRouter router;
  final Brightness brightness;
  final GoldenSize size;
}

Future<GoldenApp> pumpGoldenRoute(
  WidgetTester tester,
  GoldenEnv env, {
  required String location,
  required Brightness brightness,
  required GoldenSize size,
}) async {
  tester.view.physicalSize = Size(size.width, size.height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  AppSize.update(Size(size.width, size.height));
  final router = createGoldenRouter(env, location);
  addTearDown(router.dispose);
  final theme = brightness == Brightness.dark ? AppTheme.dark : AppTheme.light;
  await tester.pumpWidget(
    _wrapProviders(
      env,
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: Brightness.light == brightness
            ? ThemeMode.light
            : ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await _settleImages(tester);
  return GoldenApp(router: router, brightness: brightness, size: size);
}

Future<void> _settleImages(WidgetTester tester) async {
  final context = tester.element(find.byType(MaterialApp));
  await tester.runAsync(() async {
    for (final asset in goldenAssetPaths) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> expectGolden(
  WidgetTester tester,
  String variant,
  String screen,
) async {
  await _settleImages(tester);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$variant/$screen.png'),
  );
}

/// Captures the splash before its 3-second navigation timer fires.
Future<GoldenApp> pumpGoldenSplash(
  WidgetTester tester,
  GoldenEnv env, {
  required Brightness brightness,
  required GoldenSize size,
  required String variant,
  required String screen,
}) async {
  tester.view.physicalSize = Size(size.width, size.height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  AppSize.update(Size(size.width, size.height));
  final router = createGoldenRouter(env, AppRoutes.splash);
  addTearDown(router.dispose);
  final theme = brightness == Brightness.dark ? AppTheme.dark : AppTheme.light;
  await tester.pumpWidget(
    _wrapProviders(
      env,
      MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: Brightness.light == brightness
            ? ThemeMode.light
            : ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  // Reveal animation finished; splash hold timer (3s) has not fired yet.
  await tester.pump();
  await tester.pump(AppMotion.splashReveal);
  await tester.pump();
  await _settleImages(tester);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$variant/$screen.png'),
  );
  // Let the hold timer complete and navigate home so no timer stays pending.
  await tester.pump(AppMotion.splashHold);
  await tester.pumpAndSettle();
  return GoldenApp(router: router, brightness: brightness, size: size);
}
