import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/categories/data/constants/default_categories.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/categories/presentation/pages/categories_page.dart';
import 'package:avenlo/features/categories/presentation/pages/category_details_page.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';
import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late CategoryRepository categories;
  late WalletRepository wallets;
  late TransactionRepository transactions;
  late TransferRepository transfers;
  late WalletCubit walletCubit;
  late TransactionCubit transactionCubit;
  late TransferCubit transferCubit;
  late CategoryCubit categoryCubit;

  const now = 1700000000000;

  setUp(() {
    database = AppDatabase.forTesting(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    categories = CategoryRepository(database);
    wallets = WalletRepository(database);
    transactions = TransactionRepository(database);
    transfers = TransferRepository(database);
    walletCubit = WalletCubit(wallets);
    transactionCubit = TransactionCubit(transactions);
    transferCubit = TransferCubit(transfers);
    categoryCubit = CategoryCubit(categories);
  });

  tearDown(() async {
    await categoryCubit.close();
    await transactionCubit.close();
    await transferCubit.close();
    await walletCubit.close();
    await database.close();
  });

  GoRouter buildRouter({String initialLocation = AppRoutes.categories}) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutes.categories,
          builder: (_, state) {
            final typeParam = state.uri.queryParameters['type'];
            final initialType = typeParam == CategoryType.income.dbValue
                ? CategoryType.income
                : typeParam == CategoryType.expense.dbValue
                ? CategoryType.expense
                : null;
            return CategoriesPage(initialType: initialType);
          },
        ),
        GoRoute(
          path: '/categories/:id',
          builder: (_, state) =>
              CategoryDetailsPage(categoryId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/transactions',
          builder: (_, _) => const TransactionsPage(),
        ),
      ],
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    String initialLocation = AppRoutes.categories,
  }) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = buildRouter(initialLocation: initialLocation);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<CategoryRepository>.value(value: categories),
          RepositoryProvider<WalletRepository>.value(value: wallets),
          RepositoryProvider<TransactionRepository>.value(value: transactions),
          RepositoryProvider<TransferRepository>.value(value: transfers),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<CategoryCubit>.value(value: categoryCubit),
            BlocProvider<WalletCubit>.value(value: walletCubit),
            BlocProvider<TransactionCubit>.value(value: transactionCubit),
            BlocProvider<TransferCubit>.value(value: transferCubit),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Categories list shows only main category cards and custom notice',
    (tester) async {
      await pumpApp(tester);

      expect(find.text(CategoryStrings.categories), findsOneWidget);
      expect(
        find.byKey(const ValueKey('category-type-tab-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-type-tab-view')),
        findsOneWidget,
      );
      final expenseCount = DefaultCategories.all
          .where((category) => category.type == CategoryType.expense)
          .length;
      final incomeCount = DefaultCategories.all
          .where((category) => category.type == CategoryType.income)
          .length;
      expect(
        find.text(
          CategoryStrings.typeTabLabel(AppStrings.expense, expenseCount),
        ),
        findsOneWidget,
      );
      expect(
        find.text(CategoryStrings.typeTabLabel(AppStrings.income, incomeCount)),
        findsOneWidget,
      );
      final categoryAdd = find.byKey(const ValueKey('category-add-button'));
      expect(
        find.descendant(of: find.byType(AppBar), matching: categoryAdd),
        findsNothing,
      );
      expect(categoryAdd, findsOneWidget);
      final categorySearch = find.byWidgetPredicate(
        (widget) =>
            widget is AppTextField &&
            widget.hintText == CategoryStrings.searchCategoriesHint,
      );
      final categorySearchRect = tester.getRect(categorySearch);
      final categoryAddRect = tester.getRect(categoryAdd);
      expect(categoryAddRect.left, greaterThan(categorySearchRect.right));
      expect(categoryAddRect.top, closeTo(categorySearchRect.top, 1));
      expect(find.text(CategoryStrings.addCategory), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('category-filter-button')),
          matching: find.byIcon(Icons.filter_list_rounded),
        ),
        findsOneWidget,
      );
      final tabBar = tester.widget<TabBar>(
        find.byKey(const ValueKey('category-type-tab-bar')),
      );
      expect(tabBar.controller!.index, 0);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(find.text('Restaurants'), findsNothing);
      expect(find.text('Coffee'), findsNothing);
      expect(
        find.text(CategoryStrings.categoryMeta(3, isDefault: true)),
        findsWidgets,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('category-no-custom-expense')),
        400,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('category-list-expense')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('category-no-custom-expense')),
        findsOneWidget,
      );
      expect(find.text(CategoryStrings.noCustomCategories), findsOneWidget);
      expect(find.byKey(const ValueKey('category-add-button')), findsOneWidget);

      await tester.fling(
        find.byKey(const ValueKey('category-list-expense')),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(tabBar.controller!.index, 1);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Food & Dining'), findsNothing);

      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-type-tab-expense')),
      );
      expect(tabBar.controller!.index, 0);
      expect(find.text('Food & Dining'), findsOneWidget);
    },
  );

  testWidgets('Categories opens on the requested type tab', (tester) async {
    await pumpApp(
      tester,
      initialLocation: '${AppRoutes.categories}?type=income',
    );

    final tabBar = tester.widget<TabBar>(
      find.byKey(const ValueKey('category-type-tab-bar')),
    );
    expect(tabBar.controller!.index, 1);
    expect(find.text('Salary'), findsOneWidget);
  });

  testWidgets('Search, empty search state and filter popup work', (
    tester,
  ) async {
    await pumpApp(tester);

    final search = find.byWidgetPredicate(
      (widget) =>
          widget is AppTextField &&
          widget.hintText == CategoryStrings.searchCategoriesHint,
    );
    await tester.enterText(search, 'coffee');
    await tester.pumpAndSettle();
    expect(find.text(CategoryStrings.noCategoriesFound), findsOneWidget);
    expect(find.text('Food & Dining'), findsNothing);

    await tester.enterText(search, 'food');
    await tester.pumpAndSettle();
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('Restaurants'), findsNothing);

    await tester.enterText(search, 'Restaurants');
    await tester.pumpAndSettle();
    expect(find.text(CategoryStrings.noCategoriesFound), findsOneWidget);

    await tester.enterText(search, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text(CategoryStrings.noCategoriesFound), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-clear-search-expense')),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-clear-search-expense')),
    );
    expect(find.text('Food & Dining'), findsOneWidget);

    await tester.enterText(search, 'Salary');
    await tester.pumpAndSettle();
    expect(find.text(CategoryStrings.noCategoriesFound), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-type-tab-income')),
    );
    expect(
      find.byKey(ValueKey('category-row-${DefaultCategories.salaryId}')),
      findsOneWidget,
    );
    expect(find.text(CategoryStrings.noCategoriesFound), findsNothing);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-type-tab-expense')),
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-filter-button')),
    );
    expect(find.text(CategoryStrings.filters), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-status-filter-inactive')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-filter-apply')),
    );
    expect(find.text('Food & Dining'), findsNothing);
    expect(find.text(CategoryStrings.noMatchingCategories), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-type-tab-income')),
    );
    expect(find.text('Salary'), findsNothing);
    expect(find.text(CategoryStrings.noMatchingCategories), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-type-tab-expense')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-clear-filters-expense')),
    );
    expect(find.text('Food & Dining'), findsOneWidget);
  });

  testWidgets('system back closes category filters overlay before popping', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: '/');
    GoRouter.of(tester.element(find.text('home'))).push(AppRoutes.categories);
    await tester.pumpAndSettle();

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-filter-button')),
    );
    expect(find.byKey(const ValueKey('category-filter-apply')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('category-filter-apply')), findsNothing);
    expect(find.byType(CategoriesPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CategoriesPage), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('Add category validates name, picks icon and color, and saves', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(tester, find.byKey(const ValueKey('category-add-button')));

    final dialog = find.byType(Dialog);
    expect(dialog, findsOneWidget);
    expect(find.byKey(const ValueKey('category-form-dialog')), findsOneWidget);
    expect(find.text(CategoryStrings.addExpenseCategory), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-form-type-expense')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    final dialogBadges = tester.widgetList<AppIconBadge>(
      find.descendant(of: dialog, matching: find.byType(AppIconBadge)),
    );
    expect(
      dialogBadges.any(
        (badge) =>
            badge.icon != Icons.close_rounded &&
            !badge.circle &&
            badge.borderRadius == AppDim.rM,
      ),
      isTrue,
    );
    final iconPreview = tester.widget<Container>(
      find.byKey(const ValueKey('category-icon-preview')),
    );
    final iconPreviewDecoration = iconPreview.decoration as BoxDecoration;
    expect(
      iconPreviewDecoration.borderRadius,
      BorderRadius.circular(AppDim.rM),
    );
    expect(iconPreviewDecoration.shape, BoxShape.rectangle);
    final descriptionField = tester.widget<AppTextField>(
      find.byKey(const ValueKey('category-description-field')),
    );
    expect(descriptionField.maxLength, Category.maxDescriptionLength);
    expect(Category.maxDescriptionLength, 60);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );
    expect(find.text(CategoryStrings.nameRequired), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('category-name-field')),
      'Pet care',
    );
    await tester.enterText(
      find.byKey(const ValueKey('category-description-field')),
      'Vet and food',
    );
    await tester.pump();

    await tapVisible(tester, find.byKey(const ValueKey('category-icon-field')));
    final iconOption = find.byKey(const ValueKey('category-icon-food'));
    final iconOptionContainer = tester.widget<Container>(
      find.descendant(of: iconOption, matching: find.byType(Container)).first,
    );
    final iconOptionDecoration =
        iconOptionContainer.decoration as BoxDecoration;
    expect(iconOptionDecoration.borderRadius, BorderRadius.circular(AppDim.rM));
    expect(iconOptionDecoration.shape, BoxShape.rectangle);
    await tapVisible(tester, iconOption);

    final colorHex = colorHexOptions.first;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-color-field')),
    );
    await tapVisible(tester, find.byKey(ValueKey('category-color-$colorHex')));

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );

    expect(find.text(CategoryStrings.categories), findsOneWidget);
    expect(find.text('Pet care'), findsOneWidget);

    final saved = (await categories.getAll(
      includeInactive: true,
    )).firstWhere((category) => category.name == 'Pet care');
    expect(saved.type, CategoryType.expense);
    expect(saved.icon, 'food');
    expect(sameWalletColor(saved.color, colorHex), isTrue);
    expect(saved.description, 'Vet and food');
    expect(saved.parentId, isNull);
    expect(
      find.byKey(const ValueKey('category-no-custom-expense')),
      findsNothing,
    );
  });

  testWidgets('Details deactivates and activates parent with confirmations', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(
      tester,
      find.byKey(ValueKey('category-row-${DefaultCategories.foodAndDiningId}')),
    );

    expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
    expect(find.text(CategoryStrings.usedInTransactions(0)), findsOneWidget);
    expect(
      find.text(CategoryStrings.subcategories.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text('Restaurants'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-deactivate-button')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('category-actions-menu')), findsNothing);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-deactivate-button')),
    );

    expect(
      find.text(CategoryStrings.deactivateCategoryTitle('Food & Dining')),
      findsOneWidget,
    );
    expect(find.text(CategoryStrings.deactivateCategoryBody), findsOneWidget);
    expect(
      find.text(CategoryStrings.deactivateCategoryParentBody),
      findsOneWidget,
    );
    await tapVisible(tester, find.text(CategoryStrings.deactivate));

    expect(
      find.text(CategoryStrings.categoryDeactivated('Food & Dining')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('category-activate-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('category-add-subcategory-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('category-deactivate-button')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-actions-menu')), findsNothing);
    expect(
      (await categories.getById(DefaultCategories.foodAndDiningId))?.isActive,
      isFalse,
    );
    expect(
      (await categories.getById(DefaultCategories.coffeeId))?.isActive,
      isTrue,
    );
    final active = await categories.getAll(type: CategoryType.expense);
    expect(active.any((c) => c.id == DefaultCategories.coffeeId), isFalse);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-activate-button')),
    );
    expect(
      find.text(CategoryStrings.activateCategoryTitle('Food & Dining')),
      findsOneWidget,
    );
    await tapVisible(tester, find.text(CategoryStrings.activate));
    expect(
      find.text(CategoryStrings.categoryActivated('Food & Dining')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('category-add-subcategory-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('category-deactivate-button')),
      findsOneWidget,
    );
    final restored = await categories.getAll(type: CategoryType.expense);
    expect(restored.any((c) => c.id == DefaultCategories.coffeeId), isTrue);
  });

  testWidgets('Add subcategory uses compact dialog without parent field', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(
      tester,
      find.byKey(ValueKey('category-row-${DefaultCategories.foodAndDiningId}')),
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-add-subcategory-button')),
    );
    final dialog = find.byType(Dialog);
    expect(dialog, findsOneWidget);
    expect(
      tester.widget<Dialog>(dialog).shape,
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDim.rM)),
    );
    final parent = (await categories.getById(
      DefaultCategories.foodAndDiningId,
    ))!;
    final headerBadges = tester.widgetList<AppIconBadge>(
      find.descendant(of: dialog, matching: find.byType(AppIconBadge)),
    );
    expect(
      headerBadges.any(
        (badge) =>
            badge.icon == categoryIconFor(parent) &&
            badge.color == categoryColorFor(parent) &&
            !badge.circle &&
            badge.borderRadius == AppDim.rM,
      ),
      isTrue,
    );
    expect(
      find.descendant(
        of: dialog,
        matching: find.text(CategoryStrings.addSubcategory),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Food & Dining')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('category-form-type-expense')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('category-description-field')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-name-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('category-icon-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('category-color-field')), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );
    expect(find.text(CategoryStrings.nameRequired), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('category-name-field')),
      'Pet care',
    );
    await tester.pump();
    await tapVisible(tester, find.byKey(const ValueKey('category-icon-field')));
    await tapVisible(tester, find.byKey(const ValueKey('category-icon-food')));
    final colorHex = colorHexOptions.first;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-color-field')),
    );
    await tapVisible(tester, find.byKey(ValueKey('category-color-$colorHex')));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );

    expect(find.byType(Dialog), findsNothing);
    expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
    expect(find.text('Pet care'), findsOneWidget);
    final child = (await categories.getAll(includeInactive: true)).firstWhere(
      (category) =>
          category.name == 'Pet care' &&
          category.parentId == DefaultCategories.foodAndDiningId,
    );
    expect(child.description, isNull);
    expect(child.icon, 'food');
    expect(sameWalletColor(child.color, colorHex), isTrue);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-edit-button')),
    );
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text(CategoryStrings.editExpenseCategory), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-form-type-expense')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('category-description-field')),
      findsOneWidget,
    );
  });

  testWidgets('List card add subcategory action opens compact dialog', (
    tester,
  ) async {
    await pumpApp(tester);
    final card = find.byKey(
      ValueKey('category-card-${DefaultCategories.foodAndDiningId}'),
    );
    final menu = find.descendant(
      of: card,
      matching: find.byTooltip(CategoryStrings.categoryActions),
    );
    await tapVisible(tester, menu);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-action-addSubcategory')),
    );

    final dialog = find.byType(Dialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text(CategoryStrings.addSubcategory),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Food & Dining')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('category-name-field')),
      'Snacks',
    );
    await tester.pump();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );

    expect(find.byType(Dialog), findsNothing);
    final child = (await categories.getAll(
      includeInactive: true,
    )).firstWhere((category) => category.name == 'Snacks');
    expect(child.parentId, DefaultCategories.foodAndDiningId);
    expect(find.text(CategoryStrings.categories), findsOneWidget);
  });

  testWidgets('Delete from details confirms and returns to list', (
    tester,
  ) async {
    final petCare = await categories.create(
      Category(name: 'Pet care', type: CategoryType.expense),
    );
    await pumpApp(tester);
    await tapVisible(
      tester,
      find.byKey(ValueKey('category-row-${petCare.id}')),
    );
    expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-actions-menu')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-action-delete')),
    );
    expect(
      find.text(CategoryStrings.deleteCategoryTitle('Pet care')),
      findsOneWidget,
    );
    expect(find.text(CategoryStrings.deleteCategoryBody), findsOneWidget);
    await tapVisible(
      tester,
      find.widgetWithText(ElevatedButton, AppStrings.delete),
    );

    expect(find.text(CategoryStrings.categories), findsOneWidget);
    expect(
      find.text(CategoryStrings.categoryDeleted('Pet care')),
      findsOneWidget,
    );
    expect(await categories.getById(petCare.id), isNull);
  });

  testWidgets('Inactive category shows direct Delete app bar action', (
    tester,
  ) async {
    final petCare = await categories.create(
      Category(name: 'Pet care', type: CategoryType.expense),
    );
    await categories.setActive(petCare.id, isActive: false);

    await pumpApp(tester);
    final row = find.byKey(ValueKey('category-row-${petCare.id}'));
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('category-list-expense')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, row);
    expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-delete-button')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('category-actions-menu')), findsNothing);
    expect(
      find.byKey(const ValueKey('category-deactivate-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('category-activate-button')),
      findsOneWidget,
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-delete-button')),
    );
    expect(
      find.text(CategoryStrings.deleteCategoryTitle('Pet care')),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.widgetWithText(ElevatedButton, AppStrings.delete),
    );
    expect(find.text(CategoryStrings.categories), findsOneWidget);
    expect(await categories.getById(petCare.id), isNull);
  });

  testWidgets('Used category shows transaction count and hides Delete', (
    tester,
  ) async {
    final wallet = await wallets.create(
      Wallet(
        name: 'Cash',
        type: WalletType.cash,
        openingBalance: 100000,
        currencyCode: 'INR',
      ),
    );
    final gym = await categories.create(
      Category(name: 'Gym', type: CategoryType.expense),
    );
    await transactions.create(
      TransactionRecord(
        type: TransactionType.expense,
        title: 'Membership',
        amount: 5000,
        currencyCode: 'INR',
        categoryId: gym.id,
        walletId: wallet.id,
        transactionDate: now,
      ),
    );

    await pumpApp(tester, initialLocation: AppRoutes.categoryDetails(gym.id));
    expect(find.text(CategoryStrings.usedInTransactions(1)), findsOneWidget);
    expect(find.byKey(const ValueKey('category-actions-menu')), findsNothing);
    expect(find.byKey(const ValueKey('category-delete-button')), findsNothing);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-deactivate-button')),
    );
    expect(
      find.text(CategoryStrings.deactivateCategoryTitle('Gym')),
      findsOneWidget,
    );
    // Cancel without deactivating so the edit check stays simple.
    await tapVisible(tester, find.text(AppStrings.cancel));

    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-edit-button')),
    );
    expect(find.text(CategoryStrings.editExpenseCategory), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-form-type-expense')),
      findsNothing,
    );
  });

  testWidgets(
    'Main category edit dialog shows description and hides parent field',
    (tester) async {
      final custom = await categories.create(
        Category(
          name: 'Pet care',
          type: CategoryType.expense,
          description: 'Vet and food',
        ),
      );
      await pumpApp(tester);
      final row = find.byKey(ValueKey('category-row-${custom.id}'));
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('category-list-expense')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, row);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-edit-button')),
      );
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text(CategoryStrings.editExpenseCategory), findsOneWidget);
      expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
      final descriptionField = tester.widget<AppTextField>(
        find.byKey(const ValueKey('category-description-field')),
      );
      expect(descriptionField.controller?.text, 'Vet and food');
      await tester.enterText(
        find.byKey(const ValueKey('category-description-field')),
        'Updated description',
      );
      await tester.pump();
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-save-button')),
      );
      expect(find.byType(Dialog), findsNothing);
      expect(
        (await categories.getById(custom.id))?.description,
        'Updated description',
      );
    },
  );

  testWidgets('Form title and type follow selected tab and edit context', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-type-tab-income')),
    );
    await tapVisible(tester, find.byKey(const ValueKey('category-add-button')));
    expect(find.text(CategoryStrings.addIncomeCategory), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-form-type-income')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('category-description-field')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('category-name-field')),
      'Bonus',
    );
    await tester.pump();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-save-button')),
    );

    final saved = (await categories.getAll(
      includeInactive: true,
    )).firstWhere((category) => category.name == 'Bonus');
    expect(saved.type, CategoryType.income);
    expect(saved.parentId, isNull);
    expect(find.text('Bonus'), findsOneWidget);

    await tapVisible(tester, find.byKey(ValueKey('category-row-${saved.id}')));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('category-edit-button')),
    );
    expect(find.text(CategoryStrings.editIncomeCategory), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-form-type-income')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('category-description-field')),
      findsOneWidget,
    );
  });

  testWidgets('Inactive parent hides Add subcategory from list and details', (
    tester,
  ) async {
    final parent = await categories.create(
      Category(name: 'Pets', type: CategoryType.expense),
    );
    await categories.setActive(parent.id, isActive: false);

    await pumpApp(tester);
    final card = find.byKey(ValueKey('category-card-${parent.id}'));
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('category-list-expense')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    final menu = find.descendant(
      of: card,
      matching: find.byTooltip(CategoryStrings.categoryActions),
    );
    await tapVisible(tester, menu);
    expect(
      find.byKey(const ValueKey('category-action-addSubcategory')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('category-action-toggleActive')),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byKey(ValueKey('category-row-${parent.id}')));
    expect(
      find.byKey(const ValueKey('category-add-subcategory-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('category-activate-button')),
      findsOneWidget,
    );
  });

  testWidgets(
    'Subcategory under inactive parent shows parent inactive notice',
    (tester) async {
      final parent = await categories.create(
        Category(name: 'Pets', type: CategoryType.expense),
      );
      final child = await categories.create(
        Category(
          name: 'Grooming',
          type: CategoryType.expense,
          parentId: parent.id,
        ),
      );
      await categories.setActive(parent.id, isActive: false);

      await pumpApp(
        tester,
        initialLocation: AppRoutes.categoryDetails(child.id),
      );
      expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
      expect(find.text('Pets'), findsOneWidget);
      expect(
        find.byKey(ValueKey('category-subcategory-card-${child.id}')),
        findsOneWidget,
      );
      expect(find.text(CategoryStrings.parentIsInactive), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(ValueKey('category-subcategory-menu-${child.id}')),
      );
      expect(
        find.byKey(const ValueKey('category-action-edit')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-action-toggleActive')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Subcategory cards show actions and delete returns to main category',
    (tester) async {
      final custom = await categories.create(
        Category(
          name: 'Pet care',
          type: CategoryType.expense,
          parentId: DefaultCategories.foodAndDiningId,
        ),
      );
      await pumpApp(
        tester,
        initialLocation: AppRoutes.categoryDetails(
          DefaultCategories.foodAndDiningId,
        ),
      );

      expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
      expect(
        find.byKey(
          ValueKey(
            'category-subcategory-card-${DefaultCategories.restaurantsId}',
          ),
        ),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(
          ValueKey(
            'category-subcategory-menu-${DefaultCategories.restaurantsId}',
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('category-action-edit')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-action-toggleActive')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('category-action-delete')),
        findsNothing,
      );
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      final card = find.byKey(
        ValueKey('category-subcategory-card-${custom.id}'),
      );
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('Pet care')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(CategoryStrings.sourceLabel(false)),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
        findsOneWidget,
      );

      await tapVisible(
        tester,
        find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-action-delete')),
      );
      expect(
        find.text(CategoryStrings.deleteCategoryTitle('Pet care')),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.widgetWithText(ElevatedButton, AppStrings.delete),
      );

      expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
      expect(await categories.getById(custom.id), isNull);
    },
  );

  testWidgets(
    'Subcategory card toggles active and edits inline without details screen',
    (tester) async {
      final custom = await categories.create(
        Category(
          name: 'Grooming',
          type: CategoryType.expense,
          parentId: DefaultCategories.foodAndDiningId,
        ),
      );
      await pumpApp(
        tester,
        initialLocation: AppRoutes.categoryDetails(
          DefaultCategories.foodAndDiningId,
        ),
      );
      final card = find.byKey(
        ValueKey('category-subcategory-card-${custom.id}'),
      );
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tapVisible(
        tester,
        find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-action-toggleActive')),
      );
      expect(
        find.text(CategoryStrings.deactivateCategoryTitle('Grooming')),
        findsOneWidget,
      );
      await tapVisible(tester, find.text(CategoryStrings.deactivate));
      expect((await categories.getById(custom.id))?.isActive, isFalse);
      expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);

      await tapVisible(
        tester,
        find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-action-toggleActive')),
      );
      expect(
        find.text(CategoryStrings.activateCategoryTitle('Grooming')),
        findsOneWidget,
      );
      await tapVisible(tester, find.text(CategoryStrings.activate));
      expect((await categories.getById(custom.id))?.isActive, isTrue);

      await tapVisible(
        tester,
        find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-action-edit')),
      );
      final dialog = find.byType(Dialog);
      expect(dialog, findsOneWidget);
      expect(
        find.byKey(const ValueKey('category-form-dialog')),
        findsOneWidget,
      );
      expect(find.text(CategoryStrings.editSubcategory), findsOneWidget);
      expect(find.byKey(const ValueKey('category-parent-field')), findsNothing);
      expect(
        find.byKey(const ValueKey('category-description-field')),
        findsNothing,
      );
      final nameField = tester.widget<AppTextField>(
        find.byKey(const ValueKey('category-name-field')),
      );
      expect(nameField.controller?.text, 'Grooming');

      final parent = (await categories.getById(
        DefaultCategories.foodAndDiningId,
      ))!;
      final headerBadges = tester.widgetList<AppIconBadge>(
        find.descendant(of: dialog, matching: find.byType(AppIconBadge)),
      );
      expect(
        headerBadges.any(
          (badge) =>
              badge.icon == categoryIconFor(parent) &&
              badge.color == categoryColorFor(parent) &&
              !badge.circle &&
              badge.borderRadius == AppDim.rM,
        ),
        isTrue,
      );

      await tester.enterText(
        find.byKey(const ValueKey('category-name-field')),
        'Pet grooming',
      );
      await tester.pump();
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-icon-field')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-icon-food')),
      );
      final colorHex = colorHexOptions.first;
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-color-field')),
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('category-color-$colorHex')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('category-save-button')),
      );

      expect(find.byType(Dialog), findsNothing);
      expect(find.byKey(const ValueKey('category-form-dialog')), findsNothing);
      expect(find.text(CategoryStrings.categoryDetails), findsOneWidget);
      expect(find.text('Pet grooming'), findsOneWidget);
      final updated = await categories.getById(custom.id);
      expect(updated?.name, 'Pet grooming');
      expect(updated?.icon, 'food');
      expect(sameWalletColor(updated?.color, colorHex), isTrue);
      expect(updated?.parentId, DefaultCategories.foodAndDiningId);
      expect(updated?.description, isNull);
    },
  );

  testWidgets('Used subcategory hides delete action on its card', (
    tester,
  ) async {
    final wallet = await wallets.create(
      Wallet(
        name: 'Cash',
        type: WalletType.cash,
        openingBalance: 100000,
        currencyCode: 'INR',
      ),
    );
    final custom = await categories.create(
      Category(
        name: 'Grooming',
        type: CategoryType.expense,
        parentId: DefaultCategories.foodAndDiningId,
      ),
    );
    await transactions.create(
      TransactionRecord(
        type: TransactionType.expense,
        title: 'Grooming',
        amount: 5000,
        currencyCode: 'INR',
        categoryId: custom.id,
        walletId: wallet.id,
        transactionDate: now,
      ),
    );

    await pumpApp(
      tester,
      initialLocation: AppRoutes.categoryDetails(
        DefaultCategories.foodAndDiningId,
      ),
    );
    final card = find.byKey(ValueKey('category-subcategory-card-${custom.id}'));
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tapVisible(
      tester,
      find.byKey(ValueKey('category-subcategory-menu-${custom.id}')),
    );
    expect(find.byKey(const ValueKey('category-action-delete')), findsNothing);
    expect(find.byKey(const ValueKey('category-action-edit')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('category-action-toggleActive')),
      findsOneWidget,
    );
    expect(find.text(CategoryStrings.usedInTransactions(1)), findsWidgets);
  });

  testWidgets('Transactions header Categories button opens Categories', (
    tester,
  ) async {
    await pumpApp(tester, initialLocation: '/transactions');
    expect(
      find.byKey(const ValueKey('transactions-categories-button')),
      findsOneWidget,
    );
    expect(find.text(CategoryStrings.categories), findsOneWidget);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('transactions-categories-button')),
    );
    expect(find.text(CategoryStrings.categories), findsOneWidget);
    expect(find.byKey(const ValueKey('category-add-button')), findsOneWidget);
  });
}
