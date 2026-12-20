import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:avenlo/features/settings/presentation/pages/settings_page.dart';
import 'package:avenlo/features/shell/presentation/pages/main_screen.dart';
import 'package:avenlo/features/splash/presentation/pages/splash_page.dart';
import 'app_routes.dart';
import 'app_transitions.dart';

abstract class AppRouter {
  static final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, s) {
          final seen = context.read<OnboardingCubit>().state;
          return AppTransitions.fade(
            s,
            SplashPage(
              nextRoute: seen ? AppRoutes.onboarding : AppRoutes.onboarding,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (_, s) =>
            AppTransitions.fade(s, const OnboardingPage()),
      ),
      // The 4 tabs live inside MainScreen (PageView), not in the router.
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (_, s) => AppTransitions.fade(s, const MainScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (_, s) => AppTransitions.slide(s, const SettingsPage()),
      ),
    ],
  );
}
