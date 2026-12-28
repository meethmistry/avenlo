import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/features/splash/presentation/cubit/splash_cubit.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key, required this.nextRoute});

  final String nextRoute;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SplashCubit()..start(),
      child: BlocListener<SplashCubit, SplashStatus>(
        listener: (context, status) {
          if (status == SplashStatus.ready) context.go(nextRoute);
        },
        child: const _SplashView(),
      ),
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final iconBrightness = context.isDark ? Brightness.light : Brightness.dark;

    // Status bar + navigation bar follow the splash color, so no strip of a
    // different color shows at the top or bottom of the screen.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: c.transparent,
        statusBarIconBrightness: iconBrightness,
        systemNavigationBarColor: c.splash,
        systemNavigationBarIconBrightness: iconBrightness,
      ),
      child: Scaffold(
        backgroundColor: c.splash,
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.splashReveal,
            curve: AppMotion.standardCurve,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(
                scale:
                    AppMotion.splashScaleStart + AppMotion.splashScaleRange * t,
                child: child,
              ),
            ),
            child: Image.asset(
              AppAssets.logo,
              width: AppDim.extraLargeLogoSize,
              height: AppDim.extraLargeLogoSize,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
