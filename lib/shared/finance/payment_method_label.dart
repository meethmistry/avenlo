import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';

/// Display label for a transaction payment method.
String paymentMethodLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => AppStrings.cash,
  PaymentMethod.upi => AppStrings.upi,
  PaymentMethod.bankTransfer => AppStrings.bankTransfer,
  PaymentMethod.debitCard => AppStrings.debitCard,
  PaymentMethod.creditCard => AppStrings.creditCard,
  PaymentMethod.netBanking => AppStrings.netBanking,
  PaymentMethod.other => AppStrings.other,
};
