/// Copy specific to transactions list, detail, and forms.
abstract class TransactionStrings {
  static const transactionNotFound = 'Transaction not found';

  static const couldNotSaveTransaction = 'Could not save transaction.';

  static const couldNotDeleteTransaction = 'Could not delete transaction.';

  static const transactionDetails = 'Transaction details';

  static const editTransaction = 'Edit transaction';

  static const deleteTransactionTitle = 'Delete transaction?';

  static const deleteTransactionBody =
      'This transaction will be removed and wallet balances will be recalculated.';

  static String creditCardPaymentActivityTitle(String from, String to) =>
      'Credit card payment: $from → $to';

  static String transferActivityTitle(String from, String to) =>
      'Transfer: $from → $to';

  static const descriptionTooLong = 'Description cannot exceed 60 characters';

  static const insufficientWalletBalance =
      'Amount exceeds available wallet balance';

  static const overLimitExpenseWarning =
      'This expense exceeds the available credit and will put the card over '
      'its limit. You can still record it.';
}
