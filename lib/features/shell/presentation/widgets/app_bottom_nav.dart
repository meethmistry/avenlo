import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_tooltip.dart';

class AppBottomNavItem {
  const AppBottomNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  /// Shown under the icon when the tab is selected; also used for
  /// accessibility and the long-press tooltip.
  final String label;
  final IconData icon; // outlined, unselected
  final IconData activeIcon; // filled, selected
}

/// The 4 finance tabs. Each pair is an outlined icon (unselected) and a
/// filled icon (selected) from the SAME Material family, so the geometry
/// matches exactly and only the fill changes. Labels show under the icon only
/// for the selected tab.
abstract class AppNavItems {
  static const finance = <AppBottomNavItem>[
    // 1. Overview: total income, available balance, expense, recent 5 txns
    AppBottomNavItem(
      label: AppStrings.overview,
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet,
    ),
    // 2. Transactions: full list with filters
    AppBottomNavItem(
      label: AppStrings.transactions,
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
    ),
    // 3. Analytics: weekly / monthly / category-wise expense
    AppBottomNavItem(
      label: AppStrings.analytics,
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics,
    ),
    // 4. Wallets: wallet management list
    AppBottomNavItem(
      label: AppStrings.wallets,
      icon: Icons.account_balance_outlined,
      activeIcon: Icons.account_balance,
    ),
  ];
}

/// Floating bottom bar (AppDim.rM radius).
///
/// - Unselected: outlined icon in the secondary icon color.
/// - Selected: filled icon + its label underneath, both in the theme primary
///   color, plus a horizontal line that spans that tab's width and slides to
///   whichever tab is selected.
/// - Tabs share the bar width equally, so it fits any phone; on tablets the
///   bar is capped and centered.
///
/// Usage: Scaffold(extendBody: true, bottomNavigationBar: AppBottomNav(...))
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  }) : assert(
         items.length >= 2 && items.length <= 6,
         'Use 2–6 items for a bottom bar',
       );

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: AppDim.textScaleMin,
      maxScaleFactor: AppDim.textScaleCompactMax,
      child: SafeArea(
        top: false,
        minimum: AppInsets.bottomS,
        child: Padding(
          padding: AppInsets.hM,
          child: Align(
            heightFactor: 1,
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDim.maxContentWidth,
              ),
              child: AppCard(
                color: c.surfaceElevated,
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final n = items.length;
                    final slotW = box.maxWidth / n;
                    final lineW = (slotW - AppDim.navIndicatorInset * 2)
                        .clamp(AppDim.navIndicatorMinWidth, slotW)
                        .toDouble();

                    return SizedBox(
                      height: AppDim.navBarHeight,
                      child: Stack(
                        children: [
                          // Sliding horizontal line on the selected tab.
                          AnimatedPositioned(
                            duration: AppMotion.standard,
                            curve: AppMotion.standardCurve,
                            left: currentIndex * slotW + (slotW - lineW) / 2,
                            top: 0,
                            width: lineW,
                            height: AppDim.navIndicatorHeight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.primary,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(
                                    AppDim.navIndicatorHeight,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < n; i++)
                                Expanded(
                                  child: _NavItem(
                                    item: items[i],
                                    selected: i == currentIndex,
                                    duration: AppMotion.standard,
                                    onTap: () {
                                      if (i != currentIndex) {
                                        HapticFeedback.selectionClick();
                                      }
                                      onTap(i);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final AppBottomNavItem item;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: AppTooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: selected ? c.primary : c.iconSecondary),
              duration: duration,
              builder: (context, color, child) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? item.activeIcon : item.icon,
                    size: AppDim.mediumIconSize,
                    color: color,
                  ),
                  AnimatedSize(
                    duration: duration,
                    curve: AppMotion.standardCurve,
                    alignment: Alignment.topCenter,
                    child: selected
                        ? Padding(
                            padding: AppInsets.topXXS,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                style: AppTextStyle.navBarLabel.copyWith(
                                  color: c.primary,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
