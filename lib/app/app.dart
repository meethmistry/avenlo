import 'package:avenlo/core/utils/app_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/app/router/app_router.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';

class AvenloApp extends StatelessWidget {
  const AvenloApp({super.key});

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    AppSize.update(view.physicalSize / view.devicePixelRatio);
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => CurrencyCubit()),
        BlocProvider(create: (_) => OnboardingCubit()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, mode) => MaterialApp.router(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          routerConfig: AppRouter.router,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          builder: (context, child) {
            final c = context.colors;
            final icons = context.isDark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: icons,
                statusBarBrightness: context.isDark
                    ? Brightness.dark
                    : Brightness.light,
                systemNavigationBarColor: c.background,
                systemNavigationBarIconBrightness: icons,
              ),
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.2,
                child: child!,
              ),
            );
          },
        ),
      ),
    );
  }
}
