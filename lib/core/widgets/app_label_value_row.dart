import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// Shared label/value row used in detail pages, summary cards and form
/// summaries.
///
/// [label] and [value] accept either a `String` (styled by this widget) or a
/// `Widget` (which inherits the resolved style through `DefaultTextStyle`).
class AppLabelValueRow extends StatelessWidget {
  const AppLabelValueRow({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth,
    this.valueColor,
    this.valueFontWeight = FontWeight.w600,
    this.compact = false,
    this.trailing,
    this.crossAxisAlignment,
    this.spacing,
    this.padding,
    this.labelStyle,
    this.valueStyle,
    this.fitValue = false,
    this.labelMaxLines,
    this.labelOverflow,
    this.valueMaxLines,
    this.valueOverflow,
  }) : assert(
         label is String || label is Widget,
         'label must be String/Widget',
       ),
       assert(
         value is String || value is Widget,
         'value must be String/Widget',
       );

  /// Row label: a `String` or a `Widget`.
  final Object label;

  /// Row value: a `String` or a `Widget`.
  final Object value;

  /// Optional fixed label width. When set, the value expands to fill the rest.
  final double? labelWidth;

  /// Optional value color. Defaults to the theme's primary text color.
  final Color? valueColor;

  /// Value font weight. Defaults to semibold.
  final FontWeight valueFontWeight;

  /// Compact rows use tighter typography and no vertical padding.
  final bool compact;

  /// Optional widget rendered after the value.
  final Widget? trailing;

  /// Optional row cross-axis alignment. Defaults to center.
  final CrossAxisAlignment? crossAxisAlignment;

  /// Optional gap between label and value. Defaults to [AppDim.s].
  final double? spacing;

  /// Optional row padding. Defaults to vertical [AppDim.xs] (regular) or zero
  /// (compact).
  final EdgeInsetsGeometry? padding;

  /// Optional label style override. Defaults to `fieldLabel` (compact) or
  /// `bodyMedium` (regular), colored with the secondary text color.
  final TextStyle? labelStyle;

  /// Optional value style override. Defaults to `bodyStrong` (compact) or
  /// `bodyMedium` (regular).
  final TextStyle? valueStyle;

  /// Scales the value down instead of overflowing on narrow rows.
  final bool fitValue;

  final int? labelMaxLines;
  final TextOverflow? labelOverflow;
  final int? valueMaxLines;
  final TextOverflow? valueOverflow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isFixedLabel = labelWidth != null;

    final defaultLabelStyle = isFixedLabel
        ? context.text.bodySmall
        : (compact ? AppTextStyle.fieldLabel : context.text.bodyMedium);
    final resolvedLabelStyle = (labelStyle ?? defaultLabelStyle)?.copyWith(
      color: labelStyle?.color ?? c.textSecondary,
    );

    final defaultValueStyle = compact || isFixedLabel
        ? AppTextStyle.bodyStrong
        : context.text.bodyMedium;
    final resolvedValueStyle = (valueStyle ?? defaultValueStyle)?.copyWith(
      color: valueColor ?? c.textPrimary,
      fontWeight: valueFontWeight,
    );

    Widget labelContent = label is String
        ? Text(
            label as String,
            maxLines: labelMaxLines,
            overflow: labelOverflow,
            style: resolvedLabelStyle,
          )
        : DefaultTextStyle(
            style: resolvedLabelStyle ?? DefaultTextStyle.of(context).style,
            child: label as Widget,
          );

    Widget valueContent = value is String
        ? Text(
            value as String,
            maxLines: valueMaxLines,
            overflow: valueOverflow,
            style: resolvedValueStyle,
          )
        : DefaultTextStyle(
            style: resolvedValueStyle ?? DefaultTextStyle.of(context).style,
            child: value as Widget,
          );

    if (fitValue) {
      valueContent = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: valueContent,
      );
    }

    if (labelWidth != null) {
      labelContent = SizedBox(width: labelWidth, child: labelContent);
      valueContent = Expanded(child: valueContent);
    } else {
      labelContent = Expanded(child: labelContent);
    }

    final rowSpacing = spacing ?? (isFixedLabel ? 0 : AppDim.s);
    final row = Row(
      crossAxisAlignment:
          crossAxisAlignment ??
          (isFixedLabel ? CrossAxisAlignment.start : CrossAxisAlignment.center),
      children: [
        labelContent,
        if (rowSpacing > 0) SizedBox(width: rowSpacing),
        valueContent,
        if (trailing != null) ...[SizedBox(width: AppDim.xs), trailing!],
      ],
    );

    final rowPadding =
        padding ??
        (compact ? EdgeInsets.zero : EdgeInsets.symmetric(vertical: AppDim.xs));
    if (rowPadding == EdgeInsets.zero) return row;
    return Padding(padding: rowPadding, child: row);
  }
}
