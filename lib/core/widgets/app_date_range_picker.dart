import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_style.dart';
import '../utils/app_date_bounds.dart';
import '../utils/app_date_formats.dart';
import '../utils/app_size.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon_badge.dart';
import 'app_overlay.dart';

/// Result returned by [showAppDateRangePicker].
///
/// A null [range] represents the `All time` option.
class AppDateRangeSelection {
  const AppDateRangeSelection.range(this.range);

  const AppDateRangeSelection.allTime() : range = null;

  final DateTimeRange? range;

  bool get isAllTime => range == null;
}

/// Opens the app-styled date range picker with quick presets and a custom
/// calendar step. Returns null when dismissed.
Future<AppDateRangeSelection?> showAppDateRangePicker(
  BuildContext context, {
  DateTimeRange? initialDateRange,
  DateTime? firstDate,
  DateTime? lastDate,
  DateTime? now,
}) {
  final today = AppDateBounds.startOfDay(now ?? DateTime.now());
  final first = AppDateBounds.startOfDay(firstDate ?? AppDateBounds.earliest);
  final last = AppDateBounds.startOfDay(lastDate ?? AppDateBounds.fixedLatest);
  return showAppOverlay<AppDateRangeSelection>(
    context,
    builder: (context, close) => _AppDateRangePicker(
      initialDateRange: initialDateRange,
      firstDate: first,
      lastDate: last,
      today: today,
      onClose: () => close(),
      onApply: (selection) => close(selection),
    ),
  );
}

enum _DatePreset { today, week, month, lastMonth, allTime, custom }

enum _DateField { start, end }

class _DateOption {
  const _DateOption({
    required this.preset,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.key,
  });

  final _DatePreset preset;
  final IconData icon;
  final String label;
  final String subtitle;
  final String key;
}

class _AppDateRangePicker extends StatefulWidget {
  const _AppDateRangePicker({
    required this.initialDateRange,
    required this.firstDate,
    required this.lastDate,
    required this.today,
    required this.onClose,
    required this.onApply,
  });

  final DateTimeRange? initialDateRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final VoidCallback onClose;
  final ValueChanged<AppDateRangeSelection> onApply;

  @override
  State<_AppDateRangePicker> createState() => _AppDateRangePickerState();
}

class _AppDateRangePickerState extends State<_AppDateRangePicker> {
  late _DatePreset _preset;
  bool _showCustom = false;
  DateTime? _start;
  DateTime? _end;
  _DateField _activeField = _DateField.start;
  late DateTime _visibleMonth;
  double _calendarDragDelta = 0;

  @override
  void initState() {
    super.initState();
    final initial = _normalizeRange(widget.initialDateRange);
    _start = initial?.start;
    _end = initial?.end;
    _preset = _matchPreset(initial);
    final anchor = _start ?? _end ?? widget.today;
    _visibleMonth = DateTime(anchor.year, anchor.month, 1);
  }

  DateTimeRange? _normalizeRange(DateTimeRange? range) {
    if (range == null) return null;
    final first = AppDateBounds.startOfDay(range.start);
    final last = AppDateBounds.startOfDay(range.end);
    return first.isAfter(last)
        ? DateTimeRange(start: last, end: first)
        : DateTimeRange(start: first, end: last);
  }

  DateTimeRange _todayRange() =>
      DateTimeRange(start: widget.today, end: widget.today);

  DateTimeRange _weekRange() {
    final today = widget.today;
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    return DateTimeRange(start: monday, end: today);
  }

  DateTimeRange _monthRangeFor(DateTime anchor) => DateTimeRange(
    start: DateTime(anchor.year, anchor.month, 1),
    end: DateTime(anchor.year, anchor.month + 1, 0),
  );

  DateTimeRange _lastMonthRange() =>
      _monthRangeFor(DateTime(widget.today.year, widget.today.month - 1, 1));

  DateTimeRange? _rangeForPreset(_DatePreset preset) => switch (preset) {
    _DatePreset.today => _todayRange(),
    _DatePreset.week => _weekRange(),
    _DatePreset.month => _monthRangeFor(widget.today),
    _DatePreset.lastMonth => _lastMonthRange(),
    _DatePreset.allTime || _DatePreset.custom => null,
  };

  bool _sameDay(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;

  bool _sameRange(DateTimeRange a, DateTimeRange b) =>
      _sameDay(a.start, b.start) && _sameDay(a.end, b.end);

  _DatePreset _matchPreset(DateTimeRange? initial) {
    if (initial == null) return _DatePreset.allTime;
    for (final preset in const [
      _DatePreset.today,
      _DatePreset.week,
      _DatePreset.month,
      _DatePreset.lastMonth,
    ]) {
      final range = _rangeForPreset(preset);
      if (range != null && _sameRange(initial, range)) return preset;
    }
    return _DatePreset.custom;
  }

  String _rangeLabel(DateTimeRange range) {
    final start = range.start;
    final end = range.end;
    if (start.year == end.year && start.month == end.month) {
      if (start.day == end.day) return AppDateFormats.dayMonth(end);
      return '${start.day}${AppStrings.rangeSeparator}'
          '${AppDateFormats.dayMonth(end)}';
    }
    if (start.year == end.year) {
      return '${AppDateFormats.dayMonth(start)}'
          '${AppStrings.rangeSeparator}'
          '${AppDateFormats.dayMonth(end)}';
    }
    return '${AppDateFormats.shortDate(start)}'
        '${AppStrings.rangeSeparator}'
        '${AppDateFormats.shortDate(end)}';
  }

  void _selectPreset(_DatePreset preset) {
    if (preset == _DatePreset.custom) {
      _openCustom();
      return;
    }
    setState(() => _preset = preset);
  }

  void _openCustom() {
    setState(() {
      final presetRange = _rangeForPreset(_preset);
      if (presetRange != null) {
        _start = presetRange.start;
        _end = presetRange.end;
      } else if (_preset == _DatePreset.allTime ||
          _start == null ||
          _end == null) {
        final seed = _monthRangeFor(widget.today);
        _start = seed.start;
        _end = seed.end;
      }
      _activeField = _DateField.start;
      _visibleMonth = DateTime(_start!.year, _start!.month, 1);
      _showCustom = true;
    });
  }

  void _resetOptions() {
    setState(() {
      _preset = _DatePreset.month;
      _start = null;
      _end = null;
      _showCustom = false;
    });
  }

  void _applyOptions() {
    if (_preset == _DatePreset.custom) {
      if (_start != null && _end != null) {
        _applyCustom();
      } else {
        _openCustom();
      }
      return;
    }
    final range = _rangeForPreset(_preset);
    widget.onApply(
      range == null
          ? const AppDateRangeSelection.allTime()
          : AppDateRangeSelection.range(range),
    );
  }

  void _resetCustom() {
    setState(() {
      _start = null;
      _end = null;
      _activeField = _DateField.start;
      _visibleMonth = DateTime(widget.today.year, widget.today.month, 1);
    });
  }

  void _applyCustom() {
    final start = _start;
    final end = _end;
    if (start == null || end == null) return;
    final range = start.isAfter(end)
        ? DateTimeRange(start: end, end: start)
        : DateTimeRange(start: start, end: end);
    widget.onApply(AppDateRangeSelection.range(range));
  }

  void _backToOptions() => setState(() => _showCustom = false);

  bool _canShiftMonth(int delta) {
    final target = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    final firstMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final lastMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    return !target.isBefore(firstMonth) && !target.isAfter(lastMonth);
  }

  void _shiftMonth(int delta) {
    if (!_canShiftMonth(delta)) return;
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
        1,
      );
    });
  }

  void _onCalendarDragStart(DragStartDetails _) => _calendarDragDelta = 0;

  void _onCalendarDragUpdate(DragUpdateDetails details) {
    _calendarDragDelta += details.primaryDelta ?? 0;
  }

  void _onCalendarDragEnd(DragEndDetails details) {
    const swipeThreshold = 24.0;
    const flingVelocityThreshold = 150.0;
    final velocity = details.primaryVelocity ?? 0;
    final delta = _calendarDragDelta;
    _calendarDragDelta = 0;
    final fling = velocity.abs() >= flingVelocityThreshold;
    if (!fling && delta.abs() < swipeThreshold) return;
    final direction = fling ? (velocity < 0 ? 1 : -1) : (delta < 0 ? 1 : -1);
    _shiftMonth(direction);
  }

  void _pickDay(DateTime day) {
    final date = AppDateBounds.startOfDay(day);
    if (date.isBefore(widget.firstDate) || date.isAfter(widget.lastDate)) {
      return;
    }
    setState(() {
      if (_activeField == _DateField.start) {
        _start = date;
        if (_end != null && _end!.isBefore(date)) _end = date;
        _activeField = _DateField.end;
      } else if (_start == null) {
        _start = date;
        _activeField = _DateField.end;
      } else if (date.isBefore(_start!)) {
        _end = _start;
        _start = date;
        _activeField = _DateField.start;
      } else {
        _end = date;
        _activeField = _DateField.start;
      }
    });
  }

  int _inclusiveDays(DateTime start, DateTime end) {
    final first = DateTime.utc(start.year, start.month, start.day);
    final last = DateTime.utc(end.year, end.month, end.day);
    return last.difference(first).inDays.abs() + 1;
  }

  String get _customApplyLabel {
    final start = _start;
    final end = _end;
    if (start == null || end == null) return AppStrings.apply;
    return AppStrings.applyDayCount(_inclusiveDays(start, end));
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: AppDim.textScaleCompactMin,
      maxScaleFactor: AppDim.textScaleCompactMax,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDim.maxContentWidth),
        child: SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: AppSize.hp(AppDim.dialogHeightPercent),
            ),
            child: AppCard(
              key: const ValueKey('date-range-card'),
              boxShadow: AppCard.floatingShadow(context),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: context.colors.transparent,
                child: Padding(
                  padding: AppInsets.allM,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      AppGap.vM,
                      Flexible(
                        child: SingleChildScrollView(
                          child: _showCustom
                              ? _buildCustomStep(context)
                              : _buildOptionsStep(context),
                        ),
                      ),
                      AppGap.vM,
                      _buildActions(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final titleStyle = context.text.titleLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
    );
    return Row(
      children: [
        if (_showCustom) ...[
          AppIconBadge(
            key: const ValueKey('date-range-back'),
            icon: Icons.arrow_back_rounded,
            size: AppDim.smallIconButtonSize,
            iconSize: AppDim.smallIconSize,
            circle: true,
            tooltip: AppStrings.back,
            onTap: _backToOptions,
          ),
          AppGap.hS,
        ],
        Expanded(
          child: Text(
            _showCustom ? AppStrings.customRange : AppStrings.date,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        ),
        AppIconBadge(
          key: const ValueKey('date-range-close'),
          icon: Icons.close_rounded,
          size: AppDim.smallIconButtonSize,
          iconSize: AppDim.smallIconSize,
          circle: true,
          tooltip: AppStrings.close,
          onTap: widget.onClose,
        ),
      ],
    );
  }

  Widget _buildOptionsStep(BuildContext context) {
    final options = <_DateOption>[
      _DateOption(
        preset: _DatePreset.today,
        icon: Icons.wb_sunny_rounded,
        label: AppStrings.today,
        subtitle: _rangeLabel(_todayRange()),
        key: 'date-option-today',
      ),
      _DateOption(
        preset: _DatePreset.week,
        icon: Icons.date_range_rounded,
        label: AppStrings.thisWeek,
        subtitle: _rangeLabel(_weekRange()),
        key: 'date-option-week',
      ),
      _DateOption(
        preset: _DatePreset.month,
        icon: Icons.calendar_month_rounded,
        label: AppStrings.thisMonth,
        subtitle: _rangeLabel(_monthRangeFor(widget.today)),
        key: 'date-option-month',
      ),
      _DateOption(
        preset: _DatePreset.lastMonth,
        icon: Icons.history_rounded,
        label: AppStrings.lastMonth,
        subtitle: _rangeLabel(_lastMonthRange()),
        key: 'date-option-last-month',
      ),
      _DateOption(
        preset: _DatePreset.allTime,
        icon: Icons.all_inclusive_rounded,
        label: AppStrings.allTime,
        subtitle: AppStrings.everyRecord,
        key: 'date-option-all-time',
      ),
      _DateOption(
        preset: _DatePreset.custom,
        icon: Icons.tune_rounded,
        label: AppStrings.custom,
        subtitle: AppStrings.pickDates,
        key: 'date-option-custom',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = AppDim.s;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final option in options)
              SizedBox(
                width: width,
                child: _DateOptionCard(
                  option: option,
                  selected: _preset == option.preset,
                  onTap: () => _selectPreset(option.preset),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCustomStep(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DateFieldButton(
                key: const ValueKey('date-range-start'),
                date: _start,
                placeholder: AppStrings.startDate,
                active: _activeField == _DateField.start,
                onTap: () => setState(() => _activeField = _DateField.start),
              ),
            ),
            AppGap.hS,
            Expanded(
              child: _DateFieldButton(
                key: const ValueKey('date-range-end'),
                date: _end,
                placeholder: AppStrings.endDate,
                active: _activeField == _DateField.end,
                onTap: () => setState(() => _activeField = _DateField.end),
              ),
            ),
          ],
        ),
        AppGap.vM,
        Row(
          children: [
            _CalendarArrowButton(
              key: const ValueKey('date-range-previous-month'),
              icon: Icons.chevron_left_rounded,
              tooltip: AppStrings.previousMonth,
              onPressed: _canShiftMonth(-1) ? () => _shiftMonth(-1) : null,
            ),
            Expanded(
              child: Center(
                child: Text(
                  AppDateFormats.monthYear(_visibleMonth),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodyStrong.copyWith(
                    color: c.textPrimary,
                    fontWeight: AppTextStyle.weightBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ),
            ),
            _CalendarArrowButton(
              key: const ValueKey('date-range-next-month'),
              icon: Icons.chevron_right_rounded,
              tooltip: AppStrings.nextMonth,
              onPressed: _canShiftMonth(1) ? () => _shiftMonth(1) : null,
            ),
          ],
        ),
        AppGap.vS,
        _buildWeekdayHeader(context),
        AppGap.vXS,
        GestureDetector(
          key: const ValueKey('date-range-calendar'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _onCalendarDragStart,
          onHorizontalDragUpdate: _onCalendarDragUpdate,
          onHorizontalDragEnd: _onCalendarDragEnd,
          onHorizontalDragCancel: () => _calendarDragDelta = 0,
          child: _buildCalendarGrid(context),
        ),
      ],
    );
  }

  Widget _buildWeekdayHeader(BuildContext context) {
    final c = context.colors;
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Center(
              child: Text(
                label,
                style: AppTextStyle.xxs.copyWith(
                  color: c.textSecondary,
                  fontWeight: AppTextStyle.weightSemiBold,
                  height: AppTextStyle.lineHeightCompact,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCalendarGrid(BuildContext context) {
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leading = firstOfMonth.weekday - 1;
    // Always reserve six week rows so the dialog keeps a stable height when
    // navigating between months with four, five, or six calendar rows.
    const rows = 6;
    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final index = row * 7 + col;
                      final dayNumber = index - leading + 1;
                      if (dayNumber < 1 || dayNumber > daysInMonth) {
                        return SizedBox(height: AppDim.mediumIconButtonSize);
                      }
                      return _buildDayCell(
                        context,
                        DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month,
                          dayNumber,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDayCell(BuildContext context, DateTime date) {
    final c = context.colors;
    final day = AppDateBounds.startOfDay(date);
    final disabled =
        day.isBefore(widget.firstDate) || day.isAfter(widget.lastDate);
    final isStart = _sameDay(day, _start);
    final isEnd = _sameDay(day, _end);
    final endpoint = isStart || isEnd;
    final hasRange =
        _start != null && _end != null && !_sameDay(_start!, _end!);
    final inRange =
        _start != null &&
        _end != null &&
        !day.isBefore(_start!) &&
        !day.isAfter(_end!);
    final isToday = _sameDay(day, widget.today);
    final showBar = hasRange && inRange;
    final outerRadius = BorderRadius.horizontal(
      left: isStart ? const Radius.circular(AppDim.rFull) : Radius.zero,
      right: isEnd ? const Radius.circular(AppDim.rFull) : Radius.zero,
    );
    final textColor = disabled
        ? c.textDisabled
        : endpoint
        ? c.onGradient
        : inRange
        ? c.onPrimaryContainer
        : c.textPrimary;

    return SizedBox(
      height: AppDim.mediumIconButtonSize,
      child: Material(
        color: c.transparent,
        child: InkWell(
          key: ValueKey('date-range-day-${day.year}-${day.month}-${day.day}'),
          onTap: disabled ? null : () => _pickDay(day),
          borderRadius: BorderRadius.circular(AppDim.rFull),
          child: Container(
            decoration: BoxDecoration(
              color: showBar ? c.primaryContainer : null,
              borderRadius: showBar ? outerRadius : null,
            ),
            alignment: Alignment.center,
            child: Container(
              width: AppDim.smallIconButtonSize,
              height: AppDim.smallIconButtonSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: endpoint
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [c.gradientStart, c.gradientEnd],
                      )
                    : null,
                border: isToday && !endpoint
                    ? Border.all(
                        color: c.primaryText.withValues(alpha: 0.55),
                        width: AppDim.borderWidth,
                      )
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: AppTextStyle.bodyCompact.copyWith(
                  color: textColor,
                  fontWeight: endpoint || isToday
                      ? AppTextStyle.weightBold
                      : AppTextStyle.weightMedium,
                  height: AppTextStyle.lineHeightNone,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final customReady = _start != null && _end != null;
    final applyLabel = _showCustom ? _customApplyLabel : AppStrings.apply;
    final applyEnabled = !_showCustom || customReady;
    return Row(
      children: [
        Expanded(
          child: AppButton.outlined(
            key: const ValueKey('date-range-reset'),
            label: AppStrings.reset,
            variant: AppButtonVariant.secondary,
            radius: AppDim.rM,
            onPressed: _showCustom ? _resetCustom : _resetOptions,
          ),
        ),
        AppGap.hS,
        Expanded(
          child: AppButton.filled(
            key: const ValueKey('date-range-apply'),
            label: applyLabel,
            radius: AppDim.rM,
            onPressed: applyEnabled
                ? (_showCustom ? _applyCustom : _applyOptions)
                : null,
          ),
        ),
      ],
    );
  }
}

class _DateOptionCard extends StatelessWidget {
  const _DateOptionCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _DateOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = selected ? c.onGradient : c.textPrimary;
    final subtitleColor = selected
        ? c.onGradient.withValues(alpha: AppPalette.alphaOnGradientMuted)
        : c.textSecondary;

    return Material(
      color: c.transparent,
      borderRadius: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? null : c.surfaceVariant,
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.gradientStart, c.gradientEnd],
                )
              : null,
          borderRadius: BorderRadius.circular(AppDim.rM),
        ),
        child: InkWell(
          key: ValueKey(option.key),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(AppDim.spacing12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: AppDim.mediumIconButtonSize,
                      height: AppDim.mediumIconButtonSize,
                      decoration: BoxDecoration(
                        color: selected
                            ? c.onGradient.withValues(
                                alpha: AppPalette.alphaWalletHeaderTile,
                              )
                            : c.primaryContainer,
                        borderRadius: BorderRadius.circular(AppDim.rS),
                      ),
                      child: Icon(
                        option.icon,
                        size: AppDim.smallIconSize,
                        color: selected ? c.onGradient : c.iconBrand,
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: AppDim.smallIconSize,
                        color: c.onGradient,
                      )
                    else if (option.preset == _DatePreset.custom)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: AppDim.smallIconSize,
                        color: c.iconSecondary,
                      ),
                  ],
                ),
                AppGap.vS,
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: foreground,
                    fontWeight: AppTextStyle.weightBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
                AppGap.vXXS,
                Text(
                  option.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.xxs.copyWith(
                    color: subtitleColor,
                    fontWeight: AppTextStyle.weightMedium,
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

class _DateFieldButton extends StatelessWidget {
  const _DateFieldButton({
    super.key,
    required this.date,
    required this.placeholder,
    required this.active,
    required this.onTap,
  });

  final DateTime? date;
  final String placeholder;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = date == null
        ? placeholder
        : AppDateFormats.dayMonthYear(date!);
    final textColor = date == null
        ? c.textSecondary
        : active
        ? c.onPrimaryContainer
        : c.textPrimary;

    return Material(
      color: c.transparent,
      borderRadius: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: active ? c.primaryContainer : c.surfaceVariant,
          borderRadius: BorderRadius.circular(AppDim.rM),
          border: Border.all(
            color: active
                ? c.primaryText
                : c.border.withValues(alpha: AppPalette.alphaDisabledBorder),
            width: active ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: AppDim.mediumButtonHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppDim.spacing12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.bodyCompact.copyWith(
                    color: textColor,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightCompact,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarArrowButton extends StatelessWidget {
  const _CalendarArrowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: AppDim.compactIconSize,
      color: c.iconPrimary,
      disabledColor: c.iconDisabled,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: AppDim.mediumIconButtonSize,
        height: AppDim.mediumIconButtonSize,
      ),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: c.iconPrimary,
        overlayColor: c.primary,
      ),
    );
  }
}
