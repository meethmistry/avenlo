import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';
import 'package:avenlo/features/notifications/presentation/pages/notifications_page.dart';

void main() {
  testWidgets('notifications page uses the shared placeholder and bell icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const NotificationsPage()),
    );

    expect(find.byType(PlaceholderPage), findsOneWidget);
    expect(
      find.widgetWithText(AppBar, AppStrings.notifications),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byIcon(Icons.insights_outlined), findsNothing);
    expect(
      find.text(AppStrings.comingSoon(AppStrings.notifications)),
      findsOneWidget,
    );
  });
}
