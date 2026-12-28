import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/page_dots.dart';
import 'package:avenlo/features/onboarding/presentation/constants/onboarding_strings.dart';

class OnboardingPanel extends StatelessWidget {
  const OnboardingPanel({
    super.key,
    required this.items,
    required this.index,
    required this.isLast,
    required this.onNext,
    required this.onPrevious,
    required this.onComplete,
  });

  final List<OnboardingItem> items;
  final int index;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final panelColor = context.isDark ? c.surface : c.background;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final cornerRadius = BorderRadius.vertical(
      top: Radius.circular(AppDim.rXL + AppDim.s),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -kMinFlingVelocity && !isLast) {
          onNext();
        } else if (velocity > kMinFlingVelocity && index > 0) {
          onPrevious();
        }
      },
      child: AppCard(
        color: panelColor,
        borderRadiusGeometry: cornerRadius,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppDim.l,
                      AppDim.xl,
                      AppDim.l,
                      AppDim.xs,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SlideTextSlot(
                          texts: [for (final item in items) item.title],
                          index: index,
                          style: context.text.headlineMedium,
                        ),
                        AppGap.vS,
                        _SlideTextSlot(
                          texts: [for (final item in items) item.subtitle],
                          index: index,
                          style: context.text.bodyLarge?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDim.l,
                    AppDim.l,
                    AppDim.l,
                    AppDim.l + bottomInset,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: PageDots(count: items.length, index: index),
                      ),
                      AppGap.vL,
                      AppButton.filled(
                        label: isLast
                            ? OnboardingStrings.getStarted
                            : OnboardingStrings.continueAction,
                        icon: isLast
                            ? Icons.rocket_launch_rounded
                            : Icons.arrow_forward_rounded,
                        iconPosition: AppIconPosition.right,
                        onPressed: isLast ? onComplete : onNext,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SizedBox(
                height: AppDim.borderWidth,
                child: ColoredBox(color: c.border),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays out every page's text in the same slot so the panel height, dots and
/// button keep the same positions when the page changes or text is scaled.
class _SlideTextSlot extends StatelessWidget {
  const _SlideTextSlot({
    required this.texts,
    required this.index,
    required this.style,
  });

  final List<String> texts;
  final int index;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        for (var i = 0; i < texts.length; i++)
          SizedBox(
            width: double.infinity,
            child: AnimatedOpacity(
              opacity: i == index ? 1 : 0,
              duration: AppMotion.contentSwitch,
              curve: AppMotion.standardCurve,
              child: IgnorePointer(
                ignoring: i != index,
                child: ExcludeSemantics(
                  excluding: i != index,
                  child: Text(
                    texts[i],
                    textAlign: TextAlign.center,
                    style: style,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
