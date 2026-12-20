import 'package:flutter/material.dart';
import '../utils/app_size.dart';

/// Sizes / weights only — NO colors. Colors come from the theme, so the same
/// style works in light and dark. Prefer `context.text.xxx`; use these
/// directly only for special cases (e.g. AppTextStyle.amount).
abstract class AppTextStyle {
  static TextStyle get display => TextStyle(
      fontSize: AppSize.sp(32), fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.5);
  static TextStyle get headline => TextStyle(
      fontSize: AppSize.sp(24), fontWeight: FontWeight.w600, height: 1.25, letterSpacing: -0.3);
  static TextStyle get title => TextStyle(
      fontSize: AppSize.sp(18), fontWeight: FontWeight.w600, height: 1.3);
  static TextStyle get subtitle => TextStyle(
      fontSize: AppSize.sp(16), fontWeight: FontWeight.w500, height: 1.4);
  static TextStyle get bodyLarge => TextStyle(
      fontSize: AppSize.sp(16), fontWeight: FontWeight.w400, height: 1.5);
  static TextStyle get body => TextStyle(
      fontSize: AppSize.sp(14), fontWeight: FontWeight.w400, height: 1.45);
  static TextStyle get caption => TextStyle(
      fontSize: AppSize.sp(12), fontWeight: FontWeight.w400, height: 1.4);
  static TextStyle get overline => TextStyle(
      fontSize: AppSize.sp(11), fontWeight: FontWeight.w600, height: 1.2, letterSpacing: 0.4);
  static TextStyle get button => TextStyle(
      fontSize: AppSize.sp(16), fontWeight: FontWeight.w600, height: 1.2);

  /// Money values: equal-width digits so amounts line up in lists.
  static TextStyle get amount => TextStyle(
        fontSize: AppSize.sp(28),
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
