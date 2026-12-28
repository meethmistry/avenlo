import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';

/// Shared surface card used across pages, dialogs, overlays and bars.
///
/// Uses the app-wide card radius [AppDim.rM], the palette surface color and a
/// soft two-layer shadow. Cards are borderless and clip their own content when
/// needed; shadows always paint outside the clipped area. Handles clipping and
/// an optional ripple tap target so screens never re-declare the same
/// [BoxDecoration].
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadiusGeometry,
    this.color,
    this.border,
    this.boxShadow,
    this.clipBehavior = Clip.none,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Custom per-corner radius for special full-bleed panels (e.g. top-only
  /// onboarding panels). Regular cards and tiles always use [AppDim.rM].
  final BorderRadius? borderRadiusGeometry;

  final Color? color;

  /// Optional outline drawn around the card (e.g. selected settings cards).
  final BoxBorder? border;

  final List<BoxShadow>? boxShadow;
  final Clip clipBehavior;
  final VoidCallback? onTap;

  /// Soft card/tile shadow tuned for both light and dark themes.
  static List<BoxShadow> cardShadow(BuildContext context) =>
      context.colors.cardShadow;

  /// Soft floating shadow shared by dialogs, overlays and raised panels.
  static List<BoxShadow> floatingShadow(BuildContext context) {
    final c = context.colors;
    return [
      BoxShadow(
        color: c.shadowKey,
        blurRadius: AppDim.shadowKeyBlur,
        offset: Offset(0, AppDim.shadowKeyOffset),
      ),
      BoxShadow(
        color: c.shadow.withValues(alpha: AppPalette.alphaShadow),
        blurRadius: AppDim.shadowBlur,
        spreadRadius: AppDim.shadowAmbientSpread,
        offset: Offset(0, AppDim.shadowOffset),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = borderRadiusGeometry ?? BorderRadius.circular(AppDim.rM);
    final resolvedColor = color ?? c.surface;

    final decoration = BoxDecoration(
      color: resolvedColor,
      borderRadius: radius,
      border: border,
      boxShadow: boxShadow ?? c.cardShadow,
    );

    if (onTap != null) {
      return Container(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: clipBehavior == Clip.none
              ? Clip.antiAlias
              : clipBehavior,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      );
    }

    Widget content = child;
    if (clipBehavior != Clip.none) {
      content = ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: content),
      );
      return Container(decoration: decoration, child: content);
    }

    return Container(padding: padding, decoration: decoration, child: content);
  }
}
