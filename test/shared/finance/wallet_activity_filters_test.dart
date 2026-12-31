import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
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

void main() {
  testWidgets('renders segmented filters and the current month period', (
    tester,
  ) async {
    final month = WalletActivityPeriod.monthBounds(DateTime(2026, 12, 18));
    var selectedFilter = WalletActivityFilter.all;
    var previousTapped = 0;
    var nextTapped = 0;
    var periodTapped = 0;

    await tester.pumpWidget(
      _wrap(
        child: StatefulBuilder(
          builder: (context, setState) => WalletActivityFiltersBar(
            filter: selectedFilter,
            fromDate: month.fromDate,
            toDate: month.toDate,
            onFilterChanged: (filter) =>
                setState(() => selectedFilter = filter),
            onPreviousMonth: () => previousTapped++,
            onNextMonth: () => nextTapped++,
            onPickDateRange: () => periodTapped++,
          ),
        ),
      ),
    );

    expect(find.text(FinanceStrings.all), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text(FinanceStrings.transfers), findsOneWidget);
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    expect(find.byIcon(Icons.south_west_rounded), findsOneWidget);
    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
    expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('1 – 31 Dec'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('activity-filter-expense')));
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.expense);

    await tester.tap(find.byKey(const ValueKey('activity-period-previous')));
    await tester.tap(find.byKey(const ValueKey('activity-period-next')));
    await tester.tap(find.byKey(const ValueKey('activity-period-button')));
    await tester.pumpAndSettle();
    expect(previousTapped, 1);
    expect(nextTapped, 1);
    expect(periodTapped, 1);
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
            filter: WalletActivityFilter.expense,
            fromDate: from,
            toDate: to,
            onFilterChanged: (_) {},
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

  testWidgets('swipes between activity filter segments', (tester) async {
    var selectedFilter = WalletActivityFilter.all;

    await tester.pumpWidget(
      _wrap(
        child: StatefulBuilder(
          builder: (context, setState) => WalletActivityFiltersBar(
            filter: selectedFilter,
            onFilterChanged: (filter) =>
                setState(() => selectedFilter = filter),
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDateRange: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final segments = find.byKey(const ValueKey('activity-filter-segments'));
    await tester.fling(segments, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.income);

    await tester.fling(segments, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.expense);

    await tester.fling(segments, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.transfers);

    await tester.fling(segments, const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.transfers);

    await tester.fling(segments, const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(selectedFilter, WalletActivityFilter.expense);
  });

  testWidgets('handles a cross-month custom range', (tester) async {
    final from = AppDateBounds.startOfDayMillis(DateTime(2026, 11, 28));
    final to = AppDateBounds.endOfDayMillis(DateTime(2026, 12, 4));

    await tester.pumpWidget(
      _wrap(
        child: WalletActivityFiltersBar(
          filter: WalletActivityFilter.all,
          fromDate: from,
          toDate: to,
          onFilterChanged: (_) {},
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
