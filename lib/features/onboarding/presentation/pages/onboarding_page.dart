import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_panel.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';
import 'package:avenlo/features/onboarding/presentation/constants/onboarding_strings.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _items = <OnboardingItem>[
    OnboardingItem(
      image: AppAssets.onboarding1,
      title: OnboardingStrings.onboardingTitle1,
      subtitle: OnboardingStrings.onboardingSubtitle1,
    ),
    OnboardingItem(
      image: AppAssets.onboarding2,
      title: AppStrings.allWalletsOnePlace,
      subtitle: OnboardingStrings.onboardingSubtitle2,
    ),
    OnboardingItem(
      image: AppAssets.onboarding3,
      title: OnboardingStrings.onboardingTitle3,
      subtitle: OnboardingStrings.onboardingSubtitle3,
    ),
  ];

  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _items.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  void _complete() {
    context.read<OnboardingCubit>().complete();
    context.go(AppRoutes.home);
  }

  void _next() {
    if (_isLast) {
      _complete();
      return;
    }
    _controller.nextPage(
      duration: AppMotion.pageTransition,
      curve: AppMotion.standardCurve,
    );
  }

  void _previous() {
    _controller.previousPage(
      duration: AppMotion.pageTransition,
      curve: AppMotion.standardCurve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final topInset = MediaQuery.paddingOf(context).top;
    final heroColor = c.surface;
    final panelColor = context.isDark ? c.surface : c.background;
    final navIconBrightness = context.isDark
        ? Brightness.light
        : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: c.transparent,
        statusBarIconBrightness: navIconBrightness,
        statusBarBrightness: context.isDark
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: panelColor,
        systemNavigationBarIconBrightness: navIconBrightness,
      ),
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _index > 0) _previous();
        },
        child: Scaffold(
          backgroundColor: heroColor,
          body: LayoutBuilder(
            builder: (context, constraints) {
              // The skip row and artwork keep a minimum area even when large
              // text makes the panel scroll, so the sections never overlap.
              final maxPanelHeight =
                  constraints.maxHeight -
                  topInset -
                  AppDim.extraLargeLogoSize -
                  AppDim.l;
              return Column(
                children: [
                  Expanded(
                    child: OnboardingHero(
                      items: _items,
                      controller: _controller,
                      index: _index,
                      isLast: _isLast,
                      onPageChanged: _onPageChanged,
                      onSkip: _complete,
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: maxPanelHeight > AppDim.xxl
                          ? maxPanelHeight
                          : AppDim.xxl,
                    ),
                    child: OnboardingPanel(
                      items: _items,
                      index: _index,
                      isLast: _isLast,
                      onNext: _next,
                      onPrevious: _previous,
                      onComplete: _complete,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
