import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_motion.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Credit card utilization warning threshold (above 50% is moderate usage).
const double creditUtilizationWarningThreshold = 50;

/// Credit card utilization danger threshold (above 80% is high usage).
const double creditUtilizationDangerThreshold = 80;

/// Credit card utilization cap. Values above this are over limit.
const double creditUtilizationLimit = 100;

/// Status color for a credit card utilization percentage (text / labels).
Color creditUtilizationColor(BuildContext context, double utilizationPercent) {
  final c = context.colors;
  if (utilizationPercent > creditUtilizationDangerThreshold) {
    return c.creditDanger;
  }
  if (utilizationPercent > creditUtilizationWarningThreshold) return c.warning;
  return c.success;
}

/// Fill color for the credit utilization bar.
Color creditUtilizationBarColor(
  BuildContext context,
  double utilizationPercent,
) {
  final c = context.colors;
  if (utilizationPercent > creditUtilizationDangerThreshold) {
    return c.creditDanger;
  }
  if (utilizationPercent > creditUtilizationWarningThreshold) {
    return c.warningBar;
  }
  return c.successBar;
}

bool isCreditUtilizationOverLimit(double utilizationPercent) =>
    utilizationPercent > creditUtilizationLimit;

/// Formats the actual utilization percentage, keeping up to two decimals and
/// never clamping values above 100%.
String formatCreditUtilizationPercent(double utilizationPercent) {
  final fixed = utilizationPercent.toStringAsFixed(2);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return AppStrings.percent(trimmed);
}

/// Shared credit card utilization bar used by wallet tiles and wallet details.
///
/// The bar fills by credit USED (not credit remaining) and its label reports
/// the used percentage. Inactive wallets swap every status color for the
/// neutral inactive palette so no green, amber or red leaks through.
class CreditUtilizationIndicator extends StatelessWidget {
  const CreditUtilizationIndicator({
    super.key,
    required this.utilizationPercent,
    this.overLimit,
    this.inactive = false,
    this.showLabel = true,
  });

  /// Outstanding / limit percentage used for the bar fill, label and color.
  final double utilizationPercent;

  /// Overrides the over-limit state; inferred from utilization when omitted.
  final bool? overLimit;

  /// Uses neutral grey tokens instead of status colors.
  final bool inactive;

  /// Whether to render the used-percentage label below the bar.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isOverLimit =
        overLimit ?? isCreditUtilizationOverLimit(utilizationPercent);
    final statusColor = inactive
        ? c.walletInactiveIcon
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationColor(context, utilizationPercent);
    final barColor = inactive
        ? c.walletInactiveBar
        : isOverLimit
        ? c.creditDanger
        : creditUtilizationBarColor(context, utilizationPercent);
    final trackColor = inactive ? c.walletInactiveTile : c.progressTrack;
    final barValue = isOverLimit
        ? 1.0
        : (utilizationPercent / creditUtilizationLimit)
              .clamp(0.0, 1.0)
              .toDouble();
    final label = FinanceStrings.creditUsed(
      formatCreditUtilizationPercent(utilizationPercent),
    );

    final bar = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: barValue),
      duration: AppMotion.standard,
      curve: AppMotion.standardCurve,
      builder: (context, animatedValue, _) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: barColor),
        duration: AppMotion.standard,
        curve: AppMotion.standardCurve,
        builder: (context, animatedColor, _) => LinearProgressIndicator(
          value: animatedValue,
          minHeight: AppDim.progressBarHeight,
          borderRadius: BorderRadius.circular(AppDim.rFull),
          backgroundColor: trackColor,
          color: animatedColor ?? barColor,
        ),
      ),
    );

    if (!showLabel) return bar;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        AppGap.vXS,
        Row(
          children: [
            TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: statusColor),
              duration: AppMotion.standard,
              curve: AppMotion.standardCurve,
              builder: (context, animatedColor, _) => Text(
                label,
                style: context.text.labelSmall?.copyWith(
                  color: animatedColor ?? statusColor,
                  fontWeight: AppTextStyle.weightBold,
                ),
              ),
            ),
            if (isOverLimit) ...[
              AppGap.hS,
              Expanded(
                child: Text(
                  FinanceStrings.overLimit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: context.text.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
