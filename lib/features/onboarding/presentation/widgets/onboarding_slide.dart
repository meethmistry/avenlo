import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_size.dart';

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
    required this.floatAnimation,
    required this.onPageChanged,
    required this.onSkip,
  });

  final List<OnboardingItem> items;
  final PageController controller;
  final int index;
  final bool isLast;
  final Animation<double> floatAnimation;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final isDark = context.isDark;
    final c = context.colors;
    final skipTextColor = isDark ? Colors.white : c.textPrimary;

    return ColoredBox(
      color: isDark ? Colors.black : c.surface,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppDim.l,
              topInset + AppDim.xs,
              AppDim.l,
              0,
            ),
            child: Row(
              children: [
                _PageCounter(index: index, count: items.length),
                const Spacer(),
                AnimatedOpacity(
                  opacity: isLast ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: isLast,
                    child: Material(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : c.textPrimary.withValues(alpha: 0.08),
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: isLast ? null : onSkip,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppDim.m,
                            vertical: AppDim.xs + 2,
                          ),
                          child: Text(
                            AppStrings.skip,
                            style: TextStyle(
                              color: skipTextColor,
                              fontSize: AppSize.sp(14),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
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
                for (var i = 0; i < items.length; i++)
                  _HeroArtwork(
                    image: items[i].image,
                    pageIndex: i,
                    controller: controller,
                    fallbackIndex: index,
                    floatAnimation: floatAnimation,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageCounter extends StatelessWidget {
  const _PageCounter({required this.index, required this.count});

  final int index;
  final int count;

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final c = context.colors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _twoDigits(index + 1),
            key: ValueKey(index),
            style: TextStyle(
              color: isDark ? Colors.white : c.textPrimary,
              fontSize: AppSize.sp(20),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          ' / ${_twoDigits(count)}',
          style: TextStyle(
            color: isDark
                ? Colors.white.withValues(alpha: 0.4)
                : c.textSecondary,
            fontSize: AppSize.sp(14),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _HeroArtwork extends StatelessWidget {
  const _HeroArtwork({
    required this.image,
    required this.pageIndex,
    required this.controller,
    required this.fallbackIndex,
    required this.floatAnimation,
  });

  final String image;
  final int pageIndex;
  final PageController controller;
  final int fallbackIndex;
  final Animation<double> floatAnimation;

  static const _invertMatrix = <double>[
    -1, 0, 0, 0, 255,
    0, -1, 0, 0, 255,
    0, 0, -1, 0, 255,
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(
          140.0,
          math.min(
            constraints.maxWidth - 2 * AppDim.l,
            constraints.maxHeight - AppDim.xl,
          ),
        );

        return AnimatedBuilder(
          animation: controller,
          builder: (context, child) => AnimatedBuilder(
            animation: floatAnimation,
            builder: (context, child) {
              final page = controller.hasClients
                  ? (controller.page ?? fallbackIndex.toDouble())
                  : fallbackIndex.toDouble();
              final delta = pageIndex - page;
              final distance = delta.abs().clamp(0.0, 1.0);
              final translateX = -delta * constraints.maxWidth * 0.35;
              final scale = 1 - 0.12 * distance;
              final opacity = 1 - 0.6 * distance;
              final floatT = Curves.easeInOut.transform(floatAnimation.value);
              final floatY = (floatT * 2 - 1) * AppSize.h(6);

              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(translateX, floatY),
                  child: Transform.scale(
                    scale: scale,
                    child: Center(
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: child,
                      ),
                    ),
                  ),
                ),
              );
            },
            child: child,
          ),
          child: _buildArtwork(isDark),
        );
      },
    );
  }

  Widget _buildArtwork(bool isDark) {
    final artwork = Image.asset(image, fit: BoxFit.contain);
    if (isDark) return artwork;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(_invertMatrix),
      child: artwork,
    );
  }
}
