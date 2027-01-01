import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_style.dart';
import '../constants/app_insets.dart';
import 'app_tooltip.dart';

/// Visual style.
enum AppButtonType { filled, outlined, text }

/// Color role. Resolved from the theme palette only.
///  primary     -> brand indigo fill (light/dark)
///  secondary   -> tonal brand lavender fill (light/dark)
///  destructive -> error red
///  inverse     -> light surface with brand content
enum AppButtonVariant { primary, secondary, destructive, inverse }

/// Height preset (maps to AppDim button heights).
///  large  = largeButtonHeight  (48)
///  medium = mediumButtonHeight (44)  <- default
///  small  = smallButtonHeight  (40)
enum AppButtonSize { large, medium, small }

/// Where the icon / asset image sits relative to the label.
enum AppIconPosition { left, right }

class AppButton extends StatelessWidget {
  // ---------------------------------------------------------------------------
  // Private base constructor
  // ---------------------------------------------------------------------------
  const AppButton._({
    super.key,
    required this.type,
    this.label,
    this.onPressed,
    this.icon,
    this.assetIcon,
    this.iconPosition = AppIconPosition.left,
    this.isLoading = false,
    this.fullWidth = true,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.height,
    this.iconSize,
    this.tintIcon = true,
    this.tooltip,
    this.useGradient = false,
    this.foregroundColor,
    this.backgroundColor,
    this.disabledForegroundColor,
    this.disabledBackgroundColor,
    this.tapTargetSize,
    this.radius,
  }) : assert(
         label != null || icon != null || assetIcon != null,
         'AppButton needs a label, an icon or an assetIcon',
       );

  // ---------------------------------------------------------------------------
  // Text / text + icon / text + asset image
  // ---------------------------------------------------------------------------
  const AppButton.filled({
    Key? key,
    required String label,
    VoidCallback? onPressed,
    IconData? icon,
    String? assetIcon,
    AppIconPosition iconPosition = AppIconPosition.left,
    bool isLoading = false,
    bool fullWidth = true,
    AppButtonVariant variant = AppButtonVariant.primary,
    bool destructive = false,
    AppButtonSize size = AppButtonSize.medium,
    double? height,
    double? iconSize,
    bool tintIcon = true,
    bool useGradient = false,
    Color? foregroundColor,
    Color? backgroundColor,
    Color? disabledForegroundColor,
    Color? disabledBackgroundColor,
    MaterialTapTargetSize? tapTargetSize,
    double? radius,
  }) : this._(
         key: key,
         type: AppButtonType.filled,
         label: label,
         onPressed: onPressed,
         icon: icon,
         assetIcon: assetIcon,
         iconPosition: iconPosition,
         isLoading: isLoading,
         fullWidth: fullWidth,
         variant: destructive ? AppButtonVariant.destructive : variant,
         size: size,
         height: height,
         iconSize: iconSize,
         tintIcon: tintIcon,
         useGradient: useGradient,
         foregroundColor: foregroundColor,
         backgroundColor: backgroundColor,
         disabledForegroundColor: disabledForegroundColor,
         disabledBackgroundColor: disabledBackgroundColor,
         tapTargetSize: tapTargetSize,
         radius: radius,
       );

  const AppButton.outlined({
    Key? key,
    required String label,
    VoidCallback? onPressed,
    IconData? icon,
    String? assetIcon,
    AppIconPosition iconPosition = AppIconPosition.left,
    bool isLoading = false,
    bool fullWidth = true,
    AppButtonVariant variant = AppButtonVariant.primary,
    bool destructive = false,
    AppButtonSize size = AppButtonSize.medium,
    double? height,
    double? iconSize,
    bool tintIcon = true,
    Color? foregroundColor,
    Color? backgroundColor,
    Color? disabledForegroundColor,
    Color? disabledBackgroundColor,
    MaterialTapTargetSize? tapTargetSize,
    double? radius,
  }) : this._(
         key: key,
         type: AppButtonType.outlined,
         label: label,
         onPressed: onPressed,
         icon: icon,
         assetIcon: assetIcon,
         iconPosition: iconPosition,
         isLoading: isLoading,
         fullWidth: fullWidth,
         variant: destructive ? AppButtonVariant.destructive : variant,
         size: size,
         height: height,
         iconSize: iconSize,
         tintIcon: tintIcon,
         foregroundColor: foregroundColor,
         backgroundColor: backgroundColor,
         disabledForegroundColor: disabledForegroundColor,
         disabledBackgroundColor: disabledBackgroundColor,
         tapTargetSize: tapTargetSize,
         radius: radius,
       );

  const AppButton.text({
    Key? key,
    required String label,
    VoidCallback? onPressed,
    IconData? icon,
    String? assetIcon,
    AppIconPosition iconPosition = AppIconPosition.left,
    bool isLoading = false,
    bool fullWidth = false,
    AppButtonVariant variant = AppButtonVariant.primary,
    bool destructive = false,
    AppButtonSize size = AppButtonSize.medium,
    double? height,
    double? iconSize,
    bool tintIcon = true,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    MaterialTapTargetSize? tapTargetSize,
    double? radius,
  }) : this._(
         key: key,
         type: AppButtonType.text,
         label: label,
         onPressed: onPressed,
         icon: icon,
         assetIcon: assetIcon,
         iconPosition: iconPosition,
         isLoading: isLoading,
         fullWidth: fullWidth,
         variant: destructive ? AppButtonVariant.destructive : variant,
         size: size,
         height: height,
         iconSize: iconSize,
         tintIcon: tintIcon,
         foregroundColor: foregroundColor,
         disabledForegroundColor: disabledForegroundColor,
         tapTargetSize: tapTargetSize,
         radius: radius,
       );

  // ---------------------------------------------------------------------------
  // Icon only (IconData or asset image). Always square, never full width.
  // ---------------------------------------------------------------------------
  const AppButton.iconOnly({
    Key? key,
    IconData? icon,
    String? assetIcon,
    VoidCallback? onPressed,
    AppButtonType type = AppButtonType.filled,
    AppButtonVariant variant = AppButtonVariant.primary,
    bool destructive = false,
    AppButtonSize size = AppButtonSize.medium,
    bool isLoading = false,
    double? height,
    double? iconSize,
    bool tintIcon = true,
    String? tooltip,
    bool useGradient = false,
    Color? foregroundColor,
    Color? backgroundColor,
    Color? disabledForegroundColor,
    Color? disabledBackgroundColor,
    MaterialTapTargetSize? tapTargetSize,
    double? radius,
  }) : this._(
         key: key,
         type: type,
         icon: icon,
         assetIcon: assetIcon,
         onPressed: onPressed,
         isLoading: isLoading,
         fullWidth: false,
         variant: destructive ? AppButtonVariant.destructive : variant,
         size: size,
         height: height,
         iconSize: iconSize,
         tintIcon: tintIcon,
         tooltip: tooltip,
         useGradient: useGradient,
         foregroundColor: foregroundColor,
         backgroundColor: backgroundColor,
         disabledForegroundColor: disabledForegroundColor,
         disabledBackgroundColor: disabledBackgroundColor,
         tapTargetSize: tapTargetSize,
         radius: radius,
       );

  // ---------------------------------------------------------------------------
  // Fields
  // ---------------------------------------------------------------------------
  final AppButtonType type;
  final AppButtonVariant variant;
  final AppButtonSize size;

  /// null = no text (icon only).
  final String? label;

  /// null = disabled.
  final VoidCallback? onPressed;

  /// Material icon. Ignored if [assetIcon] is set.
  final IconData? icon;

  /// Asset image path (png / jpg / webp). Takes priority over [icon].
  final String? assetIcon;

  /// Icon on the left or right of the label.
  final AppIconPosition iconPosition;

  /// Shows a spinner and ignores taps. Keeps the enabled colors.
  final bool isLoading;

  /// true = takes all available width, false = wraps content.
  final bool fullWidth;

  /// Overrides the height from [size] (e.g. compact dialogs).
  final double? height;

  /// Overrides icon size. Default: AppDim.smallIconSize (with label) /
  /// AppDim.mediumIconSize (icon only).
  final double? iconSize;

  /// true = asset image is tinted with the button's foreground color
  /// (good for single-color glyphs). false = keeps original colors
  /// (logos such as Google / Apple).
  final bool tintIcon;

  /// Tooltip + accessibility label for icon-only buttons.
  final String? tooltip;

  /// Paints the filled button with the shared brand card gradient instead of a
  /// flat fill. Disabled buttons keep the disabled palette.
  final bool useGradient;

  /// Optional foreground override (e.g. highlighted active state).
  final Color? foregroundColor;

  /// Optional background override for filled/outlined buttons (e.g. tinted
  /// semantic quick actions). Disabled buttons still use the disabled palette
  /// unless [disabledBackgroundColor] is supplied.
  final Color? backgroundColor;

  /// Optional disabled content color override (icon + label).
  final Color? disabledForegroundColor;

  /// Optional disabled background override.
  final Color? disabledBackgroundColor;

  /// Optional tap-target size override (e.g. compact gradient action buttons).
  final MaterialTapTargetSize? tapTargetSize;

  /// Optional corner radius override; defaults to [AppDim.rM].
  final double? radius;

  bool get _isIconOnly => label == null;

  // ---------------------------------------------------------------------------
  // Resolution helpers (colors only from AppPalette)
  // ---------------------------------------------------------------------------
  double get _height =>
      height ??
      switch (size) {
        AppButtonSize.large => AppDim.largeButtonHeight,
        AppButtonSize.medium => AppDim.mediumButtonHeight,
        AppButtonSize.small => AppDim.smallButtonHeight,
      };

  TextStyle get _textStyle => size == AppButtonSize.small
      ? AppTextStyle.bodyStrong
      : AppTextStyle.buttonLabel;

  Color _filledBackground(AppPalette c) =>
      backgroundColor ??
      switch (variant) {
        AppButtonVariant.primary => c.buttonFilledBackground,
        AppButtonVariant.secondary => c.buttonSecondaryBackground,
        AppButtonVariant.destructive => c.buttonDestructiveBackground,
        AppButtonVariant.inverse => c.buttonInverseBackground,
      };

  Color _outlinedBackground(AppPalette c) =>
      backgroundColor ??
      switch (variant) {
        AppButtonVariant.primary => c.buttonOutlinedBackground,
        // Outlined secondary is a true outline: transparent fill + border.
        AppButtonVariant.secondary => c.transparent,
        AppButtonVariant.destructive => c.errorBg,
        AppButtonVariant.inverse => c.buttonOutlinedBackground,
      };

  Color _foreground(AppPalette c) {
    if (type == AppButtonType.filled) {
      return switch (variant) {
        AppButtonVariant.primary => c.buttonFilledText,
        AppButtonVariant.secondary => c.buttonSecondaryText,
        AppButtonVariant.destructive => c.buttonDestructiveText,
        AppButtonVariant.inverse => c.buttonInverseText,
      };
    }
    if (type == AppButtonType.outlined) {
      return switch (variant) {
        AppButtonVariant.primary => c.buttonOutlinedText,
        AppButtonVariant.secondary => c.buttonSecondaryText,
        AppButtonVariant.destructive => c.error,
        AppButtonVariant.inverse => c.buttonOutlinedText,
      };
    }
    return switch (variant) {
      AppButtonVariant.primary => c.primaryText,
      AppButtonVariant.secondary => c.textSecondary,
      AppButtonVariant.destructive => c.error,
      AppButtonVariant.inverse => c.primaryText,
    };
  }

  Color _icon(AppPalette c) {
    if (type == AppButtonType.filled) {
      return switch (variant) {
        AppButtonVariant.primary => c.buttonFilledIcon,
        AppButtonVariant.secondary => c.buttonSecondaryIcon,
        AppButtonVariant.destructive => c.buttonDestructiveIcon,
        AppButtonVariant.inverse => c.buttonInverseIcon,
      };
    }
    if (type == AppButtonType.outlined) {
      return switch (variant) {
        AppButtonVariant.primary => c.buttonOutlinedIcon,
        AppButtonVariant.secondary => c.buttonSecondaryIcon,
        AppButtonVariant.destructive => c.iconError,
        AppButtonVariant.inverse => c.buttonOutlinedIcon,
      };
    }
    return switch (variant) {
      AppButtonVariant.primary => c.iconBrand,
      AppButtonVariant.secondary => c.iconSecondary,
      AppButtonVariant.destructive => c.iconError,
      AppButtonVariant.inverse => c.iconBrand,
    };
  }

  Widget _iconWidget(Color color, double s) {
    if (assetIcon != null) {
      return Image.asset(
        assetIcon!,
        width: s,
        height: s,
        fit: BoxFit.contain,
        color: tintIcon ? color : null,
      );
    }
    return Icon(icon, size: s, color: color);
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;

    final fg = foregroundColor ?? _foreground(c);
    final iconFg = foregroundColor ?? _icon(c);
    final disabledFg = disabledForegroundColor ?? c.buttonDisabledText;
    final disabledIconFg = disabledForegroundColor ?? c.buttonDisabledIcon;
    // Loading keeps the enabled look; only a truly disabled button greys out.
    final contentColor = enabled ? iconFg : disabledIconFg;

    final hasIcon = icon != null || assetIcon != null;
    final iSize =
        iconSize ??
        (_isIconOnly ? AppDim.mediumIconSize : AppDim.smallIconSize);

    Widget content;
    if (isLoading) {
      content = SizedBox(
        width: AppDim.smallIconSize,
        height: AppDim.smallIconSize,
        child: CircularProgressIndicator(
          strokeWidth: AppDim.spinnerStrokeWidth,
          color: contentColor,
        ),
      );
    } else if (_isIconOnly) {
      content = _iconWidget(contentColor, iSize);
    } else {
      final text = Flexible(
        child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
      final gap = AppGap.hS;
      final iconW = hasIcon ? _iconWidget(contentColor, iSize) : null;

      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (iconW != null && iconPosition == AppIconPosition.left) ...[
            iconW,
            gap,
          ],
          text,
          if (iconW != null && iconPosition == AppIconPosition.right) ...[
            gap,
            iconW,
          ],
        ],
      );
    }

    // While loading: keep enabled look, ignore taps.
    final VoidCallback? tap = isLoading ? (enabled ? () {} : null) : onPressed;
    final gradientEnabled =
        useGradient && type == AppButtonType.filled && enabled;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius ?? AppDim.rM),
    );
    final BorderSide buttonBorder = switch (variant) {
      // Outlined primary actions use the shared primary border color so their
      // tonal fill gets a clear, brand-matched edge.
      AppButtonVariant.primary when type == AppButtonType.outlined =>
        BorderSide(color: c.buttonPrimaryBorder, width: AppDim.borderWidth),
      // Filled secondary buttons are tonal with no outline; outlined secondary
      // controls (e.g. Reset) keep a crisp accent border.
      AppButtonVariant.secondary when type == AppButtonType.outlined =>
        BorderSide(
          color: c.buttonSecondaryBorder,
          width: AppDim.emphasisBorderWidth,
        ),
      _ => BorderSide.none,
    };

    // Icon-only is a fixed square; others stretch from a min height.
    final Size minSize = _isIconOnly
        ? Size(_height, _height)
        : Size(0, _height);
    final Size? fixedSize = _isIconOnly ? Size(_height, _height) : null;
    final EdgeInsets padding = _isIconOnly
        ? EdgeInsets.zero
        : EdgeInsets.symmetric(
            horizontal: size == AppButtonSize.small ? AppDim.m : AppDim.l,
          );

    final Widget button = switch (type) {
      AppButtonType.filled => ElevatedButton(
        onPressed: tap,
        style: ElevatedButton.styleFrom(
          backgroundColor: gradientEnabled
              ? c.transparent
              : _filledBackground(c),
          foregroundColor: fg,
          disabledBackgroundColor:
              disabledBackgroundColor ?? c.buttonDisabledBackground,
          disabledForegroundColor: disabledFg,
          minimumSize: minSize,
          fixedSize: fixedSize,
          padding: padding,
          shape: shape,
          side: buttonBorder,
          elevation: 0,
          shadowColor: c.transparent,
          surfaceTintColor: c.transparent,
          textStyle: _textStyle,
          tapTargetSize: tapTargetSize,
        ),
        child: content,
      ),
      AppButtonType.outlined => OutlinedButton(
        onPressed: tap,
        style: OutlinedButton.styleFrom(
          backgroundColor: _outlinedBackground(c),
          foregroundColor: fg,
          disabledBackgroundColor:
              disabledBackgroundColor ?? c.buttonDisabledBackground,
          disabledForegroundColor: disabledFg,
          minimumSize: minSize,
          fixedSize: fixedSize,
          padding: padding,
          shape: shape,
          side: buttonBorder,
          textStyle: _textStyle,
          tapTargetSize: tapTargetSize,
        ),
        child: content,
      ),
      AppButtonType.text => TextButton(
        onPressed: tap,
        style: TextButton.styleFrom(
          foregroundColor: fg,
          disabledForegroundColor: disabledFg,
          minimumSize: minSize,
          fixedSize: fixedSize,
          padding: padding,
          shape: shape,
          textStyle: _textStyle,
          tapTargetSize: tapTargetSize,
        ),
        child: content,
      ),
    };

    final Widget decorated = gradientEnabled
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.gradientStart, c.gradientEnd],
              ),
              borderRadius: BorderRadius.circular(radius ?? AppDim.rM),
            ),
            child: button,
          )
        : button;

    Widget result = (fullWidth && !_isIconOnly)
        ? SizedBox(width: double.infinity, child: decorated)
        : decorated;

    if (_isIconOnly && tooltip != null) {
      result = AppTooltip(message: tooltip!, child: result);
    }
    return result;
  }
}

// -----------------------------------------------------------------------------
// USAGE
// -----------------------------------------------------------------------------
// Primary (filled)           AppButton.filled(label: 'Save', onPressed: () {})
// Inverse filled             AppButton.filled(label: 'Add', variant: AppButtonVariant.inverse, onPressed: () {})
// Disabled                   AppButton.filled(label: 'Save')            // onPressed null
// Loading                    AppButton.filled(label: 'Save', isLoading: true, onPressed: () {})
// Secondary (tonal)         AppButton.filled(label: 'Skip', variant: AppButtonVariant.secondary, onPressed: () {})
// Outlined                   AppButton.outlined(label: 'Cancel', onPressed: () {})
// Outlined secondary         AppButton.outlined(label: 'Reset', variant: AppButtonVariant.secondary, onPressed: () {})
// Destructive                AppButton.filled(label: 'Delete', destructive: true, onPressed: () {})
// Text only                  AppButton.text(label: 'Forgot password?', onPressed: () {})
// Icon left + text           AppButton.filled(label: 'Add', icon: Icons.add, onPressed: () {})
// Icon right + text          AppButton.filled(label: 'Next', icon: Icons.arrow_forward,
//                              iconPosition: AppIconPosition.right, onPressed: () {})
// Asset image + text         AppButton.outlined(label: 'Continue with Google',
//                              assetIcon: 'assets/images/google.png', tintIcon: false, onPressed: () {})
// Icon only                  AppButton.iconOnly(icon: Icons.close, type: AppButtonType.outlined,
//                              tooltip: 'Close', onPressed: () {})
// Asset icon only            AppButton.iconOnly(assetIcon: 'assets/icons/share.png', onPressed: () {})
// Sizes                      size: AppButtonSize.large / medium / small
// Wrap content width         fullWidth: false
// Inside a Row               Row(children: [Expanded(child: AppButton.outlined(...)), AppGap.hS,
//                              Expanded(child: AppButton.filled(...))])
