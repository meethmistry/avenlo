import '../utils/app_size.dart';

/// Spacing, radius, icon and component sizes (scaled for the device).
abstract class AppDim {
  // Spacing (use for padding AND gaps)
  static double get xs => AppSize.w(4);
  static double get s => AppSize.w(8);
  static double get m => AppSize.w(16);
  static double get l => AppSize.w(24);
  static double get xl => AppSize.w(32);
  static double get xxl => AppSize.w(48);

  // Radius (fixed, no scaling needed)
  static const double rS = 8;
  static const double rM = 12;
  static const double rL = 16;
  static const double rXL = 24;
  static const double rFull = 999;

  // Icons
  static double get iconS => AppSize.w(18);
  static double get iconM => AppSize.w(24);
  static double get iconL => AppSize.w(32);

  // Components
  static double get buttonHeight => AppSize.h(52);
  static double get navBarHeight => AppSize.h(64);
  static double get logoM => AppSize.w(64);
  static double get logoL => AppSize.w(96);
  static double get logoXL => AppSize.w(140);
}
