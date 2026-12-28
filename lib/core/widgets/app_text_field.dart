import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';
import '../utils/app_focus.dart';
import 'app_button.dart';
import 'app_field_error.dart';

/// Single reusable text field used across the app. Styling comes from
/// `inputDecorationTheme`; height is medium by default and validation errors
/// render with the shared [AppFieldError] treatment.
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
    this.textAlignVertical = TextAlignVertical.center,
    this.contentPadding,
    this.isDense = true,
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

  /// Borderless filled field style shared by search inputs.
  static const InputBorder borderless = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppDim.rM)),
    borderSide: BorderSide.none,
  );

  /// Focus-only outline for borderless search fields.
  static InputBorder focusBorder(BuildContext context) {
    final c = context.colors;
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDim.rM),
      borderSide: BorderSide(
        color: c.primaryText,
        width: AppDim.emphasisBorderWidth,
      ),
    );
  }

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

    final c = context.colors;
    final hasError = errorText != null && errorText!.trim().isNotEmpty;
    final iconSlot = AppDim.inputIconSlot;
    final iconConstraints = BoxConstraints(
      minWidth: iconSlot,
      minHeight: iconSlot,
    );
    final resolvedIconSize = AppDim.smallIconSize;

    InputBorder? resolvedBorder = border;
    InputBorder? resolvedEnabled = enabledBorder;
    InputBorder? resolvedFocused = focusedBorder;
    InputBorder? resolvedError = errorBorder;
    InputBorder? resolvedFocusedError = focusedErrorBorder;
    InputBorder? resolvedDisabled = disabledBorder;

    if (borderRadius != null) {
      InputBorder outlined(Color color, [double width = AppDim.borderWidth]) =>
          OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius!),
            borderSide: BorderSide(color: color, width: width),
          );

      resolvedBorder ??= outlined(c.border);
      resolvedEnabled ??= outlined(c.border);
      resolvedFocused ??= outlined(c.primaryText, AppDim.emphasisBorderWidth);
      resolvedError ??= outlined(c.error, AppDim.softBorderWidth);
      resolvedFocusedError ??= outlined(c.error, AppDim.emphasisBorderWidth);
      resolvedDisabled ??= outlined(
        c.border.withValues(alpha: AppPalette.alphaDisabledBorder),
      );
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
      helperText: hasError ? null : helperText,
      error: hasError ? AppFieldError(errorText!) : null,
      counterText: counterText,
      prefixText: prefixText,
      suffixText: suffixText,
      prefixIcon:
          prefix ??
          (prefixIcon == null
              ? null
              : Icon(prefixIcon, size: prefixIconSize ?? resolvedIconSize)),
      suffixIcon:
          suffix ??
          (suffixIcon == null
              ? null
              : onSuffixTap == null
              ? Icon(suffixIcon, size: suffixIconSize ?? resolvedIconSize)
              : SizedBox(
                  width: iconSlot,
                  height: iconSlot,
                  child: Center(
                    child: AppButton.iconOnly(
                      icon: suffixIcon,
                      type: AppButtonType.text,
                      size: AppButtonSize.small,
                      height: iconSlot,
                      iconSize: suffixIconSize ?? resolvedIconSize,
                      onPressed: onSuffixTap,
                    ),
                  ),
                )),
      prefixIconConstraints:
          prefixIconConstraints ??
          (prefixIcon == null && prefix == null ? null : iconConstraints),
      suffixIconConstraints:
          suffixIconConstraints ??
          (suffixIcon == null && suffix == null ? null : iconConstraints),
      contentPadding: contentPadding,
      isDense: isDense,
      filled: filled,
      // Keep the normal field fill; the error is shown via border + message.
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
      onTapOutside: (event) {
        AppFocus.dismiss();
        onTapOutside?.call(event);
      },
      style: style,
      cursorColor: cursorColor,
      cursorHeight: cursorHeight,
      textAlign: textAlign,
      textAlignVertical: textAlignVertical,
      decoration: _buildDecoration(context),
    );
  }
}
