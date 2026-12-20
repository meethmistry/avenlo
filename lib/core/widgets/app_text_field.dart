import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../extensions/context_ext.dart';

/// Fully customizable text field. All visual styling comes from
/// `inputDecorationTheme` in the app theme unless you override it here.
///
/// Basic:
/// ```dart
/// AppTextField(
///   hintText: 'Search',
///   prefixIcon: Icons.search_rounded,
///   onChanged: (value) {},
/// )
/// ```
///
/// Compact search field:
/// ```dart
/// AppTextField(
///   hintText: 'Search currency',
///   prefixIcon: Icons.search_rounded,
///   prefixIconSize: 20,
///   isDense: true,
///   contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
///   prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
/// )
/// ```
///
/// Fully custom:
/// ```dart
/// AppTextField(
///   labelText: 'Amount',
///   helperText: 'Enter an amount',
///   errorText: error,
///   prefixText: r'$ ',
///   suffixIcon: Icons.clear_rounded,
///   onSuffixTap: controller.clear,
///   keyboardType: TextInputType.number,
///   inputFormatters: [FilteringTextInputFormatter.digitsOnly],
///   maxLength: 10,
///   filled: true,
///   fillColor: Colors.white,
///   border: OutlineInputBorder(),
/// )
/// ```
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.labelText,
    this.helperText,
    this.errorText,
    this.counterText,
    this.prefixIcon,
    this.suffixIcon,
    this.prefixIconSize,
    this.suffixIconSize,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
    this.prefix,
    this.suffix,
    this.prefixText,
    this.suffixText,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.onSuffixTap,
    this.onTapOutside,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.readOnly = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.expands = false,
    this.inputFormatters,
    this.style,
    this.hintStyle,
    this.labelStyle,
    this.errorStyle,
    this.cursorColor,
    this.cursorHeight,
    this.textAlign = TextAlign.start,
    this.textAlignVertical,
    this.contentPadding,
    this.isDense,
    this.filled,
    this.fillColor,
    this.border,
    this.enabledBorder,
    this.focusedBorder,
    this.errorBorder,
    this.focusedErrorBorder,
    this.disabledBorder,
    this.borderRadius,
    this.decoration,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? labelText;
  final String? helperText;
  final String? errorText;
  final String? counterText;

  /// Icon shown on the leading side. Ignored when [prefix] is provided.
  final IconData? prefixIcon;

  /// Icon shown on the trailing side. Ignored when [suffix] is provided.
  final IconData? suffixIcon;
  final double? prefixIconSize;
  final double? suffixIconSize;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;

  /// Custom leading / trailing widgets (take priority over icons).
  final Widget? prefix;
  final Widget? suffix;
  final String? prefixText;
  final String? suffixText;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// Shortcut for making [suffixIcon] tappable (e.g. a clear button).
  final VoidCallback? onSuffixTap;
  final TapRegionCallback? onTapOutside;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;
  final bool readOnly;
  final bool autocorrect;
  final bool enableSuggestions;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool expands;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final TextStyle? labelStyle;
  final TextStyle? errorStyle;
  final Color? cursorColor;
  final double? cursorHeight;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;

  // InputDecoration overrides.
  final EdgeInsetsGeometry? contentPadding;
  final bool? isDense;
  final bool? filled;
  final Color? fillColor;
  final InputBorder? border;
  final InputBorder? enabledBorder;
  final InputBorder? focusedBorder;
  final InputBorder? errorBorder;
  final InputBorder? focusedErrorBorder;
  final InputBorder? disabledBorder;

  /// Builds an [OutlineInputBorder] with this radius (using theme colors) and
  /// applies it to every field state unless a state border is provided.
  final double? borderRadius;

  /// Full decoration override. When set, the individual decoration fields
  /// above are ignored.
  final InputDecoration? decoration;

  InputDecoration _buildDecoration(BuildContext context) {
    if (decoration != null) return decoration!;

    InputBorder? resolvedBorder = border;
    InputBorder? resolvedEnabled = enabledBorder;
    InputBorder? resolvedFocused = focusedBorder;
    InputBorder? resolvedError = errorBorder;
    InputBorder? resolvedFocusedError = focusedErrorBorder;
    InputBorder? resolvedDisabled = disabledBorder;

    if (borderRadius != null) {
      final c = context.colors;
      InputBorder outlined(Color color, [double width = 1]) =>
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius!),
            borderSide: BorderSide(color: color, width: width),
          );

      resolvedBorder ??= outlined(c.border);
      resolvedEnabled ??= outlined(c.border);
      resolvedFocused ??= outlined(c.primary, 1.5);
      resolvedError ??= outlined(c.error);
      resolvedFocusedError ??= outlined(c.error, 1.5);
      resolvedDisabled ??= outlined(c.border);
    } else if (resolvedBorder != null) {
      resolvedEnabled ??= resolvedBorder;
      resolvedFocused ??= resolvedBorder;
      resolvedError ??= resolvedBorder;
      resolvedFocusedError ??= resolvedBorder;
      resolvedDisabled ??= resolvedBorder;
    }

    return InputDecoration(
      hintText: hintText,
      labelText: labelText,
      helperText: helperText,
      errorText: errorText,
      counterText: counterText,
      prefixText: prefixText,
      suffixText: suffixText,
      prefixIcon: prefix ??
          (prefixIcon == null
              ? null
              : Icon(prefixIcon, size: prefixIconSize)),
      suffixIcon: suffix ??
          (suffixIcon == null
              ? null
              : onSuffixTap == null
                  ? Icon(suffixIcon, size: suffixIconSize)
                  : IconButton(
                      onPressed: onSuffixTap,
                      icon: Icon(suffixIcon, size: suffixIconSize),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    )),
      prefixIconConstraints: prefixIconConstraints,
      suffixIconConstraints: suffixIconConstraints,
      contentPadding: contentPadding,
      isDense: isDense,
      filled: filled,
      fillColor: fillColor,
      border: resolvedBorder,
      enabledBorder: resolvedEnabled,
      focusedBorder: resolvedFocused,
      errorBorder: resolvedError,
      focusedErrorBorder: resolvedFocusedError,
      disabledBorder: resolvedDisabled,
      hintStyle: hintStyle,
      labelStyle: labelStyle,
      errorStyle: errorStyle,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      obscureText: obscureText,
      readOnly: readOnly,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      expands: expands,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTap: onTap,
      onTapOutside: onTapOutside,
      style: style,
      cursorColor: cursorColor,
      cursorHeight: cursorHeight,
      textAlign: textAlign,
      textAlignVertical: textAlignVertical,
      decoration: _buildDecoration(context),
    );
  }
}
