import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';

final _now = DateTime(2026, 12, 30);

Widget _host({
  ThemeData? theme,
  DateTimeRange? initialDateRange,
  required ValueChanged<AppDateRangeSelection?> onResult,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          key: const ValueKey('open-date-picker'),
          onPressed: () async {
            final result = await showAppDateRangePicker(
              context,
              initialDateRange: initialDateRange,
              now: _now,
            );
            onResult(result);
          },
          child: const Text('Open'),
        ),
      ),
    ),
  ),
);

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open-date-picker')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows date options and applies the selected preset', (
    tester,
  ) async {
    AppDateRangeSelection? result;
    await tester.pumpWidget(
      _host(
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (value) => result = value,
      ),
    );
    await _openPicker(tester);

    expect(find.text(AppStrings.date), findsOneWidget);
    expect(find.text(AppStrings.today), findsOneWidget);
    expect(find.text(AppStrings.thisWeek), findsOneWidget);
    expect(find.text(AppStrings.thisMonth), findsOneWidget);
    expect(find.text(AppStrings.lastMonth), findsOneWidget);
    expect(find.text(AppStrings.allTime), findsOneWidget);
    expect(find.text(AppStrings.custom), findsOneWidget);
    expect(find.text('30 Dec'), findsOneWidget);
    expect(find.text('28${AppStrings.rangeSeparator}30 Dec'), findsOneWidget);
    expect(find.text('1${AppStrings.rangeSeparator}31 Dec'), findsOneWidget);
    expect(find.text('1${AppStrings.rangeSeparator}30 Nov'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('date-option-today')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-range-apply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.range, DateTimeRange(start: _now, end: _now));
  });

  testWidgets('custom range picks days and applies an inclusive day count', (
    tester,
  ) async {
    AppDateRangeSelection? result;
    await tester.pumpWidget(
      _host(
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (value) => result = value,
      ),
    );
    await _openPicker(tester);

    await tester.tap(find.byKey(const ValueKey('date-option-custom')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.customRange), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('date-range-back')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-10')));
    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-24')));
    await tester.pumpAndSettle();

    expect(find.text('10 Dec 2026'), findsOneWidget);
    expect(find.text('24 Dec 2026'), findsOneWidget);
    expect(find.text('Apply - 15 days'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('date-range-apply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(
      result!.range,
      DateTimeRange(start: DateTime(2026, 12, 10), end: DateTime(2026, 12, 24)),
    );
  });

  testWidgets('custom reset clears dates and disables apply', (tester) async {
    AppDateRangeSelection? result;
    await tester.pumpWidget(
      _host(
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (value) => result = value,
      ),
    );
    await _openPicker(tester);

    await tester.tap(find.byKey(const ValueKey('date-option-custom')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-range-reset')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.startDate), findsOneWidget);
    expect(find.text(AppStrings.endDate), findsOneWidget);
    expect(find.text(AppStrings.apply), findsOneWidget);

    final applyButton = tester.widget<AppButton>(
      find.byKey(const ValueKey('date-range-apply')),
    );
    expect(applyButton.onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-5')));
    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-5')));
    await tester.pumpAndSettle();
    expect(find.text('Apply - 1 day'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('date-range-apply')));
    await tester.pumpAndSettle();
    expect(result?.range?.start, DateTime(2026, 12, 5));
    expect(result?.range?.end, DateTime(2026, 12, 5));
  });

  testWidgets('swipes between months in the custom calendar', (tester) async {
    await tester.pumpWidget(
      _host(
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (_) {},
      ),
    );
    await _openPicker(tester);

    await tester.tap(find.byKey(const ValueKey('date-option-custom')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    final calendar = find.byKey(const ValueKey('date-range-calendar'));
    await tester.fling(calendar, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);

    await tester.fling(calendar, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    await tester.fling(calendar, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
  });

  testWidgets('keeps the same dialog height across months', (tester) async {
    await tester.pumpWidget(
      _host(
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (_) {},
      ),
    );
    await _openPicker(tester);

    await tester.tap(find.byKey(const ValueKey('date-option-custom')));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('date-range-card'));
    final decemberHeight = tester.getSize(card).height;
    expect(find.text('December 2026'), findsOneWidget);

    // November 2026 spans six week rows.
    await tester.tap(find.byKey(const ValueKey('date-range-previous-month')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(tester.getSize(card).height, decemberHeight);

    // February 2027 spans four week rows.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('date-range-next-month')));
      await tester.pumpAndSettle();
    }
    expect(find.text('February 2027'), findsOneWidget);
    expect(tester.getSize(card).height, decemberHeight);
  });

  testWidgets(
    'custom step seeds dates from the selected preset after an initial range',
    (tester) async {
      await tester.pumpWidget(
        _host(
          initialDateRange: DateTimeRange(
            start: DateTime(2026, 12, 30),
            end: DateTime(2026, 12, 30),
          ),
          onResult: (_) {},
        ),
      );
      await _openPicker(tester);

      await tester.tap(find.byKey(const ValueKey('date-option-last-month')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('date-option-custom')));
      await tester.pumpAndSettle();

      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('1 Nov 2026'), findsOneWidget);
      expect(find.text('30 Nov 2026'), findsOneWidget);
      expect(find.text('Apply - 30 days'), findsOneWidget);
    },
  );

  testWidgets(
    'custom step seeds the current month after all time selection',
    (tester) async {
      await tester.pumpWidget(
        _host(
          initialDateRange: DateTimeRange(
            start: DateTime(2026, 12, 30),
            end: DateTime(2026, 12, 30),
          ),
          onResult: (_) {},
        ),
      );
      await _openPicker(tester);

      await tester.tap(find.byKey(const ValueKey('date-option-all-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('date-option-custom')));
      await tester.pumpAndSettle();

      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('1 Dec 2026'), findsOneWidget);
      expect(find.text('31 Dec 2026'), findsOneWidget);
      expect(find.text('Apply - 31 days'), findsOneWidget);
    },
  );

  testWidgets('all time returns an all-time selection', (tester) async {
    AppDateRangeSelection? result;
    await tester.pumpWidget(_host(onResult: (value) => result = value));
    await _openPicker(tester);

    expect(find.text(AppStrings.allTime), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('date-option-all-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-range-apply')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.isAllTime, isTrue);
    expect(result!.range, isNull);
  });

  testWidgets('fits a small screen with large text in dark theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      _host(
        theme: AppTheme.dark,
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
        ),
        onResult: (_) {},
      ),
    );
    await _openPicker(tester);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('date-option-custom')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-10')));
    await tester.tap(find.byKey(const ValueKey('date-range-day-2026-12-24')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
