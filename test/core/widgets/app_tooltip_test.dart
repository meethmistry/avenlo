import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';

void main() {
  const triggerKey = ValueKey('app-tooltip-trigger');
  const message = 'Transfer';

  Finder bubbleFinder() => find
      .ancestor(of: find.text(message), matching: find.byType(Container))
      .first;

  Future<Rect> showTooltip(
    WidgetTester tester, {
    required Finder tooltipFinder,
  }) async {
    final state = tester.state<TooltipState>(tooltipFinder);
    expect(state.ensureTooltipVisible(), isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    return tester.getRect(bubbleFinder());
  }

  Widget buildApp({required Widget body, bool dark = false}) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(body: body),
    );
  }

  testWidgets(
    'shows the bubble above the trigger with an edge gap and centers it',
    (tester) async {
      await tester.pumpWidget(
        buildApp(
          body: Center(
            child: AppTooltip(
              message: message,
              child: SizedBox(
                key: triggerKey,
                width: AppDim.largeButtonHeight,
                height: AppDim.largeButtonHeight,
              ),
            ),
          ),
        ),
      );

      final triggerRect = tester.getRect(find.byKey(triggerKey));
      final bubbleRect = await showTooltip(
        tester,
        tooltipFinder: find.byType(Tooltip),
      );

      expect(triggerRect.top - bubbleRect.bottom, closeTo(AppDim.s, 0.01));
      expect(bubbleRect.center.dx, closeTo(triggerRect.center.dx, 0.01));
    },
  );

  testWidgets('keeps a horizontal screen margin near the right edge', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        body: Stack(
          children: [
            Positioned(
              right: 0,
              top: AppDim.xxl * 4,
              child: AppTooltip(
                message: message,
                child: SizedBox(
                  key: triggerKey,
                  width: AppDim.largeButtonHeight,
                  height: AppDim.largeButtonHeight,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final triggerRect = tester.getRect(find.byKey(triggerKey));
    final bubbleRect = await showTooltip(
      tester,
      tooltipFinder: find.byType(Tooltip),
    );

    expect(triggerRect.top - bubbleRect.bottom, closeTo(AppDim.s, 0.01));
    expect(bubbleRect.right, closeTo(800 - AppDim.m, 0.01));
    expect(bubbleRect.left, greaterThanOrEqualTo(AppDim.m));
  });

  testWidgets('flips below when there is no room above the trigger', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        body: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: AppDim.xxs),
            child: AppTooltip(
              message: message,
              child: SizedBox(
                key: triggerKey,
                width: AppDim.largeButtonHeight,
                height: AppDim.largeButtonHeight,
              ),
            ),
          ),
        ),
      ),
    );

    final triggerRect = tester.getRect(find.byKey(triggerKey));
    final bubbleRect = await showTooltip(
      tester,
      tooltipFinder: find.byType(Tooltip),
    );

    expect(bubbleRect.top - triggerRect.bottom, closeTo(AppDim.s, 0.01));
    expect(bubbleRect.center.dx, closeTo(triggerRect.center.dx, 0.01));
  });

  for (final dark in [false, true]) {
    testWidgets('uses theme-aware styling (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          dark: dark,
          body: Center(
            child: AppTooltip(
              message: message,
              child: SizedBox(
                key: triggerKey,
                width: AppDim.largeButtonHeight,
                height: AppDim.largeButtonHeight,
              ),
            ),
          ),
        ),
      );

      await showTooltip(tester, tooltipFinder: find.byType(Tooltip));
      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      final palette = dark ? AppPalette.dark : AppPalette.light;
      final decoration = tooltip.decoration! as BoxDecoration;

      expect(tooltip.preferBelow, isFalse);
      expect(tooltip.verticalOffset, AppDim.s);
      expect(tooltip.margin, EdgeInsets.zero);
      expect(decoration.color, palette.primary);
      expect(decoration.borderRadius, BorderRadius.circular(AppDim.rS));
      expect(tooltip.textStyle?.color, palette.onPrimary);
    });
  }
}
