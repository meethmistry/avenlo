import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/shared/finance/payment_method_label.dart';

import '../../data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/presentation/constants/transaction_strings.dart';

/// Responsive date and payment method fields for the transaction form.
class TransactionDatePaymentFields extends StatelessWidget {
  const TransactionDatePaymentFields({
    super.key,
    required this.date,
    required this.paymentMethod,
    required this.onPickDate,
    required this.onPaymentChanged,
  });

  final DateTime date;
  final PaymentMethod paymentMethod;
  final VoidCallback onPickDate;
  final ValueChanged<PaymentMethod> onPaymentChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stackFields =
            constraints.maxWidth < AppDim.compactWidthBreakpoint ||
            MediaQuery.textScalerOf(context).scale(1) >
                AppDim.largeTextScaleThreshold;
        final dateField = AppSelectField(
          label: AppStrings.date,
          onTap: onPickDate,
          trailing: Icon(
            Icons.calendar_today_outlined,
            size: AppDim.smallIconSize,
            color: c.textSecondary,
          ),
          child: Text(
            AppDateFormats.date(date),
            style: context.text.bodyMedium,
          ),
        );
        final paymentField = AppDropdownField<PaymentMethod>(
          label: TransactionStrings.paymentMethod,
          value: paymentMethod,
          items: {
            for (final method in PaymentMethod.values)
              method: paymentMethodLabel(method),
          },
          onChanged: (value) {
            if (value != null) {
              onPaymentChanged(value);
            }
          },
        );
        if (stackFields) {
          return Column(children: [dateField, AppGap.vS, paymentField]);
        }
        return Row(
          children: [
            Expanded(child: dateField),
            AppGap.hS,
            Expanded(child: paymentField),
          ],
        );
      },
    );
  }
}
