import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';

import '../../helpers/in_memory_storage.dart';

void main() {
  setUp(() {
    HydratedBloc.storage = InMemoryStorage({
      'CurrencyCubit': {'code': 'INR'},
    });
  });

  for (final dark in [false, true]) {
    testWidgets('overview app bar shows logo, title, subtitle and actions '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      final cubit = CurrencyCubit();
      addTearDown(cubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: const OverviewPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.appName.toUpperCase()), findsOneWidget);
      expect(find.text(AppStrings.allWalletsOnePlace), findsOneWidget);
      expect(find.byTooltip(AppStrings.notifications), findsOneWidget);
      expect(find.byTooltip(AppStrings.settings), findsOneWidget);

      final logo = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == AppAssets.logo,
      );
      expect(logo, findsOneWidget);

      final expectedIconColor = dark ? AppColors.white : AppColors.black;
      expect(
        tester
            .widget<Icon>(find.byIcon(Icons.notifications_none_rounded))
            .color,
        expectedIconColor,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.settings_outlined)).color,
        expectedIconColor,
      );

      final notifications = tester.getCenter(
        find.byTooltip(AppStrings.notifications),
      );
      final settings = tester.getCenter(find.byTooltip(AppStrings.settings));
      expect(notifications.dx, lessThan(settings.dx));
    });
  }

  testWidgets('notifications action opens the notifications route', (
    tester,
  ) async {
    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    final router = GoRouter(
      initialLocation: '/overview',
      routes: [
        GoRoute(path: '/overview', builder: (_, _) => const OverviewPage()),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const Scaffold(body: Text('Notifications route')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.notifications));
    await tester.pumpAndSettle();

    expect(find.text('Notifications route'), findsOneWidget);
  });

  testWidgets('overview app bar collapses and hides subtitle on scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 260);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.light, home: const OverviewPage()),
      ),
    );
    await tester.pumpAndSettle();

    final expandedHeight = tester.getSize(find.byType(AppBar)).height;
    expect(find.text(AppStrings.allWalletsOnePlace), findsOneWidget);
    final sliver = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(sliver.expandedHeight, greaterThan(sliver.toolbarHeight));
    expect(expandedHeight, sliver.expandedHeight);

    await tester.drag(find.byType(NestedScrollView), const Offset(0, -120));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.allWalletsOnePlace), findsNothing);
    expect(find.text(AppStrings.appName.toUpperCase()), findsOneWidget);
    expect(find.byTooltip(AppStrings.notifications), findsOneWidget);
    expect(find.byTooltip(AppStrings.settings), findsOneWidget);

    final collapsedHeight = tester.getSize(find.byType(AppBar)).height;
    expect(collapsedHeight, sliver.toolbarHeight);
    expect(collapsedHeight, lessThan(expandedHeight));
  });

  testWidgets('overview app bar fits compact screens at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final cubit = CurrencyCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.light, home: const OverviewPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.allWalletsOnePlace), findsOneWidget);
  });
}
