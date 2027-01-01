import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';
import 'package:avenlo/shared/finance/wallet_activity.dart';
import 'package:avenlo/shared/finance/wallet_activity_filters.dart';
import 'package:avenlo/shared/finance/wallet_activity_period.dart';

Widget _wrap({required Widget child, ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

const _counts = <WalletActivityFilter, int>{
  WalletActivityFilter.all: 12,
  WalletActivityFilter.income: 3,
  WalletActivityFilter.expense: 5,
  WalletActivityFilter.transfers: 4,
  WalletActivityFilter.categories: 8,
};

void main() {
  testWidgets('renders the period with a filter icon in the same row', (
    tester,
  ) async {
    final month = WalletActivityPeriod.monthBounds(DateTime(2026, 12, 18));
    var selection = const WalletActivityFilterSelection.all();
    var previousTapped = 0;
    var nextTapped = 0;
    var periodTapped = 0;

    await tester.pumpWidget(
      _wrap(
        child: StatefulBuilder(
          builder: (context, setState) => WalletActivityFiltersBar(
            selection: selection,
            fromDate: month.fromDate,
            toDate: month.toDate,
            filterCounts: _counts,
            onSelectionChanged: (value) => setState(() => selection = value),
            onPreviousMonth: () => previousTapped++,
            onNextMonth: () => nextTapped++,
            onPickDateRange: () => periodTapped++,
          ),
        ),
      ),
    );

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('1 – 31 Dec'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('activity-filter-button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('activity-filter-segments')),
      findsNothing,
    );
    expect(find.text(FinanceStrings.all), findsNothing);

    await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
    await tester.pumpAndSettle();

    expect(find.text(FinanceStrings.all), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text(FinanceStrings.categories), findsOneWidget);
    expect(find.text('12 transactions'), findsOneWidget);
    expect(find.text('3 transactions'), findsOneWidget);
    expect(find.text('5 transactions'), findsOneWidget);
    expect(find.text('4 transactions'), findsOneWidget);
    expect(find.text('8 transactions'), findsOneWidget);
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    expect(find.byIcon(Icons.south_west_rounded), findsOneWidget);
    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
    expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
    expect(find.byIcon(Icons.category_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('activity-filter-expense')));
    await tester.pumpAndSettle();
    expect(selection.isAll, isTrue);
    await tester.tap(find.byKey(const ValueKey('activity-filter-apply')));
    await tester.pumpAndSettle();
    expect(selection.filters, {WalletActivityFilter.expense});
    expect(find.text(FinanceStrings.all), findsNothing);

    await tester.tap(find.byKey(const ValueKey('activity-period-previous')));
    await tester.tap(find.byKey(const ValueKey('activity-period-next')));
    await tester.tap(find.byKey(const ValueKey('activity-period-button')));
    await tester.pumpAndSettle();
    expect(previousTapped, 1);
    expect(nextTapped, 1);
    expect(periodTapped, 1);
  });

  testWidgets('supports selecting multiple activity types and reset', (
    tester,
  ) async {
    var selection = const WalletActivityFilterSelection.all();

    await tester.pumpWidget(
      _wrap(
        child: StatefulBuilder(
          builder: (context, setState) => WalletActivityFiltersBar(
            selection: selection,
            filterCounts: _counts,
            onSelectionChanged: (value) => setState(() => selection = value),
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filterButton = find.byKey(const ValueKey('activity-filter-button'));
    await tester.tap(filterButton);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('activity-filter-income')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('activity-filter-expense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('activity-filter-apply')));
    await tester.pumpAndSettle();
    expect(selection.filters, {
      WalletActivityFilter.income,
      WalletActivityFilter.expense,
    });
    expect(selection.categoryIds, isEmpty);

    await tester.tap(filterButton);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('activity-filter-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('activity-filter-apply')));
    await tester.pumpAndSettle();
    expect(selection.isAll, isTrue);
  });

  testWidgets(
    'shows custom range labels and fits small screens in dark theme',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final from = DateTime(2026, 9, 5).millisecondsSinceEpoch;
      final to = DateTime(2026, 9, 20).millisecondsSinceEpoch;

      await tester.pumpWidget(
        _wrap(
          theme: AppTheme.dark,
          child: WalletActivityFiltersBar(
            selection: WalletActivityFilterSelection.fromFilter(
              WalletActivityFilter.expense,
            ),
            fromDate: from,
            toDate: to,
            onSelectionChanged: (_) {},
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('September 2026'), findsOneWidget);
      expect(find.text('5 – 20 Sep'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('supports selecting multiple filters through the dialog', (
    tester,
  ) async {
    var selection = const WalletActivityFilterSelection.all();

    await tester.pumpWidget(
      _wrap(
        child: StatefulBuilder(
          builder: (context, setState) => WalletActivityFiltersBar(
            selection: selection,
            onSelectionChanged: (value) => setState(() => selection = value),
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filterButton = find.byKey(const ValueKey('activity-filter-button'));
    for (final filter in const [
      WalletActivityFilter.income,
      WalletActivityFilter.expense,
      WalletActivityFilter.transfers,
    ]) {
      await tester.tap(filterButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('activity-filter-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('activity-filter-${filter.name}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('activity-filter-apply')));
      await tester.pumpAndSettle();
      expect(selection.filters, {filter});
    }
  });

  testWidgets(
    'category picker only shows income categories when income is selected',
    (tester) async {
      final salary = Category(
        id: 'income-salary',
        name: 'Salary',
        type: CategoryType.income,
      );
      final food = Category(
        id: 'expense-food',
        name: 'Food & Dining',
        type: CategoryType.expense,
      );

      var selection = const WalletActivityFilterSelection.all();

      await tester.pumpWidget(
        _wrap(
          child: StatefulBuilder(
            builder: (context, setState) => WalletActivityFiltersBar(
              selection: selection,
              categories: [salary, food],
              onSelectionChanged: (value) => setState(() => selection = value),
              onPreviousMonth: () {},
              onNextMonth: () {},
              onPickDateRange: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('activity-filter-income')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('activity-filter-categories')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('activity-category-card')),
        findsOneWidget,
      );
      expect(find.text('Salary'), findsWidgets);
      expect(find.text('Food & Dining'), findsNothing);
      expect(
        find.byKey(const ValueKey('activity-category-apply')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'category picker only shows expense categories when expense is selected',
    (tester) async {
      final salary = Category(
        id: 'income-salary',
        name: 'Salary',
        type: CategoryType.income,
      );
      final food = Category(
        id: 'expense-food',
        name: 'Food & Dining',
        type: CategoryType.expense,
      );

      await tester.pumpWidget(
        _wrap(
          child: WalletActivityFiltersBar(
            selection: const WalletActivityFilterSelection(
              filters: {WalletActivityFilter.expense},
            ),
            categories: [salary, food],
            onSelectionChanged: (_) {},
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('activity-filter-categories')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Food & Dining'), findsWidgets);
      expect(find.text('Salary'), findsNothing);
    },
  );

  testWidgets(
    'both types show separated category sections and allow main/sub selection',
    (tester) async {
      final month = WalletActivityPeriod.monthBounds(DateTime(2026, 12, 18));
      final salary = Category(
        id: 'income-salary',
        name: 'Salary',
        type: CategoryType.income,
        sortOrder: 0,
      );
      final food = Category(
        id: 'expense-food',
        name: 'Food & Dining',
        type: CategoryType.expense,
        sortOrder: 0,
      );
      final groceries = Category(
        id: 'expense-groceries',
        name: 'Groceries',
        type: CategoryType.expense,
        parentId: food.id,
        sortOrder: 0,
      );
      final restaurants = Category(
        id: 'expense-restaurants',
        name: 'Restaurants',
        type: CategoryType.expense,
        parentId: food.id,
        sortOrder: 1,
      );
      final activities = [
        WalletActivity(
          id: 'income-1',
          type: WalletActivityType.income,
          date: month.fromDate,
          amount: 100000,
          currencyCode: 'INR',
          title: 'Monthly salary',
          categoryId: salary.id,
          categoryName: salary.name,
        ),
        WalletActivity(
          id: 'expense-1',
          type: WalletActivityType.expense,
          date: month.fromDate,
          amount: 5000,
          currencyCode: 'INR',
          title: 'Weekly groceries',
          categoryId: groceries.id,
          categoryParentId: food.id,
          categoryName: groceries.name,
        ),
        WalletActivity(
          id: 'expense-2',
          type: WalletActivityType.expense,
          date: month.fromDate,
          amount: 2000,
          currencyCode: 'INR',
          title: 'Dinner',
          categoryId: restaurants.id,
          categoryParentId: food.id,
          categoryName: restaurants.name,
        ),
      ];

      var selection = const WalletActivityFilterSelection.all();

      await tester.pumpWidget(
        _wrap(
          child: StatefulBuilder(
            builder: (context, setState) => WalletActivityFiltersBar(
              selection: selection,
              activities: activities,
              categories: [salary, food, groceries, restaurants],
              filterCounts: const {
                WalletActivityFilter.all: 3,
                WalletActivityFilter.income: 1,
                WalletActivityFilter.expense: 2,
                WalletActivityFilter.transfers: 0,
                WalletActivityFilter.categories: 3,
              },
              onSelectionChanged: (value) => setState(() => selection = value),
              onPreviousMonth: () {},
              onNextMonth: () {},
              onPickDateRange: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('activity-filter-income')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('activity-filter-expense')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('activity-filter-categories')),
      );
      await tester.pumpAndSettle();

      expect(find.text(FinanceStrings.incomeCategories), findsOneWidget);
      expect(find.text(FinanceStrings.expenseCategories), findsOneWidget);
      expect(find.text('Salary'), findsWidgets);
      expect(find.text('Food & Dining'), findsWidgets);

      // Select an income main category.
      await tester.tap(find.byKey(ValueKey('activity-category-${salary.id}')));
      await tester.pumpAndSettle();

      // Open the expense main category and select one subcategory.
      await tester.tap(
        find.byKey(ValueKey('activity-category-rail-${food.id}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('activity-category-${groceries.id}')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-category-apply')));
      await tester.pumpAndSettle();

      expect(selection.filters, {
        WalletActivityFilter.income,
        WalletActivityFilter.expense,
        WalletActivityFilter.categories,
      });
      expect(selection.categoryIds, {salary.id, groceries.id});
      expect(selection.matches(activities[0]), isTrue);
      expect(selection.matches(activities[1]), isTrue);
      expect(selection.matches(activities[2]), isFalse);
      expect(
        find.byKey(const ValueKey('activity-category-card')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('activity-filter-card')), findsNothing);
    },
  );

  testWidgets(
    'category picker shows selected count and lets user unselect categories',
    (tester) async {
      final salary = Category(
        id: 'income-salary',
        name: 'Salary',
        type: CategoryType.income,
      );
      final food = Category(
        id: 'expense-food',
        name: 'Food & Dining',
        type: CategoryType.expense,
        sortOrder: 0,
      );
      final groceries = Category(
        id: 'expense-groceries',
        name: 'Groceries',
        type: CategoryType.expense,
        parentId: food.id,
        sortOrder: 0,
      );
      var selection = WalletActivityFilterSelection(
        filters: const {
          WalletActivityFilter.expense,
          WalletActivityFilter.categories,
        },
        categoryIds: {food.id, groceries.id},
      );

      await tester.pumpWidget(
        _wrap(
          child: StatefulBuilder(
            builder: (context, setState) => WalletActivityFiltersBar(
              selection: selection,
              categories: [salary, food, groceries],
              onSelectionChanged: (value) => setState(() => selection = value),
              onPreviousMonth: () {},
              onNextMonth: () {},
              onPickDateRange: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('activity-filter-categories')),
      );
      await tester.pumpAndSettle();

      final countPill = find.byKey(
        const ValueKey('activity-category-selected-count'),
      );
      expect(
        find.descendant(of: countPill, matching: find.text('2 selected')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('activity-category-selected-${food.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('activity-category-selected-${groceries.id}')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(ValueKey('activity-category-selected-${food.id}')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: countPill, matching: find.text('1 selected')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('activity-category-selected-${food.id}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('activity-category-selected-${groceries.id}')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(ValueKey('activity-category-${food.id}')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: countPill, matching: find.text('2 selected')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(ValueKey('activity-category-selected-${groceries.id}')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: countPill, matching: find.text('1 selected')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('activity-category-apply')));
      await tester.pumpAndSettle();
      expect(selection.categoryIds, {food.id});
      expect(selection.filters, {
        WalletActivityFilter.expense,
        WalletActivityFilter.categories,
      });
    },
  );

  testWidgets(
    'category picker selected chips fit a small screen with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final food = Category(
        id: 'expense-food',
        name: 'Food & Dining',
        type: CategoryType.expense,
      );
      final groceries = Category(
        id: 'expense-groceries',
        name: 'Groceries',
        type: CategoryType.expense,
        parentId: food.id,
      );
      final restaurants = Category(
        id: 'expense-restaurants',
        name: 'Restaurants',
        type: CategoryType.expense,
        parentId: food.id,
      );

      await tester.pumpWidget(
        _wrap(
          child: WalletActivityFiltersBar(
            selection: WalletActivityFilterSelection(
              filters: const {
                WalletActivityFilter.expense,
                WalletActivityFilter.categories,
              },
              categoryIds: {food.id, groceries.id, restaurants.id},
            ),
            categories: [food, groceries, restaurants],
            onSelectionChanged: (_) {},
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('activity-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('activity-filter-categories')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('activity-category-selected-count')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('handles a cross-month custom range', (tester) async {
    final from = AppDateBounds.startOfDayMillis(DateTime(2026, 11, 28));
    final to = AppDateBounds.endOfDayMillis(DateTime(2026, 12, 4));

    await tester.pumpWidget(
      _wrap(
        child: WalletActivityFiltersBar(
          selection: const WalletActivityFilterSelection.all(),
          fromDate: from,
          toDate: to,
          onSelectionChanged: (_) {},
          onPreviousMonth: () {},
          onNextMonth: () {},
          onPickDateRange: () {},
        ),
      ),
    );

    expect(find.text(FinanceStrings.customRange), findsOneWidget);
    expect(find.text('Nov 28, 2026 – Dec 4, 2026'), findsOneWidget);
  });
}
