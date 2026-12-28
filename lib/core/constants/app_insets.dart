import 'package:flutter/widgets.dart';
import 'app_dimensions.dart';
import '../utils/app_size.dart';

/// Ready-made EdgeInsets.  Usage: padding: AppInsets.screen
abstract class AppInsets {
  static EdgeInsets get screen => EdgeInsets.symmetric(horizontal: AppDim.m);

  static EdgeInsets get allXS => EdgeInsets.all(AppDim.xs);
  static EdgeInsets get allS => EdgeInsets.all(AppDim.s);
  static EdgeInsets get allM => EdgeInsets.all(AppDim.m);
  static EdgeInsets get allL => EdgeInsets.all(AppDim.l);

  static EdgeInsets get hXS => EdgeInsets.symmetric(horizontal: AppDim.xs);
  static EdgeInsets get hS => EdgeInsets.symmetric(horizontal: AppDim.s);
  static EdgeInsets get hM => EdgeInsets.symmetric(horizontal: AppDim.m);
  static EdgeInsets get hL => EdgeInsets.symmetric(horizontal: AppDim.l);
  static EdgeInsets get vS => EdgeInsets.symmetric(vertical: AppDim.s);
  static EdgeInsets get vM => EdgeInsets.symmetric(vertical: AppDim.m);
  static EdgeInsets get vL => EdgeInsets.symmetric(vertical: AppDim.l);

  static EdgeInsets get vXXS => EdgeInsets.symmetric(vertical: AppDim.xxs);
  static EdgeInsets get vXS => EdgeInsets.symmetric(vertical: AppDim.xs);
  static EdgeInsets get vXL => EdgeInsets.symmetric(vertical: AppDim.xl);

  static EdgeInsets get hXXS => EdgeInsets.symmetric(horizontal: AppDim.xxs);

  static EdgeInsets get topXXS => EdgeInsets.only(top: AppDim.xxs);
  static EdgeInsets get topXS => EdgeInsets.only(top: AppDim.xs);
  static EdgeInsets get bottomXS => EdgeInsets.only(bottom: AppDim.xs);
  static EdgeInsets get bottomS => EdgeInsets.only(bottom: AppDim.s);
  static EdgeInsets get bottomM => EdgeInsets.only(bottom: AppDim.m);
  static EdgeInsets get leftXS => EdgeInsets.only(left: AppDim.xs);
  static EdgeInsets get rightXS => EdgeInsets.only(right: AppDim.xs);

  static EdgeInsets get dialogHeader =>
      EdgeInsets.fromLTRB(AppDim.m, AppDim.m, AppDim.m, 0);
  static EdgeInsets get dialogContent =>
      EdgeInsets.fromLTRB(AppDim.l, AppDim.m, AppDim.l, 0);
  static EdgeInsets get dialogMessage =>
      EdgeInsets.fromLTRB(AppDim.l, AppDim.s, AppDim.l, 0);

  static EdgeInsets get sectionHeader =>
      EdgeInsets.only(top: AppDim.s, bottom: AppDim.xs);
  static EdgeInsets get sheetHeader =>
      EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.s);
  static EdgeInsets get sheetContent =>
      EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m);

  /// Standard bottom gutter plus the system gesture inset.
  static double bottomSafe(BuildContext context) =>
      AppDim.l + MediaQuery.viewPaddingOf(context).bottom;

  /// Bottom padding for tabbed pages above the bottom navigation bar.
  static double bottomNavSafe(BuildContext context) =>
      bottomSafe(context) + AppDim.navBarHeight;

  /// Standard scrollable page padding with a safe-area-aware bottom edge.
  static EdgeInsets page(BuildContext context, {double? top, double? bottom}) =>
      EdgeInsets.fromLTRB(
        AppDim.m,
        top ?? AppDim.s,
        AppDim.m,
        bottom ?? bottomSafe(context),
      );

  static EdgeInsets get dialog =>
      EdgeInsets.symmetric(horizontal: AppDim.m, vertical: AppDim.l);

  /// Centered overlay padding: leaves the shared panel width for the screen.
  static EdgeInsets get overlay => EdgeInsets.symmetric(
    horizontal: AppSize.wp(AppDim.overlaySideInsetPercent),
    vertical: AppDim.l,
  );

  /// Custom parameterized EdgeInsets.
  static EdgeInsets custom({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) {
    return EdgeInsets.only(left: left, top: top, right: right, bottom: bottom);
  }

  /// Custom symmetric padding.
  static EdgeInsets symmetric({double horizontal = 0, double vertical = 0}) {
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  }

  /// Custom uniform padding.
  static EdgeInsets all(double value) => EdgeInsets.all(value);
}

/// Spacing widgets.  Usage: AppGap.vM  (vertical 16) / AppGap.hS (horizontal 8)
abstract class AppGap {
  static Widget get vXXS => SizedBox(height: AppDim.xxs);
  static Widget get vXS => SizedBox(height: AppDim.xs);
  static Widget get vXS15 => SizedBox(height: AppDim.xs15);
  static Widget get vS => SizedBox(height: AppDim.s);
  static Widget get vM => SizedBox(height: AppDim.m);
  static Widget get vL => SizedBox(height: AppDim.l);
  static Widget get vXL => SizedBox(height: AppDim.xl);

  static Widget get hXXS => SizedBox(width: AppDim.xxs);
  static Widget get hXS => SizedBox(width: AppDim.xs);
  static Widget get hXS15 => SizedBox(width: AppDim.xs15);
  static Widget get hS => SizedBox(width: AppDim.s);
  static Widget get hM => SizedBox(width: AppDim.m);
  static Widget get hL => SizedBox(width: AppDim.l);
}
