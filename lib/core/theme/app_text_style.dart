import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/app_size.dart';

/// Font sizes only — NO colors and NO component names. Colors come from the
/// theme, so the same size token works in light and dark.
///
/// Scale:
///  xxs  = 12   xs = 14   s = 16   m = 18
///  l    = 20   xl = 24   xxl = 30   xxxl = 36
abstract class AppTextStyle {
  /// Android's platform default is Roboto, which is also what [ThemeData]
  /// uses for the Material text theme. Naming it explicitly keeps text styles
  /// used directly by widgets (outside the theme merge) on that same font.
  static String? get _fontFamily =>
      defaultTargetPlatform == TargetPlatform.android ? 'Roboto' : null;

  static TextStyle get xxs => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(12),
    fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static TextStyle get xs => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(14),
    fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static TextStyle get s => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(16),
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static TextStyle get m => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(18),
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
  static TextStyle get l => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(20),
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static TextStyle get xl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(24),
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.3,
  );
  static TextStyle get xxl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(30),
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle get xxxl => TextStyle(
    fontFamily: _fontFamily,
    fontSize: AppSize.sp(36),
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.5,
  );

  // ---------- Semantic styles ----------
  /// Uppercase section / group heading (12px, semibold, wide tracking).
  static TextStyle get sectionLabel => xxs.copyWith(
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.8,
  );

  /// Default body copy with roomier line height (16px).
  static TextStyle get bodyLarge => s.copyWith(height: 1.5);

  /// Compact supporting copy (13px).
  static TextStyle get bodyCompact =>
      xs.copyWith(fontSize: AppSize.sp(13), height: 1.4);

  /// Small caption / navigation label (12px, semibold, tracked).
  static TextStyle get captionLabel => xxs.copyWith(
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.4,
  );

  /// Compact label above or beside a value (14px, semibold).
  static TextStyle get fieldLabel => xs.copyWith(fontWeight: FontWeight.w600);

  /// Emphasized body text for labels and titles (16px, semibold).
  static TextStyle get bodyStrong => s.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get headerStrong => m.copyWith(fontWeight: FontWeight.w600);

  /// Button label (16px, semibold, compact line height).
  static TextStyle get buttonLabel =>
      s.copyWith(fontWeight: FontWeight.w600, height: 1.2);

  /// Large monetary amount (24px, bold, tabular digits).
  static TextStyle get numericAmount => xl.copyWith(
    fontWeight: FontWeight.w700,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Medium monetary amount (18px, bold, tabular digits).
  static TextStyle get amountMedium => m.copyWith(
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Compact monetary amount (16px, bold, tabular digits).
  static TextStyle get amountSmall => s.copyWith(
    fontWeight: FontWeight.w700,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Uppercase-like filter group caption (14px, bold, slightly tracked).
  static TextStyle get filterGroupLabel =>
      xs.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2);

  /// Inline field validation text (12px, medium, compact line height).
  static TextStyle get fieldError =>
      xxs.copyWith(fontWeight: FontWeight.w500, letterSpacing: 0, height: 1.3);

  /// Form-level error banner text (14px, medium, compact line height).
  static TextStyle get formError =>
      xs.copyWith(fontWeight: FontWeight.w500, height: 1.35);

  /// Small count badge label (12px, bold, tight).
  static TextStyle get countBadge =>
      xxs.copyWith(fontWeight: FontWeight.w700, height: 1, letterSpacing: 0);

  /// Bottom navigation label (12px, semibold, tight).
  static TextStyle get navBarLabel =>
      xxs.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0, height: 1.1);

  /// Strong caption (12px, bold).
  static TextStyle get captionStrong =>
      xxs.copyWith(fontWeight: FontWeight.w700);

  /// Compact bold caption (12px, bold, tight).
  static TextStyle get compactCaption =>
      xxs.copyWith(fontWeight: FontWeight.w700, height: 1.1);

  /// Compact bold amount (14px, bold, tight).
  static TextStyle get compactAmount =>
      xs.copyWith(fontWeight: FontWeight.w700, height: 1.2);
}
