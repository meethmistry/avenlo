import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_size.dart';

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
/// matches exactly and only the fill changes. Labels are for accessibility /
/// tooltips only.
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
    // 4. Advanced finance calculators
    AppBottomNavItem(
      label: AppStrings.calculators,
      icon: Icons.calculate_outlined,
      activeIcon: Icons.calculate,
    ),
  ];
}

/// Floating bottom bar (AppDim.rM radius).
///
/// - Unselected: outlined icon in the secondary text color.
/// - Selected: filled icon + its label underneath, in the primary text color
///   (black in light theme, white in dark theme), plus a horizontal line that
///   spans that tab's width and slides to whichever tab is selected.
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
  }) : assert(items.length >= 2 && items.length <= 6,
            'Use 2–6 items for a bottom bar');

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double _maxBarWidth = 420;
  static const double _barHeight = 64;
  static const double _lineHeight = 3;
  static const double _lineInset = 14; // gap from each side of the tab slot
  static const Duration _anim = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = AppDim.rM;

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.9,
      maxScaleFactor: 1.1,
      child: SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: AppDim.s),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppDim.m),
        child: Align(
          heightFactor: 1,
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxBarWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(radius),
                // Very soft hairline (not the heavy c.border): keeps the bar
                // defined in dark mode, almost invisible in light mode where
                // the shadow does the work.
                border: Border.all(color: c.divider, width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.08),
                    blurRadius: 28,
                    spreadRadius: -6,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final n = items.length;
                    final slotW = box.maxWidth / n;
                    final lineW =
                        (slotW - _lineInset * 2).clamp(12.0, slotW).toDouble();

                    return SizedBox(
                      height: _barHeight,
                      child: Stack(
                        children: [
                          // Sliding horizontal line on the selected tab.
                          AnimatedPositioned(
                            duration: _anim,
                            curve: Curves.easeOutCubic,
                            left: currentIndex * slotW + (slotW - lineW) / 2,
                            top: 0,
                            width: lineW,
                            height: _lineHeight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.primary,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(_lineHeight),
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
                                    duration: _anim,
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
    ));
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
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(
                    end: selected ? c.textPrimary : c.textSecondary,
                  ),
                  duration: duration,
                  builder: (context, color, child) => Icon(
                    selected ? item.activeIcon : item.icon,
                    size: AppDim.iconM,
                    color: color,
                  ),
                ),
                // Label grows in under the icon when selected and collapses
                // (icon re-centers smoothly) when not.
                AnimatedSize(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: AppSize.sp(11),
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}