import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';

import 'wallet_activity.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class WalletActivityList extends StatelessWidget {
  const WalletActivityList({
    super.key,
    required this.activities,
    required this.onTap,
    this.emptyMessage = FinanceStrings.noWalletTransactions,
    this.showDateHeaders = true,
  });

  final List<WalletActivity> activities;
  final ValueChanged<WalletActivity> onTap;
  final String emptyMessage;
  final bool showDateHeaders;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (activities.isEmpty) {
      return Padding(
        padding: AppInsets.vXL,
        child: Center(
          child: AppStateView(
            type: AppStateViewType.empty,
            description: emptyMessage,
            descriptionTextAlign: TextAlign.start,
          ),
        ),
      );
    }

    if (!showDateHeaders) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < activities.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == activities.length - 1 ? 0 : AppDim.cardGap,
              ),
              child: _ActivityTile(
                activity: activities[i],
                onTap: () => onTap(activities[i]),
              ),
            ),
        ],
      );
    }

    final groups = <DateTime, List<WalletActivity>>{};
    for (final activity in activities) {
      final dt = DateTime.fromMillisecondsSinceEpoch(activity.date);
      final day = DateTime(dt.year, dt.month, dt.day);
      groups.putIfAbsent(day, () => <WalletActivity>[]).add(activity);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in days) ...[
          Padding(
            padding: AppInsets.sectionHeader,
            child: Text(
              AppDateFormats.weekdayDate(day),
              style: context.text.labelSmall?.copyWith(color: c.textSecondary),
            ),
          ),
          for (final activity in groups[day]!)
            Padding(
              padding: EdgeInsets.only(bottom: AppDim.cardGap),
              child: _ActivityTile(
                activity: activity,
                onTap: () => onTap(activity),
              ),
            ),
        ],
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity, required this.onTap});

  final WalletActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final typeLabel = switch (activity.type) {
      WalletActivityType.income => AppStrings.income,
      WalletActivityType.expense => AppStrings.expense,
      WalletActivityType.transferIn ||
      WalletActivityType.transferOut ||
      WalletActivityType.transfer =>
        activity.isCreditCardPayment
            ? FinanceStrings.creditCardPayment
            : AppStrings.transfer,
    };
    final (IconData icon, Color color) = switch (activity.type) {
      WalletActivityType.income => (Icons.south_west_rounded, c.success),
      WalletActivityType.expense => (Icons.north_east_rounded, c.error),
      WalletActivityType.transferIn => (
        activity.isCreditCardPayment
            ? Icons.credit_card_outlined
            : Icons.call_received_rounded,
        c.info,
      ),
      WalletActivityType.transferOut => (
        activity.isCreditCardPayment
            ? Icons.credit_card_outlined
            : Icons.call_made_rounded,
        c.warning,
      ),
      WalletActivityType.transfer => (
        activity.isCreditCardPayment
            ? Icons.credit_card_outlined
            : Icons.swap_horiz_rounded,
        c.info,
      ),
    };
    final route =
        activity.fromWalletName != null && activity.toWalletName != null
        ? AppStrings.route(activity.fromWalletName!, activity.toWalletName!)
        : null;
    final subtitleParts = <String>[
      typeLabel,
      ?route,
      if (activity.categoryName != null) activity.categoryName!,
      if (activity.walletName != null) activity.walletName!,
      if (activity.description != null &&
          activity.description!.trim().isNotEmpty)
        activity.description!.trim(),
      if (activity.note != null && activity.note!.trim().isNotEmpty)
        activity.note!.trim(),
    ];
    final time = AppDateFormats.time(
      DateTime.fromMillisecondsSinceEpoch(activity.date),
    );
    final formattedAmount = formatBalanceAmount(
      activity.amount,
      activity.currencyCode,
    );
    final amountText = switch (activity.type) {
      WalletActivityType.income || WalletActivityType.transferIn =>
        AppStrings.signedAmount(positive: true, amount: formattedAmount),
      WalletActivityType.expense || WalletActivityType.transferOut =>
        AppStrings.signedAmount(positive: false, amount: formattedAmount),
      WalletActivityType.transfer => formattedAmount,
    };
    final amountStyle = AppTextStyle.amountSmall.copyWith(color: color);

    return WalletCard(
      onTap: onTap,
      borderless: true,
      color: c.walletCard,
      boxShadow: c.walletCardShadow,
      padding: AppInsets.allM,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScaler = MediaQuery.textScalerOf(context);
          final amountPainter = TextPainter(
            text: TextSpan(text: amountText, style: amountStyle),
            textDirection: Directionality.of(context),
            textScaler: textScaler,
            maxLines: 1,
          )..layout();
          final stackAmount =
              constraints.maxWidth < AppDim.compactActivityWidthBreakpoint ||
              textScaler.scale(1) > AppDim.largeTextScaleThreshold ||
              amountPainter.width >
                  constraints.maxWidth * AppDim.compactAmountMaxWidthRatio;

          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                activity.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.bodyStrong.copyWith(color: c.textPrimary),
              ),
              AppGap.vXXS,
              Text(
                subtitleParts.isEmpty
                    ? time
                    : AppStrings.meta(
                        subtitleParts.join(AppStrings.metaSeparator),
                        time,
                      ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodySmall?.copyWith(color: c.textSecondary),
              ),
              if (stackAmount) ...[
                AppGap.vXS,
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    amountText,
                    softWrap: true,
                    textAlign: TextAlign.right,
                    style: amountStyle,
                  ),
                ),
              ],
            ],
          );

          return Row(
            crossAxisAlignment: stackAmount
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              AppIconBadge(
                icon: icon,
                color: color,
                background: c.tint(color),
                size: AppDim.largeIconSize,
                circle: true,
              ),
              AppGap.hS,
              Expanded(child: details),
              if (!stackAmount) ...[
                AppGap.hS,
                Text(amountText, maxLines: 1, style: amountStyle),
              ],
            ],
          );
        },
      ),
    );
  }
}
