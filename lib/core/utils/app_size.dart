import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

/// Mobile-only scaling against a 375 x 812 design.
/// Context-free so it is safe to use inside ThemeData.
/// Scale is clamped, so very small / very large phones never go extreme.
abstract class AppSize {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static double _scaleW = 1;
  static double _scaleH = 1;

  static double _screenW = _designWidth;
  static double _screenH = _designHeight;

  /// Call once in main() after WidgetsFlutterBinding.ensureInitialized().
  static void init() {
    final view = ui.PlatformDispatcher.instance.views.first;
    final size = view.physicalSize / view.devicePixelRatio;
    _screenW = size.width;
    _screenH = size.height;
    _scaleW = (size.width / _designWidth).clamp(0.85, 1.15).toDouble();
    _scaleH = (size.height / _designHeight).clamp(0.85, 1.15).toDouble();
  }

  /// Call at the very start of the root widget's build(), NOT in main().
  static void update(Size size) {
    if (size.width <= 0 || size.height <= 0) return; // screen not ready yet
    _screenW = size.width;
    _screenH = size.height;
    _scaleW = (size.width / _designWidth).clamp(0.85, 1.15).toDouble();
    _scaleH = (size.height / _designHeight).clamp(0.85, 1.15).toDouble();
  }

  /// Width / padding / icon / radius.
  static double w(double v) => v * _scaleW;

  /// Height / vertical spacing.
  static double h(double v) => v * _scaleH;

  /// Font size (gentler range than w()).
  static double sp(double v) =>
      v * math.min(_scaleW, _scaleH).clamp(0.9, 1.1).toDouble();

  /// Percent of screen width.  AppSize.wp(50) = half the screen width.
  static double wp(double percent) => _screenW * percent / 100;

  /// Percent of screen height.  AppSize.hp(10) = 10% of the screen height.
  static double hp(double percent) => _screenH * percent / 100;
}
