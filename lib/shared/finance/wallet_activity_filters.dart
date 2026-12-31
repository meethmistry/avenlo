import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';

import 'wallet_activity.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Shared activity filters used by the Transactions tab and wallet history.
///
/// Matches the segmented type selector and month-period navigator from the
/// transaction list design in both light and dark themes.
class WalletActivityFiltersBar extends StatelessWidget {
  const WalletActivityFiltersBar({
    super.key,
    required this.filter,
    required this.onFilterChanged,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onPickDateRange,
    this.fromDate,
    this.toDate,
  });

  final WalletActivityFilter filter;
  final ValueChanged<WalletActivityFilter> onFilterChanged;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onPickDateRange;
  final int? fromDate;
  final int? toDate;

  ({String title, String subtitle}) _periodLabels() {
    final start = fromDate == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(fromDate!);
    final end = toDate == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(toDate!);

    if (start == null && end == null) {
      return (
        title: FinanceStrings.allTime,
        subtitle: FinanceStrings.allTransactions,
      );
    }

    if (start != null &&
        end != null &&
        start.year == end.year &&
        start.month == end.month) {
      final monthTitle = AppDateFormats.monthYear(start);
      final lastDay = DateTime(start.year, start.month + 1, 0).day;
      if (start.day == 1 && end.day == lastDay) {
        return (
          title: monthTitle,
          subtitle:
              '1${AppStrings.rangeSeparator}${AppDateFormats.dayMonth(end)}',
        );
      }
      return (
        title: monthTitle,
        subtitle:
            '${start.day}${AppStrings.rangeSeparator}'
            '${AppDateFormats.dayMonth(end)}',
      );
    }

    if (start != null && end != null) {
      return (
        title: FinanceStrings.customRange,
        subtitle:
            '${AppDateFormats.shortDate(start)}'
            '${AppStrings.rangeSeparator}'
            '${AppDateFormats.shortDate(end)}',
      );
    }

    final startLabel = start == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(start);
    final endLabel = end == null
        ? AppStrings.rangeOpen
        : AppDateFormats.shortDate(end);
    return (
      title: FinanceStrings.dateRange,
      subtitle: '$startLabel${AppStrings.rangeSeparator}$endLabel',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final labels = _periodLabels();
    final radius = BorderRadius.circular(AppDim.rL);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(AppDim.xs),
          decoration: BoxDecoration(
            color: c.walletCard,
            borderRadius: radius,
            boxShadow: c.walletCardShadow,
          ),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: AppDim.textScaleCompactMin,
            maxScaleFactor: AppDim.textScaleCompactMax,
            child: _SwipeableActivitySegments(
              filter: filter,
              onFilterChanged: onFilterChanged,
            ),
          ),
        ),
        AppGap.vS,
        Container(
          decoration: BoxDecoration(
            color: c.walletCard,
            borderRadius: radius,
            boxShadow: c.walletCardShadow,
          ),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: AppDim.textScaleCompactMin,
            maxScaleFactor: AppDim.textScaleCompactMax,
            child: SizedBox(
              height: AppDim.largeButtonHeight + AppDim.m,
              child: Row(
                children: [
                  _PeriodArrowButton(
                    key: const ValueKey('activity-period-previous'),
                    tooltip: FinanceStrings.previousMonth,
                    icon: Icons.chevron_left_rounded,
                    onPressed: onPreviousMonth,
                  ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label:
                          '${labels.title}${AppStrings.metaSeparator}${labels.subtitle}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: const ValueKey('activity-period-button'),
                          onTap: onPickDateRange,
                          borderRadius: BorderRadius.circular(AppDim.rM),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDim.xs,
                              vertical: AppDim.xs,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: AppDim.smallIconSize,
                                      color: c.iconPrimary,
                                    ),
                                    AppGap.hS,
                                    Flexible(
                                      child: Text(
                                        labels.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.bodyStrong.copyWith(
                                          color: c.textPrimary,
                                          fontWeight: AppTextStyle.weightBold,
                                          height:
                                              AppTextStyle.lineHeightCompact,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                AppGap.vXXS,
                                Text(
                                  labels.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: context.text.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                    height: AppTextStyle.lineHeightCompact,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _PeriodArrowButton(
                    key: const ValueKey('activity-period-next'),
                    tooltip: FinanceStrings.nextMonth,
                    icon: Icons.chevron_right_rounded,
                    onPressed: onNextMonth,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SwipeableActivitySegments extends StatefulWidget {
  const _SwipeableActivitySegments({
    required this.filter,
    required this.onFilterChanged,
  });

  final WalletActivityFilter filter;
  final ValueChanged<WalletActivityFilter> onFilterChanged;

  @override
  State<_SwipeableActivitySegments> createState() =>
      _SwipeableActivitySegmentsState();
}

class _SwipeableActivitySegmentsState
    extends State<_SwipeableActivitySegments> {
  static const double _swipeThreshold = 24;
  static const double _flingVelocityThreshold = 150;

  double _dragDelta = 0;

  void _onDragStart(DragStartDetails _) => _dragDelta = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDelta += details.primaryDelta ?? 0;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final delta = _dragDelta;
    _dragDelta = 0;
    final fling = velocity.abs() >= _flingVelocityThreshold;
    if (!fling && delta.abs() < _swipeThreshold) return;
    final direction = fling ? (velocity < 0 ? 1 : -1) : (delta < 0 ? 1 : -1);
    final values = WalletActivityFilter.values;
    final currentIndex = values.indexOf(widget.filter);
    if (currentIndex < 0) return;
    final nextIndex = currentIndex + direction;
    if (nextIndex < 0 || nextIndex >= values.length) return;
    widget.onFilterChanged(values[nextIndex]);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('activity-filter-segments'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () => _dragDelta = 0,
      child: Row(
        children: [
          for (final item in WalletActivityFilter.values)
            Expanded(
              child: _ActivityTypeSegment(
                item: item,
                selected: widget.filter == item,
                onTap: () => widget.onFilterChanged(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityTypeSegment extends StatelessWidget {
  const _ActivityTypeSegment({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final WalletActivityFilter item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (IconData icon, String label) = switch (item) {
      WalletActivityFilter.all => (Icons.grid_view_rounded, FinanceStrings.all),
      WalletActivityFilter.income => (
        Icons.south_west_rounded,
        AppStrings.income,
      ),
      WalletActivityFilter.expense => (
        Icons.north_east_rounded,
        AppStrings.expense,
      ),
      WalletActivityFilter.transfers => (
        Icons.swap_horiz_rounded,
        FinanceStrings.transfers,
      ),
    };
    final foreground = selected ? c.onGradient : c.textPrimary;
    final iconColor = selected ? c.onGradient : c.iconSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('activity-filter-${item.name}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDim.rM + 2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: EdgeInsets.symmetric(
              horizontal: AppDim.xxs,
              vertical: AppDim.spacing10,
            ),
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [c.gradientStart, c.gradientEnd],
                    )
                  : null,
              borderRadius: BorderRadius.circular(AppDim.rM + 2),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: c.primary.withValues(
                          alpha: c.isDark ? 0.35 : 0.28,
                        ),
                        blurRadius: AppDim.spacing12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: AppDim.compactIconSize, color: iconColor),
                AppGap.vXS15,
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(
                    color: foreground,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PeriodArrowButton extends StatelessWidget {
  const _PeriodArrowButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: AppDim.mediumIconSize,
      color: c.iconPrimary,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: AppDim.largeButtonHeight,
        height: AppDim.largeButtonHeight,
      ),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: c.iconPrimary,
        overlayColor: c.primary,
      ),
    );
  }
}
