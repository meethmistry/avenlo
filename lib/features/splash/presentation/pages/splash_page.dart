import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_size.dart';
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
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        systemNavigationBarColor: c.splash,
        systemNavigationBarIconBrightness: iconBrightness,
      ),
      child: Scaffold(
        backgroundColor: c.splash,
        body: Stack(
          children: [
            const Center(child: _SplashBrand()),
            const Align(
              alignment: Alignment.bottomCenter,
              child: _SplashLoader(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Logo + app name (ALL CAPS) directly under it, fading / scaling in together.
class _SplashBrand extends StatelessWidget {
  const _SplashBrand();

  static const double _letterSpacing = 8;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            AppAssets.logo,
            width: AppDim.logoXL,
            height: AppDim.logoXL,
            fit: BoxFit.contain,
          ),
          SizedBox(height: AppSize.h(20)),
          // Trailing letter-spacing would push the text off-center, so the
          // same amount is added on the left to balance it.
          Padding(
            padding: const EdgeInsets.only(left: _letterSpacing),
            child: Text(
              AppStrings.appName.toUpperCase(),
              maxLines: 1,
              style: context.text.headlineMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: _letterSpacing,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom loading bar, used only by the splash screen.
/// Sits 10% of the screen height above the bottom edge and fills
/// left -> right in exactly [SplashCubit.duration].
class _SplashLoader extends StatelessWidget {
  const _SplashLoader();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // From MediaQuery (not AppSize.hp): correct even on a cold start, when
    // AppSize.init() may have read a 0 window size.
    final bottomGap = MediaQuery.sizeOf(context).height * 0.10;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(AppStrings.loadingData, style: context.text.bodySmall),
          AppGap.vS,
          SizedBox(
            width: AppSize.w(180),
            height: AppSize.sp(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: SplashCubit.duration,
              curve: Curves.easeInOutCubic,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(AppDim.rFull),
                child: Stack(
                  children: [
                    // track
                    Positioned.fill(
                      child: ColoredBox(
                        color: c.textPrimary.withValues(alpha: 0.12),
                      ),
                    ),
                    // fill (black in light theme, white in dark theme)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value,
                        child: ColoredBox(
                          color: c.textPrimary,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}