import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

/// Display label for a transaction payment method.
String paymentMethodLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => FinanceStrings.cash,
  PaymentMethod.upi => FinanceStrings.upi,
  PaymentMethod.bankTransfer => FinanceStrings.bankTransfer,
  PaymentMethod.debitCard => FinanceStrings.debitCard,
  PaymentMethod.creditCard => FinanceStrings.creditCard,
  PaymentMethod.netBanking => FinanceStrings.netBanking,
  PaymentMethod.other => FinanceStrings.other,
};
