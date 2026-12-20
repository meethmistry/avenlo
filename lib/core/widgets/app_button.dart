import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

enum AppButtonType { filled, outlined, text }

class AppButton extends StatelessWidget {
  const AppButton.filled({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.destructive = false,
    this.height,
  }) : type = AppButtonType.filled;

  const AppButton.outlined({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.destructive = false,
    this.height,
  }) : type = AppButtonType.outlined;

  const AppButton.text({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.destructive = false,
    this.height,
  }) : type = AppButtonType.text;

  final String label;

  /// null = disabled.
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner and ignores taps. Keeps the button's colors.
  final bool isLoading;

  /// true  = takes all available width (default for filled / outlined).
  /// false = wraps its content.
  final bool fullWidth;

  /// Red variant for delete / clear-data actions.
  final bool destructive;

  /// Overrides the default [AppDim.buttonHeight] (useful for compact areas
  /// like dialogs).
  final double? height;

  final AppButtonType type;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final Color fg = switch (type) {
      AppButtonType.filled => destructive ? Colors.white : c.onPrimary,
      _ => destructive ? c.error : c.textPrimary,
    };

    final content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppDim.iconS),
                SizedBox(width: AppDim.s),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    // While loading, keep the enabled look but ignore taps.
    final VoidCallback? tap =
        isLoading ? (onPressed == null ? null : () {}) : onPressed;

    final size = Size(0, height ?? AppDim.buttonHeight);
    final padding = EdgeInsets.symmetric(horizontal: AppDim.l);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDim.rM),
    );

    final Widget button = switch (type) {
      AppButtonType.filled => ElevatedButton(
          onPressed: tap,
          style: ElevatedButton.styleFrom(
            backgroundColor: destructive ? c.error : c.primary,
            foregroundColor: fg,
            disabledBackgroundColor: c.surfaceVariant,
            disabledForegroundColor: c.textDisabled,
            minimumSize: size,
            padding: padding,
            shape: shape,
            elevation: 0,
            textStyle: AppTextStyle.button,
          ),
          child: content,
        ),
      AppButtonType.outlined => OutlinedButton(
          onPressed: tap,
          style: OutlinedButton.styleFrom(
            foregroundColor: fg,
            disabledForegroundColor: c.textDisabled,
            side: BorderSide(color: destructive ? c.error : c.border),
            minimumSize: size,
            padding: padding,
            shape: shape,
            textStyle: AppTextStyle.button,
          ),
          child: content,
        ),
      AppButtonType.text => TextButton(
          onPressed: tap,
          style: TextButton.styleFrom(
            foregroundColor: fg,
            disabledForegroundColor: c.textDisabled,
            minimumSize: size,
            padding: padding,
            shape: shape,
            textStyle: AppTextStyle.button,
          ),
          child: content,
        ),
    };

    return fullWidth
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}