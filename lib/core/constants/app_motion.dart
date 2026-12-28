import 'package:flutter/animation.dart';

/// Centralized animation durations and curves.
///
/// Names describe the role of the motion so timings stay consistent and can be
/// adjusted in one place without touching individual widgets.
abstract class AppMotion {
  // ---------- Durations ----------
  /// Small control state changes: chip selection, overlay enter, symbol swap.
  static const Duration fast = Duration(milliseconds: 180);

  /// Visibility and counter swaps.
  static const Duration quick = Duration(milliseconds: 200);

  /// Expandable list / section transitions.
  static const Duration expand = Duration(milliseconds: 220);

  /// Page and tab switching, plus the reverse page transition.
  static const Duration pageSwitch = Duration(milliseconds: 280);

  /// Standard indicator and tab-bar transitions.
  static const Duration standard = Duration(milliseconds: 300);

  /// Forward page transition and onboarding paging.
  static const Duration pageTransition = Duration(milliseconds: 350);

  /// Larger content swaps such as onboarding panel slides.
  static const Duration contentSwitch = Duration(milliseconds: 380);

  /// Splash brand reveal.
  static const Duration splashReveal = Duration(milliseconds: 900);

  /// Splash hold before navigating to the next route.
  static const Duration splashHold = Duration(seconds: 3);

  /// Looping ambient motion such as the onboarding artwork float.
  static const Duration ambientLoop = Duration(seconds: 3);

  // ---------- Curves ----------
  /// Primary ease for entering and state-changing animations.
  static const Curve standardCurve = Curves.easeOutCubic;

  /// Reverse ease for page transitions going back.
  static const Curve reverseCurve = Curves.easeInCubic;

  /// Gentle symmetric ease for looping ambient motion.
  static const Curve ambientCurve = Curves.easeInOut;

  /// Progress / loading ease.
  static const Curve progressCurve = Curves.easeInOutCubic;

  // ---------- Enter scale ranges ----------
  static const double overlayScaleStart = 0.96;
  static const double overlayScaleRange = 0.04;
  static const double splashScaleStart = 0.92;
  static const double splashScaleRange = 0.08;

  // ---------- Page transition parallax ----------
  static const double pageSlideFraction = 0.2;
}
