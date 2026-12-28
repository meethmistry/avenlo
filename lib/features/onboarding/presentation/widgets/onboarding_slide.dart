import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/features/onboarding/presentation/constants/onboarding_strings.dart';

class OnboardingItem {
  const OnboardingItem({
    required this.image,
    required this.title,
    required this.subtitle,
  });

  final String image;
  final String title;
  final String subtitle;
}

class OnboardingHero extends StatelessWidget {
  const OnboardingHero({
    super.key,
    required this.items,
    required this.controller,
    required this.index,
    required this.isLast,
    required this.onPageChanged,
    required this.onSkip,
  });

  final List<OnboardingItem> items;
  final PageController controller;
  final int index;
  final bool isLast;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final c = context.colors;

    return ColoredBox(
      color: c.surface,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppDim.l,
              topInset + AppDim.xs,
              AppDim.l,
              AppDim.xs,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedOpacity(
                  opacity: isLast ? 0 : 1,
                  duration: AppMotion.quick,
                  child: IgnorePointer(
                    ignoring: isLast,
                    child: AppButton.filled(
                      label: OnboardingStrings.skip,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.small,
                      fullWidth: false,
                      onPressed: onSkip,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: controller,
              onPageChanged: onPageChanged,
              children: [
                for (final item in items)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppDim.l,
                      AppDim.xs,
                      AppDim.l,
                      AppDim.m,
                    ),
                    child: SizedBox.expand(
                      child: Image.asset(
                        item.image,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
