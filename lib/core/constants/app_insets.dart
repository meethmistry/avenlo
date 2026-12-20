import 'package:flutter/widgets.dart';
import 'app_dimensions.dart';

/// Ready-made EdgeInsets.  Usage: padding: AppInsets.screen
abstract class AppInsets {
  static EdgeInsets get screen =>
      EdgeInsets.symmetric(horizontal: AppDim.m);

  static EdgeInsets get allS => EdgeInsets.all(AppDim.s);
  static EdgeInsets get allM => EdgeInsets.all(AppDim.m);
  static EdgeInsets get allL => EdgeInsets.all(AppDim.l);

  static EdgeInsets get hM => EdgeInsets.symmetric(horizontal: AppDim.m);
  static EdgeInsets get hL => EdgeInsets.symmetric(horizontal: AppDim.l);
  static EdgeInsets get vS => EdgeInsets.symmetric(vertical: AppDim.s);
  static EdgeInsets get vM => EdgeInsets.symmetric(vertical: AppDim.m);
}

/// Spacing widgets.  Usage: AppGap.vM  (vertical 16) / AppGap.hS (horizontal 8)
abstract class AppGap {
  static Widget get vXS => SizedBox(height: AppDim.xs);
  static Widget get vS => SizedBox(height: AppDim.s);
  static Widget get vM => SizedBox(height: AppDim.m);
  static Widget get vL => SizedBox(height: AppDim.l);
  static Widget get vXL => SizedBox(height: AppDim.xl);

  static Widget get hS => SizedBox(width: AppDim.s);
  static Widget get hM => SizedBox(width: AppDim.m);
  static Widget get hL => SizedBox(width: AppDim.l);
}
