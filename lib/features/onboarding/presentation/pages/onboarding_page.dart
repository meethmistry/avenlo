import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_assets.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_panel.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  static const _items = <OnboardingItem>[
    OnboardingItem(
      image: AppAssets.onboarding1,
      title: AppStrings.onboardingTitle1,
      subtitle: AppStrings.onboardingSubtitle1,
    ),
    OnboardingItem(
      image: AppAssets.onboarding2,
      title: AppStrings.onboardingTitle2,
      subtitle: AppStrings.onboardingSubtitle2,
    ),
    OnboardingItem(
      image: AppAssets.onboarding3,
      title: AppStrings.onboardingTitle3,
      subtitle: AppStrings.onboardingSubtitle3,
    ),
  ];

  static const _pageDuration = Duration(milliseconds: 350);

  final _controller = PageController();
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  int _index = 0;

  bool get _isLast => _index == _items.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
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
      duration: _pageDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _previous() {
    _controller.previousPage(
      duration: _pageDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = MediaQuery.sizeOf(context);
    final heroHeight = size.height * (size.height < 700 ? 0.44 : 0.52);
    final heroColor = context.isDark ? Colors.black : c.surface;
    final panelColor = context.isDark ? c.surface : c.background;
    final navIconBrightness =
        context.isDark ? Brightness.light : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: navIconBrightness,
        statusBarBrightness:
            context.isDark ? Brightness.dark : Brightness.light,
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
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: heroHeight,
                child: OnboardingHero(
                  items: _items,
                  controller: _controller,
                  index: _index,
                  isLast: _isLast,
                  floatAnimation: _float,
                  onPageChanged: _onPageChanged,
                  onSkip: _complete,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                top: heroHeight - AppDim.xl,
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
          ),
        ),
      ),
    );
  }
}
