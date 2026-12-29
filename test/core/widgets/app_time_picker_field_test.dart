import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_time_picker_field.dart';

void main() {
  testWidgets('displays the formatted time and invokes its tap callback', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppTimePickerField(
            label: 'Time',
            value: DateTime(2026, 12, 29, 16, 30),
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Time'), findsOneWidget);
    expect(find.text('4:30 PM'), findsOneWidget);
    await tester.tap(find.byType(AppTimePickerField));
    expect(tapped, isTrue);
  });

  testWidgets('shows placeholder and error state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppTimePickerField(
            label: 'Time',
            value: null,
            errorText: 'Please select a time',
            onTap: null,
          ),
        ),
      ),
    );

    expect(find.text('—'), findsOneWidget);
    expect(find.text('Please select a time'), findsOneWidget);
  });
}
