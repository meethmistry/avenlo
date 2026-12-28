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
  static Widget get hS => SizedBox(width: AppDim.s);
  static Widget get hM => SizedBox(width: AppDim.m);
  static Widget get hL => SizedBox(width: AppDim.l);
}
