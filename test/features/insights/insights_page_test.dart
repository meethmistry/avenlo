import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';
import 'package:avenlo/features/insights/presentation/pages/insights_page.dart';

void main() {
  testWidgets('analytics tab placeholder uses analytics title and icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const InsightsPage()),
    );

    expect(find.byType(PlaceholderPage), findsOneWidget);
    expect(find.widgetWithText(AppBar, AppStrings.analytics), findsOneWidget);
    expect(find.byIcon(Icons.analytics_outlined), findsOneWidget);
    expect(
      find.text(AppStrings.comingSoon(AppStrings.analytics)),
      findsOneWidget,
    );
  });
}
