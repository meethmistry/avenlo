import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';
import 'package:avenlo/features/onboarding/presentation/widgets/page_dots.dart';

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
    final item = items[index];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -300 && !isLast) {
          onNext();
        } else if (velocity > 300 && index > 0) {
          onPrevious();
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: panelColor,
          borderRadius: cornerRadius,
          boxShadow: context.isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, -8),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: cornerRadius,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDim.l,
                    AppDim.xl,
                    AppDim.l,
                    AppDim.l + bottomInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 380),
                            layoutBuilder:
                                (currentChild, previousChildren) => Stack(
                              alignment: Alignment.topLeft,
                              children: [
                                ...previousChildren,
                                ?currentChild,
                              ],
                            ),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.10),
                                  end: Offset.zero,
                                )
                                    .chain(
                                      CurveTween(curve: Curves.easeOutCubic),
                                    )
                                    .animate(animation),
                                child: child,
                              ),
                            ),
                            child: Column(
                              key: ValueKey(index),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                AppGap.vS,
                                Text(
                                  item.subtitle,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.bodyLarge?.copyWith(
                                    color: c.textSecondary,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PageDots(count: items.length, index: index),
                      ),
                      AppGap.vL,
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLast ? onComplete : onNext,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  child: Text(
                                    isLast
                                        ? AppStrings.getStarted
                                        : AppStrings.next,
                                    key: ValueKey(isLast),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              AppGap.hS,
                              TweenAnimationBuilder<double>(
                                key: ValueKey(index),
                                tween: Tween(begin: 0, end: 1),
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic,
                                builder: (context, t, child) =>
                                    Transform.translate(
                                  offset: Offset(3 * t, 0),
                                  child: child,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: AppDim.iconM - 4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: c.border),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
