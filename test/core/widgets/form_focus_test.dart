import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';

void main() {
  testWidgets('text field clears focus when tapping anywhere outside', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              AppTextField(
                controller: controller,
                focusNode: focusNode,
                labelText: 'Name',
              ),
              const Expanded(child: SizedBox.expand()),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppTextField));
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.tapAt(const Offset(400, 500));
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
  });

  testWidgets(
    'opening a dropdown clears focus and the page still scrolls behind it',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = TextEditingController();
      final focusNode = FocusNode();
      final scrollController = ScrollController();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListView(
              controller: scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                AppTextField(
                  controller: controller,
                  focusNode: focusNode,
                  labelText: 'Name',
                ),
                AppDropdownField<String>(
                  label: 'Type',
                  value: null,
                  items: const {'a': 'Alpha', 'b': 'Beta'},
                  onChanged: (_) {},
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.byType(AppTextField));
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isFalse);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);

      // Tapping the anchor again closes the menu instead of reopening it.
      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsNothing);

      // Reopen and drag the page below the menu: the menu dismisses and the
      // page scrolls in the same gesture.
      await tester.tap(find.byType(AppDropdownField<String>));
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);

      final before = scrollController.offset;
      await tester.dragFrom(const Offset(700, 1100), const Offset(0, -250));
      await tester.pumpAndSettle();

      expect(find.text('Alpha'), findsNothing);
      expect(scrollController.offset, greaterThan(before));
    },
  );
}
